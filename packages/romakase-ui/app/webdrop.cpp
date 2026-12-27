#include "webdrop.hpp"
#include "config.hpp"
#include "login_js.hpp"
#include "net_bt.hpp"
#include "phone_pad.hpp"
#include "webdrop_auth.hpp"

#include <algorithm>
#include <arpa/inet.h>
#include <atomic>
#include <cctype>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <memory>
#include <netinet/in.h>
#include <sstream>
#include <string>
#include <string_view>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <thread>
#include <unistd.h>
#include <vector>

namespace fs = std::filesystem;

namespace rk {

namespace {

std::atomic<bool> g_stop{false};
int g_listen_fd = -1;

void on_signal(int) {
    g_stop = true;
    if (g_listen_fd >= 0) {
        shutdown(g_listen_fd, SHUT_RDWR);
    }
}

const char* kIndexHtml = R"HTML(<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Romakase Drop</title>
<style>
  :root{--bg:#0e1f1b;--fg:#dfe5dc;--bright:#f8faf6;--dark:#8b9b92;--muted:#3a564d;--accent:#ff6b4a;--sel:#29463e;--well:#0a1613}
  *{box-sizing:border-box;margin:0;padding:0}
  body{background:var(--bg);color:var(--fg);font:15px/1.55 ui-monospace,SFMono-Regular,Menlo,monospace;min-height:100vh}
  header{display:flex;flex-wrap:wrap;gap:8px 16px;justify-content:space-between;align-items:center;padding:16px 24px;border-bottom:1px solid var(--muted)}
  .brand{color:var(--bright);font-weight:700;letter-spacing:.12em;font-size:18px}
  .brand span{color:var(--accent)}
  .meta{color:var(--dark);font-size:13px;display:flex;flex-wrap:wrap;gap:8px 16px;align-items:center}
  main{max-width:960px;margin:0 auto;padding:24px;display:grid;grid-template-columns:minmax(0,1fr);gap:24px}
  .tabs{display:flex;gap:8px}
  .tab{background:transparent;color:var(--fg);border:1px solid var(--muted);padding:8px 16px;font:inherit;cursor:pointer}
  .tab.active{background:var(--accent);color:var(--bg);border-color:var(--accent);font-weight:700}
  .panel{display:none}
  .panel.active{display:grid;grid-template-columns:minmax(0,1fr);gap:16px}
  .row{display:flex;gap:12px;flex-wrap:wrap;align-items:center}
  select,button,textarea{font:inherit;background:var(--well);color:var(--bright);border:1px solid var(--muted);padding:10px 12px}
  select{flex:0 1 360px;min-width:0}
  button.primary{background:var(--accent);color:var(--bg);border-color:var(--accent);font-weight:700;cursor:pointer}
  button.ghost{background:transparent;color:var(--accent);border:1px solid var(--accent);cursor:pointer;padding:6px 10px;font-size:13px}
  button.danger{background:transparent;color:#f7768e;border:1px solid #f7768e;cursor:pointer;padding:4px 8px;font-size:12px}
  .drop{border:2px dashed var(--accent);background:var(--well);padding:36px 20px;text-align:center;cursor:pointer}
  .drop.over{background:var(--sel)}
  .drop strong{color:var(--bright);display:block;margin-bottom:6px}
  .bar-wrap{height:8px;background:var(--well);border:1px solid var(--muted);display:none}
  .bar{height:100%;width:0;background:var(--accent);transition:width .1s}
  .status{color:var(--bright);min-height:1.4em;font-size:13px}
  table{width:100%;border-collapse:collapse}
  th,td{text-align:left;padding:8px 10px;border-bottom:1px solid var(--muted);overflow-wrap:anywhere}
  th{color:var(--dark);font-weight:400;font-size:13px}
  td.sz{color:var(--dark);text-align:right;white-space:nowrap}
  td.act{text-align:right;white-space:nowrap}
  textarea{width:100%;min-height:360px;line-height:1.5;resize:vertical}
  [hidden]{display:none!important}
  #login{max-width:420px;margin:12vh auto 0;padding:24px;display:grid;gap:16px}
  #login h1{color:var(--bright);font-size:20px}
  #login input{font:inherit;font-size:18px;width:100%;background:var(--well);color:var(--bright);border:1px solid var(--muted);padding:12px}
</style>
</head>
<body>
<header>
  <div class="brand">ROMA<span>KASE</span> DROP</div>
  <div class="meta"><span id="disk"></span><button class="ghost" id="logout" hidden>Log out</button></div>
</header>
<form id="login" hidden>
  <h1>Log in to this Romakase</h1>
  <label for="secret">Type the password, or the code on the Romakase screen. To see the code, open Settings and select Upload games.</label>
  <input name="username" value="romakase" autocomplete="username" hidden>
  <input id="secret" type="password" autocomplete="current-password" autocapitalize="none" required>
  <button class="primary">Log in</button>
  <div class="status" id="loginStatus" role="status"></div>
</form>
<main id="app" hidden>
  <div class="tabs">
    <button class="tab active" data-tab="upload">Games &amp; BIOS</button>
    <button class="tab" data-tab="conf">romakase.conf</button>
  </div>

  <section class="panel active" id="p-upload">
    <div class="row">
      <label for="target">Destination:</label>
      <select id="target"></select>
    </div>
    <div class="drop" id="drop">
      <strong>Drop ROM or BIOS files here, or click to pick</strong>
      <span>Games appear on the TV automatically as soon as upload finishes.</span>
      <span id="place"></span>
      <input type="file" id="picker" multiple hidden>
    </div>
    <div class="bar-wrap" id="barWrap"><div class="bar" id="bar"></div></div>
    <div class="status" id="status"></div>
    <table>
      <thead><tr><th>File</th><th style="text-align:right">Size</th><th></th></tr></thead>
      <tbody id="files"></tbody>
    </table>
  </section>

  <section class="panel" id="p-conf">
    <textarea id="confText" spellcheck="false"></textarea>
    <div class="row">
      <button class="primary" id="saveConf">Save romakase.conf</button>
      <span class="status" id="confStatus"></span>
    </div>
  </section>
</main>
<script>
)HTML";

const char* kIndexScript = R"HTML(
const loginEl = document.getElementById('login');
const appEl = document.getElementById('app');
const logoutEl = document.getElementById('logout');
const secretEl = document.getElementById('secret');
const loginStatus = document.getElementById('loginStatus');

function showLogin(on) {
  loginEl.hidden = !on;
  appEl.hidden = logoutEl.hidden = on;
  if (on) { document.getElementById('disk').textContent = ''; secretEl.focus(); }
}

// Every request after the login goes through here. An old session shows the login again.
async function api(path, options) {
  const r = await fetch(path, options);
  if (r.status === 401) { showLogin(true); throw new Error('Log in again.'); }
  return r;
}

async function login(secret) {
  loginStatus.textContent = 'Checking...';
  try {
    const r = await fetch('/api/login', {method: 'POST', body: await proofFor(secret)});
    loginStatus.textContent = r.ok ? '' : await r.text();
    if (r.ok) { secretEl.value = ''; await refresh(); }
  } catch { loginStatus.textContent = 'Romakase does not answer. Try again.'; }
}

loginEl.onsubmit = e => { e.preventDefault(); login(secretEl.value); };
logoutEl.onclick = async () => { await fetch('/api/logout', {method: 'POST'}); showLogin(true); };

let data = {targets: []}, space = {};
const targetEl = document.getElementById('target');
const filesEl = document.getElementById('files');
const statusEl = document.getElementById('status');
const barWrap = document.getElementById('barWrap');
const bar = document.getElementById('bar');
const drop = document.getElementById('drop');
const picker = document.getElementById('picker');

document.querySelectorAll('.tab').forEach(btn => btn.onclick = () => {
  document.querySelectorAll('.tab,.panel').forEach(el => el.classList.remove('active'));
  btn.classList.add('active');
  document.getElementById('p-' + btn.dataset.tab).classList.add('active');
  if (btn.dataset.tab === 'conf') loadConf();
});

function fmtBytes(n) {
  if (n < 1024) return n + ' B';
  if (n < 1048576) return (n / 1024).toFixed(1) + ' KiB';
  if (n < 1073741824) return (n / 1048576).toFixed(1) + ' MiB';
  return (n / 1073741824).toFixed(2) + ' GiB';
}

async function refresh() {
  const prev = targetEl.value;
  const [st, sys] = await Promise.all([api('/api/status').then(r => r.json()), api('/api/systems').then(r => r.json())]);
  showLogin(false);
  space = st;
  const card = st.card_free_bytes !== undefined;
  document.getElementById('disk').textContent = st.hostname + ' · ' + (card ? 'TF1 ' : '') + fmtBytes(st.free_bytes) + ' free' +
    (card ? ' · TF2 ' + fmtBytes(st.card_free_bytes) + ' free' : '');
  data = sys;
  targetEl.innerHTML = sys.targets.map(t =>
    `<option value="${t.id}">${t.label} (${t.files.length})</option>`).join('');
  if (prev && sys.targets.some(t => t.id === prev)) targetEl.value = prev;
  renderFiles();
}

// With a second card, the page tells where the next file goes.
function renderPlace() {
  const card = space.card_free_bytes !== undefined;
  const second = card && targetEl.value.startsWith('roms/');
  document.getElementById('place').textContent = !card ? '' : second
    ? `New games go to the second card (TF2), ${fmtBytes(space.card_free_bytes)} free.`
    : `These files go to the system card (TF1), ${fmtBytes(space.free_bytes)} free.`;
}

function renderFiles() {
  renderPlace();
  const t = data.targets.find(x => x.id === targetEl.value);
  if (!t || !t.files.length) {
    filesEl.innerHTML = '<tr><td colspan="3" style="color:var(--dark)">Empty folder</td></tr>';
    return;
  }
  // File names can contain any character, so they go into the page only as text.
  filesEl.replaceChildren(...t.files.map(f => {
    const row = document.createElement('tr');
    row.insertCell().textContent = f.name + (f.card ? ' (TF2)' : '');
    const size = row.insertCell();
    size.className = 'sz';
    size.textContent = fmtBytes(f.size);
    const act = row.insertCell();
    act.className = 'act';
    if (f.builtin) {
      act.textContent = 'built-in';
      act.style.color = 'var(--dark)';
    } else {
      const del = document.createElement('button');
      del.className = 'danger';
      del.textContent = 'delete';
      del.onclick = () => delFile(f);
      act.append(del);
    }
    return row;
  }));
}

targetEl.onchange = renderFiles;

async function uploadFiles(list) {
  const files = Array.from(list);
  if (!files.length) return;
  barWrap.style.display = 'block';
  const failed = [];
  for (let i = 0; i < files.length; i++) {
    const f = files[i];
    statusEl.textContent = `Uploading ${f.name} (${i + 1}/${files.length})...`;
    bar.style.width = '0%';
    await new Promise((resolve, reject) => {
      const xhr = new XMLHttpRequest();
      xhr.open('PUT', `/api/upload?target=${encodeURIComponent(targetEl.value)}&name=${encodeURIComponent(f.name)}`);
      xhr.upload.onprogress = e => { if (e.lengthComputable) bar.style.width = (e.loaded * 100 / e.total).toFixed(1) + '%'; };
      xhr.onload = () => xhr.status < 300 ? resolve() : reject(xhr.responseText || xhr.statusText);
      xhr.onerror = () => reject('network error');
      xhr.send(f);
    }).catch(err => failed.push(`${f.name}: ${err}`));
  }
  barWrap.style.display = 'none';
  const done = files.length - failed.length;
  statusEl.textContent = `Uploaded ${done} file${done === 1 ? '' : 's'}.` + failed.map(text => ' Error: ' + text.trim()).join('');
  refresh();
}

async function delFile(f) {
  const place = f.card ? '&card=1' : '';
  const r = await api(`/api/file?target=${encodeURIComponent(targetEl.value)}&name=${encodeURIComponent(f.name)}${place}`, {method: 'DELETE'});
  statusEl.textContent = r.ok ? `Deleted ${f.name}.` : 'Delete failed.';
  refresh();
}

drop.onclick = () => picker.click();
picker.onchange = () => { uploadFiles(picker.files); picker.value = ''; };
drop.ondragover = e => { e.preventDefault(); drop.classList.add('over'); };
drop.ondragleave = () => drop.classList.remove('over');
drop.ondrop = e => { e.preventDefault(); drop.classList.remove('over'); uploadFiles(e.dataTransfer.files); };

async function loadConf() {
  const r = await api('/api/conf');
  document.getElementById('confText').value = r.ok ? await r.text() : '';
}
document.getElementById('saveConf').onclick = async () => {
  const r = await api('/api/conf', {method: 'PUT', body: document.getElementById('confText').value});
  document.getElementById('confStatus').textContent = r.ok ? 'Saved.' : 'Save failed.';
};

// The QR code on the Romakase screen has the login code after the #.
const code = location.hash.slice(1);
history.replaceState(null, '', location.pathname);
if (code) login(code).finally(() => { if (appEl.hidden) showLogin(true); });
else refresh().catch(() => {});
</script>
</body>
</html>
)HTML";

std::string json_esc(const std::string& s) {
    std::string out;
    out.reserve(s.size() + 8);
    for (unsigned char c : s) {
        if (c == '"') out += "\\\"";
        else if (c == '\\') out += "\\\\";
        else if (c == '\n') out += "\\n";
        else if (c == '\r') out += "\\r";
        else if (c == '\t') out += "\\t";
        else if (c >= 0x20) out.push_back(static_cast<char>(c));
    }
    return out;
}

std::string url_decode(const std::string& s) {
    std::string out;
    out.reserve(s.size());
    for (size_t i = 0; i < s.size(); ++i) {
        if (s[i] == '%' && i + 2 < s.size()) {
            char hex[3] = {s[i + 1], s[i + 2], 0};
            char* end = nullptr;
            long v = std::strtol(hex, &end, 16);
            if (end == hex + 2) {
                out.push_back(static_cast<char>(v));
                i += 2;
                continue;
            }
        } else if (s[i] == '+') {
            out.push_back(' ');
            continue;
        }
        out.push_back(s[i]);
    }
    return out;
}

std::string query_param(const std::string& query, const std::string& key) {
    size_t pos = 0;
    while (pos < query.size()) {
        size_t amp = query.find('&', pos);
        std::string pair = (amp == std::string::npos) ? query.substr(pos) : query.substr(pos, amp - pos);
        size_t eq = pair.find('=');
        if (eq != std::string::npos && pair.substr(0, eq) == key) {
            return url_decode(pair.substr(eq + 1));
        }
        if (amp == std::string::npos) break;
        pos = amp + 1;
    }
    return {};
}

bool valid_filename(const std::string& name) {
    if (name.empty() || name == "." || name == ".." || name[0] == '.') return false;
    for (char c : name) {
        if (c == '/' || c == '\\' || c == '\0') return false;
    }
    return true;
}

// The folders with the files. The second card has only games, and it can be absent.
struct Folders {
    std::string userdata;
    std::string card_roms;

    // romakase-card creates the folder when it mounts the card. A card can also be read-only.
    bool card_ready() const { return !card_roms.empty() && access(card_roms.c_str(), W_OK | X_OK) == 0; }
};

// The folder of a target on the system card, and with `card` on the second card.
bool resolve_target_dir(const Folders& folders, const std::string& target, bool card, fs::path& out_dir) {
    if (target == "bios" && !card) {
        out_dir = fs::path(folders.userdata) / "bios";
        return true;
    }
    if (target.rfind("roms/", 0) == 0) {
        std::string sys_id = target.substr(5);
        for (const auto& def : all_systems()) {
            if (def.id == sys_id) {
                out_dir = card ? fs::path(folders.card_roms) / sys_id : fs::path(folders.userdata) / "roms" / sys_id;
                return true;
            }
        }
    }
    return false;
}

// The player can remove the second card at any time, so a change must be on the
// card before the page shows it. Returns false when the card is gone.
bool store_on_card(const Folders& folders, const fs::path& dir) {
    if (!dir.native().starts_with(folders.card_roms)) return true;
    const int fd = open(dir.c_str(), O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    const bool stored = fd >= 0 && syncfs(fd) == 0;
    if (fd >= 0) close(fd);
    return stored;
}

// The folder for an upload. A new game goes to the second card. A file that is on the system card stays there,
// because the library shows only one file with each name.
bool resolve_upload_dir(const Folders& folders, const std::string& target, const std::string& name, fs::path& out_dir) {
    if (!resolve_target_dir(folders, target, false, out_dir)) return false;
    std::error_code ec;
    fs::path card_dir;
    if (folders.card_ready() && !fs::exists(fs::symlink_status(out_dir / name, ec)) &&
        resolve_target_dir(folders, target, true, card_dir)) {
        // Only this one folder: without the card, its files must not go to the memory.
        fs::create_directory(card_dir, ec);
        out_dir = card_dir;
    } else {
        fs::create_directories(out_dir, ec);
    }
    return true;
}

std::uint64_t free_bytes(const std::string& dir) {
    struct statvfs st{};
    if (statvfs(dir.c_str(), &st) != 0) return 0;
    return static_cast<std::uint64_t>(st.f_bavail) * static_cast<std::uint64_t>(st.f_frsize);
}

void send_all(int fd, const void* data, size_t len) {
    const char* p = static_cast<const char*>(data);
    while (len > 0) {
        ssize_t n = send(fd, p, len, MSG_NOSIGNAL);
        if (n <= 0) break;
        p += n;
        len -= static_cast<size_t>(n);
    }
}

void send_response(int fd, int status, const char* reason, const char* ctype, const std::string& body,
                   const std::string& extra_headers = {}) {
    std::ostringstream hdr;
    hdr << "HTTP/1.1 " << status << " " << reason << "\r\n"
        << "Content-Type: " << ctype << "\r\n"
        << "Content-Length: " << body.size() << "\r\n"
        << "Cache-Control: no-store\r\n"
        << "X-Content-Type-Options: nosniff\r\n"
        << "X-Frame-Options: DENY\r\n"
        << extra_headers
        << "Connection: close\r\n\r\n";
    std::string h = hdr.str();
    send_all(fd, h.data(), h.size());
    if (!body.empty()) send_all(fd, body.data(), body.size());
}

std::string read_body(int fd, std::string body, std::int64_t content_length) {
    if (static_cast<std::int64_t>(body.size()) > content_length) body.resize(static_cast<size_t>(content_length));
    char buf[4096];
    while (static_cast<std::int64_t>(body.size()) < content_length) {
        size_t want = static_cast<size_t>(std::min<std::int64_t>(sizeof(buf), content_length - body.size()));
        ssize_t n = recv(fd, buf, want, 0);
        if (n <= 0) break;
        body.append(buf, static_cast<size_t>(n));
    }
    return body;
}

constexpr std::string_view kSessionCookie = "romakase_session=";
constexpr std::string_view kPadCookie = "romakase_pad="; // a phone can have both

std::string session_from_cookie(const std::string& cookie, std::string_view name) {
    size_t pos = cookie.find(name);
    if (pos == std::string::npos) return {};
    pos += name.size();
    return cookie.substr(pos, cookie.find(';', pos) - pos);
}

// The text of a header without the spaces around it.
std::string header_value(const std::string& line, size_t colon) {
    const size_t a = line.find_first_not_of(" \t", colon + 1);
    return a == std::string::npos ? "" : line.substr(a, line.find_last_not_of(" \t") - a + 1);
}

void handle_client(int fd, const Folders& folders, WebDropAuth& auth, PhonePads& pads) {
    const std::string& userdata = folders.userdata;
    struct timeval tv{30, 0};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));

    std::string buf;
    buf.reserve(4096);
    char chunk[4096];
    size_t hdr_end = std::string::npos;

    while (hdr_end == std::string::npos && buf.size() < 32768) {
        ssize_t n = recv(fd, chunk, sizeof(chunk), 0);
        if (n <= 0) { close(fd); return; }
        buf.append(chunk, static_cast<size_t>(n));
        hdr_end = buf.find("\r\n\r\n");
    }
    if (hdr_end == std::string::npos) {
        send_response(fd, 400, "Bad Request", "text/plain", "malformed headers");
        close(fd);
        return;
    }

    std::string header_block = buf.substr(0, hdr_end);
    std::string body_prefix = buf.substr(hdr_end + 4);

    std::istringstream hs(header_block);
    std::string req_line;
    std::getline(hs, req_line);
    if (!req_line.empty() && req_line.back() == '\r') req_line.pop_back();

    std::string method, raw_target;
    {
        std::istringstream rl(req_line);
        rl >> method >> raw_target;
    }

    std::int64_t content_length = 0;
    std::string session, pad_session, host, origin, websocket_key;
    std::string hline;
    while (std::getline(hs, hline)) {
        if (!hline.empty() && hline.back() == '\r') hline.pop_back();
        size_t c = hline.find(':');
        if (c == std::string::npos) continue;
        std::string k = hline.substr(0, c);
        for (char& ch : k) ch = static_cast<char>(std::tolower(static_cast<unsigned char>(ch)));
        if (k == "content-length") {
            try { content_length = std::stoll(hline.substr(c + 1)); } catch (...) { content_length = -1; }
        } else if (k == "cookie") {
            session = session_from_cookie(hline, kSessionCookie);
            pad_session = session_from_cookie(hline, kPadCookie);
        } else if (k == "host") {
            host = header_value(hline, c);
        } else if (k == "origin") {
            origin = header_value(hline, c);
        } else if (k == "sec-websocket-key") {
            websocket_key = header_value(hline, c);
        }
    }

    std::string path = raw_target;
    std::string query;
    if (size_t q = raw_target.find('?'); q != std::string::npos) {
        path = raw_target.substr(0, q);
        query = raw_target.substr(q + 1);
    }

    if (method == "GET" && (path == "/" || path == "/index.html")) {
        send_response(fd, 200, "OK", "text/html; charset=utf-8", std::string(kIndexHtml) + kLoginJs + kIndexScript);
        close(fd);
        return;
    }

    if (method == "GET" && path == "/pad") {
        send_response(fd, 200, "OK", "text/html; charset=utf-8", phone_pad_page());
        close(fd);
        return;
    }

    if (path == "/api/login" && method == "GET") {
        send_response(fd, 200, "OK", "application/json", auth.challenge());
        close(fd);
        return;
    }

    if (path == "/api/login" && method == "POST" && content_length >= 0 && content_length <= 1024) {
        const std::string body = read_body(fd, body_prefix, content_length);
        const bool for_pad = query_param(body, "for") == "pad";
        switch (auth.login(query_param(body, "nonce"), query_param(body, "proof"), session, for_pad)) {
            case WebDropAuth::Result::Ok:
                send_response(fd, 200, "OK", "text/plain", "ok",
                              "Set-Cookie: " + std::string(for_pad ? kPadCookie : kSessionCookie) + session +
                              "; Path=/; Max-Age=2592000; HttpOnly; SameSite=Strict\r\n");
                break;
            case WebDropAuth::Result::Wrong:
                send_response(fd, 403, "Forbidden", "text/plain", "The password or the code is not correct.");
                break;
            case WebDropAuth::Result::Blocked:
                send_response(fd, 429, "Too Many Requests", "text/plain", "Too many attempts. Wait 1 minute.");
                break;
        }
        close(fd);
        return;
    }

    // The phone gamepad has its own login, which opens nothing else.
    if (path == "/api/pad" && method == "GET") {
        if (!auth.has_pad_session(pad_session) && !auth.has_session(session)) {
            send_response(fd, 401, "Unauthorized", "text/plain", "log in first");
        } else if (websocket_key.empty()) {
            send_response(fd, 200, "OK", "text/plain", "ok");
        } else if (origin != "http://" + host) {
            send_response(fd, 403, "Forbidden", "text/plain", "another website");
        } else {
            pads.serve(fd, auth.has_pad_session(pad_session) ? pad_session : session, websocket_key, body_prefix);
        }
        close(fd);
        return;
    }

    // Everything below needs a login.
    if (!auth.has_session(session)) {
        send_response(fd, 401, "Unauthorized", "text/plain", "log in first");
        close(fd);
        return;
    }

    if (path == "/api/logout" && method == "POST") {
        auth.logout(session);
        send_response(fd, 200, "OK", "text/plain", "ok");
        close(fd);
        return;
    }

    if (method == "GET" && path == "/api/status") {
        char host[128] = "romakase";
        gethostname(host, sizeof(host) - 1);
        std::ostringstream js;
        js << "{\"hostname\":\"" << json_esc(host) << "\",\"ip\":\"" << json_esc(get_lan_ip())
           << "\",\"free_bytes\":" << free_bytes(userdata);
        if (folders.card_ready()) js << ",\"card_free_bytes\":" << free_bytes(folders.card_roms);
        js << "}";
        send_response(fd, 200, "OK", "application/json", js.str());
        close(fd);
        return;
    }

    if (method == "GET" && path == "/api/systems") {
        std::ostringstream js;
        js << "{\"targets\":[";
        // The files of the second card follow the files of the system card.
        auto emit_target = [&](const std::string& id, const std::string& label, const fs::path& dir,
                               const fs::path& card_dir, bool first) {
            if (!first) js << ",";
            js << "{\"id\":\"" << json_esc(id) << "\",\"label\":\"" << json_esc(label) << "\",\"files\":[";
            std::error_code ec;
            bool ff = true;
            for (const bool card : {false, true}) {
                std::vector<fs::directory_entry> entries;
                const fs::path& from = card ? card_dir : dir;
                if (!from.empty() && fs::is_directory(from, ec)) {
                    for (const auto& e : fs::directory_iterator(from, ec)) {
                        std::string fn = e.path().filename().string();
                        if (fn.empty() || fn[0] == '.' || fn == "gamelist.xml") continue;
                        if (e.is_regular_file(ec) || e.is_symlink(ec)) entries.push_back(e);
                    }
                }
                std::sort(entries.begin(), entries.end(), [](const auto& a, const auto& b) {
                    return a.path().filename().string() < b.path().filename().string();
                });
                for (const auto& e : entries) {
                    if (!ff) js << ",";
                    ff = false;
                    uint64_t sz = fs::file_size(e.path(), ec);
                    if (ec) sz = 0;
                    bool builtin = false;
                    if (e.is_symlink(ec)) {
                        fs::path tgt = fs::read_symlink(e.path(), ec);
                        if (!ec && tgt.string().rfind("/usr/share/romakase/games/", 0) == 0) builtin = true;
                    }
                    js << "{\"name\":\"" << json_esc(e.path().filename().string())
                       << "\",\"size\":" << sz << ",\"builtin\":" << (builtin ? "true" : "false")
                       << (card ? ",\"card\":true}" : "}");
                }
            }
            js << "]}";
        };
        bool first = true;
        for (const auto& def : all_systems()) {
            emit_target("roms/" + def.id, def.name + " (" + def.id + ")",
                        fs::path(userdata) / "roms" / def.id,
                        folders.card_roms.empty() ? fs::path() : fs::path(folders.card_roms) / def.id, first);
            first = false;
        }
        emit_target("bios", "BIOS / Firmware (bios)", fs::path(userdata) / "bios", {}, false);
        js << "]}";
        send_response(fd, 200, "OK", "application/json", js.str());
        close(fd);
        return;
    }

    if (method == "PUT" && path == "/api/upload") {
        std::string target = query_param(query, "target");
        std::string name = query_param(query, "name");
        fs::path dir;
        if (!valid_filename(name) || content_length < 0 || !resolve_upload_dir(folders, target, name, dir)) {
            send_response(fd, 400, "Bad Request", "text/plain", "invalid target or filename");
            close(fd);
            return;
        }
        std::error_code ec;
        fs::path dest = dir / name;
        fs::path tmp = dir / ("." + name + ".part");
        {
            std::ofstream out(tmp, std::ios::binary | std::ios::trunc);
            if (!out) {
                send_response(fd, 500, "Internal Server Error", "text/plain", "cannot create file");
                close(fd);
                return;
            }
            std::int64_t written = 0;
            if (!body_prefix.empty()) {
                size_t take = static_cast<size_t>(std::min<std::int64_t>(content_length, body_prefix.size()));
                out.write(body_prefix.data(), static_cast<std::streamsize>(take));
                written += static_cast<std::int64_t>(take);
            }
            char io_buf[65536];
            while (written < content_length) {
                size_t want = static_cast<size_t>(std::min<std::int64_t>(sizeof(io_buf), content_length - written));
                ssize_t n = recv(fd, io_buf, want, 0);
                if (n <= 0) break;
                out.write(io_buf, n);
                written += n;
            }
            out.close();
            if (!out.good() || written != content_length) {
                fs::remove(tmp, ec);
                send_response(fd, 400, "Bad Request", "text/plain", "incomplete upload");
                close(fd);
                return;
            }
        }
        fs::rename(tmp, dest, ec);
        if (ec) {
            fs::remove(tmp, ec);
            send_response(fd, 500, "Internal Server Error", "text/plain", "rename failed");
        } else if (!store_on_card(folders, dir)) {
            send_response(fd, 500, "Internal Server Error", "text/plain", "the card is gone");
        } else {
            send_response(fd, 200, "OK", "text/plain", "ok");
        }
        close(fd);
        return;
    }

    if (method == "DELETE" && path == "/api/file") {
        std::string target = query_param(query, "target");
        std::string name = query_param(query, "name");
        fs::path dir;
        if (!resolve_target_dir(folders, target, query_param(query, "card") == "1", dir) || !valid_filename(name)) {
            send_response(fd, 400, "Bad Request", "text/plain", "invalid target or filename");
            close(fd);
            return;
        }
        fs::path p = dir / name;
        std::error_code ec;
        if (fs::is_symlink(p, ec)) {
            fs::path tgt = fs::read_symlink(p, ec);
            if (!ec && tgt.string().rfind("/usr/share/romakase/games/", 0) == 0) {
                send_response(fd, 403, "Forbidden", "text/plain", "cannot delete built-in game");
                close(fd);
                return;
            }
        }
        if (fs::remove(p, ec) && !ec) {
            store_on_card(folders, dir);
            send_response(fd, 200, "OK", "text/plain", "deleted");
        } else {
            send_response(fd, 404, "Not Found", "text/plain", "not found");
        }
        close(fd);
        return;
    }

    if (path == "/api/conf") {
        fs::path conf_path = fs::path(userdata) / "system" / "romakase.conf";
        if (method == "GET") {
            std::ifstream in(conf_path);
            std::ostringstream ss;
            if (in) ss << in.rdbuf();
            send_response(fd, 200, "OK", "text/plain; charset=utf-8", ss.str());
            close(fd);
            return;
        }
        if (method == "PUT" && content_length >= 0 && content_length <= 262144) {
            const std::string text = read_body(fd, body_prefix, content_length);
            if (static_cast<std::int64_t>(text.size()) != content_length) {
                send_response(fd, 400, "Bad Request", "text/plain", "incomplete upload");
                close(fd);
                return;
            }
            std::error_code ec;
            fs::create_directories(conf_path.parent_path(), ec);
            fs::path tmp = conf_path.string() + ".tmp";
            {
                std::ofstream out(tmp, std::ios::trunc);
                out << text;
            }
            fs::rename(tmp, conf_path, ec);
            send_response(fd, ec ? 500 : 200, ec ? "Error" : "OK", "text/plain", ec ? "failed" : "saved");
            close(fd);
            return;
        }
    }

    send_response(fd, 404, "Not Found", "text/plain", "not found");
    close(fd);
}

} // namespace

int run_webdrop_server(int argc, char** argv) {
    int port = 80;
    Folders folders{"/userdata", Paths{}.card_roms_dir};
    const std::string& userdata = folders.userdata;
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--webdrop") continue;
        if (a == "--hash-password") {
            // romakase-access gives the password on stdin and keeps the line.
            std::string password;
            std::getline(std::cin, password);
            if (password.empty()) return 1;
            std::printf("%s\n", make_password_key(password).c_str());
            return 0;
        }
        if (a == "--port" && i + 1 < argc) port = std::atoi(argv[++i]);
        else if (a == "--userdata" && i + 1 < argc) folders.userdata = argv[++i];
        else if (a == "--card-roms" && i + 1 < argc) folders.card_roms = argv[++i];
    }

    std::signal(SIGINT, on_signal);
    std::signal(SIGTERM, on_signal);
    std::signal(SIGPIPE, SIG_IGN);

    g_listen_fd = socket(AF_INET, SOCK_STREAM, 0);
    if (g_listen_fd < 0) {
        std::perror("romakase-webdrop: socket");
        return 1;
    }
    int one = 1;
    setsockopt(g_listen_fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));

    sockaddr_in addr{};
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = INADDR_ANY;
    addr.sin_port = htons(static_cast<uint16_t>(port));
    if (bind(g_listen_fd, reinterpret_cast<sockaddr*>(&addr), sizeof(addr)) != 0) {
        std::perror("romakase-webdrop: bind");
        close(g_listen_fd);
        return 1;
    }
    if (listen(g_listen_fd, 16) != 0) {
        std::perror("romakase-webdrop: listen");
        close(g_listen_fd);
        return 1;
    }

    std::fprintf(stderr, "romakase-webdrop: listening on port %d (userdata=%s)\n", port, userdata.c_str());

    // The launcher shows the code. systemd creates this directory for the service.
    const auto auth = std::make_shared<WebDropAuth>(userdata + "/system/access/webdrop");
    if (const char* run = std::getenv("RUNTIME_DIRECTORY")) {
        umask(077);
        std::ofstream(std::string(run) + "/code") << auth->code() << '\n';
        std::ofstream(std::string(run) + "/pad") << auth->pad_code() << '\n';
        umask(022);
    } else {
        std::fprintf(stderr, "romakase-webdrop: login code %s, gamepad code %s\n", auth->code().c_str(), auth->pad_code().c_str());
    }
    const auto pads = std::make_shared<PhonePads>();

    static std::atomic<int> clients{0};
    while (!g_stop) {
        int cfd = accept(g_listen_fd, nullptr, nullptr);
        if (cfd < 0) {
            if (g_stop) break;
            continue;
        }
        // Connections cost memory before the login, so there is a limit.
        if (clients >= 64) {
            close(cfd);
            continue;
        }
        ++clients;
        std::thread([cfd, folders, auth, pads] {
            handle_client(cfd, folders, *auth, *pads);
            --clients;
        }).detach();
    }

    close(g_listen_fd);
    g_listen_fd = -1;
    return 0;
}

} // namespace rk
