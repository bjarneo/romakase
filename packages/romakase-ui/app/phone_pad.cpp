// A phone as a gamepad. The phone opens /pad, logs in with the code of the QR code and holds a WebSocket.
//
// The phone sends 4 bytes after each change and each second: the buttons as a 16-bit number, low byte first,
// then the left stick as two signed bytes, x and y. The bits are in pad_device.hpp. Bit 15 asks for an
// answer of 1 byte, and the phone then knows that the connection works.
#include "phone_pad.hpp"
#include "login_js.hpp"

#include <algorithm>
#include <cerrno>
#include <chrono>
#include <cstring>
#include <openssl/evp.h>
#include <optional>
#include <sys/socket.h>
#include <sys/time.h>

namespace rk {

namespace {

constexpr size_t kMaxPads = 4; // a game has 4 players
constexpr std::uint16_t kAskAnswer = 1 << 15;
constexpr timeval kSilence{4, 0};             // the phone is gone after this time without a message
constexpr std::chrono::seconds kComeBack{20}; // a phone that comes back in this time is the same player

enum Opcode : unsigned char { kText = 1, kBinary = 2, kClose = 8, kPing = 9, kPong = 10 };

bool send_frame(int fd, Opcode opcode, const std::string& data) {
    std::string frame = {static_cast<char>(0x80 | opcode), static_cast<char>(data.size())};
    frame += data;
    return send(fd, frame.data(), frame.size(), MSG_NOSIGNAL) == static_cast<ssize_t>(frame.size());
}

// Tells the page why the connection ends. The page shows the text.
void send_close(int fd, int code, const char* reason) {
    send_frame(fd, kClose, std::string{static_cast<char>(code >> 8), static_cast<char>(code & 0xFF)} + reason);
}

struct Frame {
    unsigned char opcode = 0;
    std::string data;
};

// Reads one message. The phone sends only short ones, so a longer message or a part of a message is an error.
std::optional<Frame> read_frame(int fd, std::string& buffer) {
    const auto need = [&](size_t size) {
        char chunk[256];
        while (buffer.size() < size) {
            const ssize_t n = recv(fd, chunk, sizeof(chunk), 0);
            if (n < 0 && errno == EINTR) continue;
            if (n <= 0) return false;
            buffer.append(chunk, static_cast<size_t>(n));
        }
        return true;
    };
    if (!need(2)) return {};
    const auto byte = [&](size_t i) { return static_cast<unsigned char>(buffer[i]); };
    const size_t size = byte(1) & 0x7F;
    if ((byte(0) & 0xF0) != 0x80 || !(byte(1) & 0x80) || size > 125 || !need(6 + size)) return {};
    Frame frame{static_cast<unsigned char>(byte(0) & 0x0F), buffer.substr(6, size)};
    for (size_t i = 0; i < size; ++i) frame.data[i] = static_cast<char>(frame.data[i] ^ buffer[2 + i % 4]);
    buffer.erase(0, 6 + size);
    return frame;
}

} // namespace

std::string websocket_accept(const std::string& key) {
    const std::string text = key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
    unsigned char digest[EVP_MAX_MD_SIZE], out[64];
    unsigned size = 0;
    EVP_Digest(text.data(), text.size(), digest, &size, EVP_sha1(), nullptr);
    return {reinterpret_cast<char*>(out), static_cast<size_t>(EVP_EncodeBlock(out, digest, static_cast<int>(size)))};
}

void PhonePads::serve(int fd, const std::string& session, const std::string& key, std::string early) {
    const std::string answer = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                               "Sec-WebSocket-Accept: " + websocket_accept(key) + "\r\n\r\n";
    if (send(fd, answer.data(), answer.size(), MSG_NOSIGNAL) != static_cast<ssize_t>(answer.size())) return;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &kSilence, sizeof(kSilence));

    std::shared_ptr<Pad> pad;
    unsigned me = 0;
    {
        std::lock_guard lock(mutex_);
        me = ++connections_;
        const auto known = std::find_if(pads_.begin(), pads_.end(), [&](const auto& p) { return p->session == session; });
        if (known != pads_.end()) {
            pad = *known;
        } else {
            if (pads_.size() >= kMaxPads) {
                send_close(fd, 4001, "4 phones are gamepads already.");
                return;
            }
            pad = std::make_shared<Pad>();
            pad->session = session;
            if (!pad->device.ready()) {
                send_close(fd, 4002, "This device cannot add a gamepad.");
                return;
            }
            pads_.push_back(pad);
        }
        pad->owner = me; // an older connection of the same phone ends
        changed_.notify_all();
    }

    while (const auto frame = read_frame(fd, early)) {
        if (std::lock_guard lock(mutex_); pad->owner != me) return;
        if (frame->opcode == kClose) break;
        if (frame->opcode == kPing && !send_frame(fd, kPong, frame->data)) break;
        if (frame->opcode != kBinary || frame->data.size() != 4) continue;
        const auto byte = [&](size_t i) { return static_cast<unsigned char>(frame->data[i]); };
        const auto buttons = static_cast<std::uint16_t>(byte(0) | byte(1) << 8);
        const auto axis = [&](size_t i) { return std::max<std::int8_t>(static_cast<std::int8_t>(byte(i)), -127); };
        {
            std::lock_guard lock(mutex_);
            pad->device.set({static_cast<std::uint16_t>(buttons & ~kAskAnswer), axis(2), axis(3)});
        }
        if ((buttons & kAskAnswer) && !send_frame(fd, kBinary, "1")) break;
    }
    shutdown(fd, SHUT_RDWR);

    // The gamepad stays for a moment, because its player changes when it goes away and comes back.
    std::unique_lock lock(mutex_);
    if (pad->owner != me) return;
    pad->device.set({});
    if (!changed_.wait_for(lock, kComeBack, [&] { return pad->owner != me; })) std::erase(pads_, pad);
}

namespace {

const char* kPadHead = R"HTML(<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="theme-color" content="#0e1f1b">
<title>Romakase gamepad</title>
<style>
  :root{--bg:#0e1f1b;--fg:#dfe5dc;--bright:#f8faf6;--dark:#8b9b92;--muted:#3a564d;--accent:#ff6b4a;--sel:#29463e;--well:#0a1613}
  *{box-sizing:border-box;margin:0;padding:0;-webkit-tap-highlight-color:transparent}
  [hidden]{display:none!important}
  html,body{height:100%;overflow:hidden;overscroll-behavior:none;background:var(--bg);color:var(--fg);
    font:15px/1.4 ui-monospace,SFMono-Regular,Menlo,monospace}
  #login{max-width:420px;margin:12vh auto 0;padding:24px;display:grid;gap:16px}
  #login h1{color:var(--bright);font-size:20px}
  #login input,#login button{font:inherit;font-size:18px;width:100%;background:var(--well);color:var(--bright);border:1px solid var(--muted);padding:12px}
  #login button{background:var(--accent);color:var(--bg);border-color:var(--accent);font-weight:700}
  #loginStatus{color:var(--bright);min-height:1.4em}
  /* --u is one unit of the pad. The pad is 100 units wide in landscape and 60 in portrait. */
  #pad{--u:min(1vw,1.9vh);position:fixed;inset:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);
    touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none}
  #pad>*{position:absolute}
  .key{display:grid;place-items:center;background:var(--sel);color:var(--bright);border:2px solid var(--muted);font-weight:700;font-size:calc(3*var(--u))}
  .key.on{background:var(--accent);border-color:var(--accent);color:var(--bg)}
  .round{width:calc(13*var(--u));height:calc(13*var(--u));border-radius:50%;font-size:calc(5*var(--u))}
  .shoulder{width:calc(15*var(--u));height:calc(8.5*var(--u))}
  .small{width:calc(13*var(--u));height:calc(6.5*var(--u));font-size:calc(2.2*var(--u))}
  #l1{left:calc(2*var(--u));top:calc(2*var(--u))}
  #l2{left:calc(18.5*var(--u));top:calc(2*var(--u))}
  #r1{right:calc(2*var(--u));top:calc(2*var(--u))}
  #r2{right:calc(18.5*var(--u));top:calc(2*var(--u))}
  #dir{left:calc(3*var(--u));bottom:calc(3*var(--u));width:calc(35*var(--u));height:calc(35*var(--u))}
  #dir i{position:absolute;background:var(--sel);border:2px solid var(--muted)}
  #dir .n,#dir .s{left:34%;width:32%;height:34%}
  #dir .w,#dir .e{top:34%;height:32%;width:34%}
  #dir .n{top:0}#dir .s{bottom:0}#dir .w{left:0}#dir .e{right:0}
  #dir::before{content:"";position:absolute;inset:33%;background:var(--sel)}
  #dir.stick::before{display:none}
  #dir i.on{background:var(--accent);border-color:var(--accent)}
  #dir.stick{border:2px solid var(--muted);border-radius:50%;background:var(--well)}
  #dir.stick i{display:none}
  #knob{display:none;position:absolute;left:32%;top:32%;width:36%;height:36%;border-radius:50%;background:var(--sel);border:2px solid var(--accent)}
  #dir.stick #knob{display:block}
  #a{right:calc(14.5*var(--u));bottom:calc(2*var(--u))}
  #b{right:calc(2*var(--u));bottom:calc(14*var(--u))}
  #x{right:calc(27*var(--u));bottom:calc(14*var(--u))}
  #y{right:calc(14.5*var(--u));bottom:calc(26*var(--u))}
  #mid{left:50%;bottom:calc(3*var(--u));width:calc(18*var(--u));transform:translateX(-50%);display:grid;justify-items:center;gap:calc(1.4*var(--u))}
  #tools{left:50%;top:calc(2*var(--u));transform:translateX(-50%);display:flex;gap:calc(1.4*var(--u))}
  #tools button{font:inherit;font-size:max(11px,calc(1.8*var(--u)));background:transparent;color:var(--fg);border:1px solid var(--muted);padding:calc(1.2*var(--u))}
  #state{left:0;right:0;top:calc(14*var(--u));text-align:center;color:var(--bright);font-size:max(12px,calc(2*var(--u)));pointer-events:none}
  @media (orientation:portrait){
    #pad{--u:min(1.66vw,1vh)}
    #tools{top:calc(4*var(--u))}
    #state{top:calc(16*var(--u))}
    #l1,#l2,#r1,#r2{top:auto;bottom:calc(66*var(--u));width:calc(13*var(--u))}
    #l2{left:calc(16*var(--u))}
    #r2{right:calc(16*var(--u))}
    #dir{width:calc(28*var(--u));height:calc(28*var(--u));left:calc(1*var(--u));bottom:calc(28*var(--u))}
    .round{width:calc(10.5*var(--u));height:calc(10.5*var(--u))}
    #a{right:calc(9.5*var(--u));bottom:calc(27*var(--u))}
    #b{right:calc(1*var(--u));bottom:calc(36*var(--u))}
    #x{right:calc(18*var(--u));bottom:calc(36*var(--u))}
    #y{right:calc(9.5*var(--u));bottom:calc(45*var(--u))}
    #mid{width:calc(56*var(--u));bottom:calc(10*var(--u));grid-template-columns:repeat(3,auto);justify-content:center;gap:calc(4*var(--u))}
  }
</style>
</head>
<body>
<form id="login" hidden>
  <h1>Use this phone as a gamepad</h1>
  <label for="secret">Type the code on the Romakase screen. To see the code, open Settings and select Phone gamepad.</label>
  <input id="secret" type="text" inputmode="numeric" autocomplete="off" required>
  <button>Connect</button>
  <div id="loginStatus" role="status"></div>
</form>
<main id="pad" hidden>
  <div class="key shoulder" id="l1">L1</div>
  <div class="key shoulder" id="l2">L2</div>
  <div class="key shoulder" id="r2">R2</div>
  <div class="key shoulder" id="r1">R1</div>
  <div id="tools"><button id="mode">Use stick</button><button id="full">Full screen</button></div>
  <div id="state" role="status"></div>
  <div id="dir"><i class="n"></i><i class="s"></i><i class="w"></i><i class="e"></i><div id="knob"></div></div>
  <div class="key round" id="y">Y</div>
  <div class="key round" id="x">X</div>
  <div class="key round" id="b">B</div>
  <div class="key round" id="a">A</div>
  <div id="mid">
    <div class="key small" id="guide">MENU</div>
    <div class="key small" id="select">SELECT</div>
    <div class="key small" id="start">START</div>
  </div>
</main>
<script>
)HTML";

const char* kPadScript = R"HTML(
const byId = id => document.getElementById(id);
const loginEl = byId('login'), padEl = byId('pad'), secretEl = byId('secret'), loginStatus = byId('loginStatus');
const stateEl = byId('state'), dirEl = byId('dir'), knobEl = byId('knob'), modeEl = byId('mode'), fullEl = byId('full');

// The bits of pad_device.hpp.
const BITS = {a: 1, b: 2, x: 4, y: 8, l1: 16, r1: 32, select: 64, start: 128, guide: 256, l2: 512, r2: 1024};
const UP = 2048, DOWN = 4096, LEFT = 8192, RIGHT = 16384, ASK = 32768;
const keys = Object.entries(BITS).map(([id, bit]) => ({el: byId(id), bit}));
const arrows = [['.n', UP], ['.s', DOWN], ['.w', LEFT], ['.e', RIGHT]].map(([name, bit]) => ({el: dirEl.querySelector(name), bit}));

let socket = null, answered = 0, buttons = 0, stickX = 0, stickY = 0;
let stick = localStorage.getItem('stick') === '1';
const touches = new Map(); // pointer id: {x, y, dir}

function show(connected, text) {
  loginEl.hidden = connected;
  padEl.hidden = !connected;
  if (connected) stateEl.textContent = text;
  else loginStatus.textContent = text;
}

function send(ask) {
  if (socket?.readyState !== WebSocket.OPEN) return;
  const bits = buttons | (ask ? ASK : 0);
  socket.send(Uint8Array.of(bits & 255, bits >> 8, stickX & 255, stickY & 255));
}

// A finger that starts on the directions stays there. All other fingers can slide from key to key.
function read() {
  let bits = 0, x = 0, y = 0;
  const box = dirEl.getBoundingClientRect(), radius = box.width / 2;
  for (const t of touches.values()) {
    if (t.dir) {
      const dx = (t.x - box.left - radius) / radius, dy = (t.y - box.top - radius) / radius, length = Math.hypot(dx, dy);
      if (stick) {
        const scale = Math.min(1, length / 0.8) / (length || 1);
        x = Math.round(dx * scale * 127);
        y = Math.round(dy * scale * 127);
      } else if (length > 0.22) {
        // 8 directions: each one has 45 degrees.
        if (Math.abs(dx) > length * 0.383) bits |= dx < 0 ? LEFT : RIGHT;
        if (Math.abs(dy) > length * 0.383) bits |= dy < 0 ? UP : DOWN;
      }
      continue;
    }
    for (const {el, bit} of keys) {
      // A little more than the key itself, so that one finger between 2 round keys presses both.
      const r = el.getBoundingClientRect(), more = r.width * 0.12;
      if (t.x > r.left - more && t.x < r.right + more && t.y > r.top - more && t.y < r.bottom + more) bits |= bit;
    }
  }
  if (bits === buttons && x === stickX && y === stickY) return;
  if (bits & ~buttons) navigator.vibrate?.(8);
  buttons = bits; stickX = x; stickY = y;
  for (const {el, bit} of [...keys, ...arrows]) el.classList.toggle('on', (bits & bit) !== 0);
  knobEl.style.transform = `translate(${x / 127 * 80}%, ${y / 127 * 80}%)`;
  send(false);
}

function follow(e) {
  if (e.target.closest?.('#tools')) return;
  e.preventDefault();
  const old = touches.get(e.pointerId);
  if (!old && e.type !== 'pointerdown') return;
  const box = dirEl.getBoundingClientRect();
  const inside = e.clientX < box.right + 12 && e.clientY > box.top - 12 && e.clientX > box.left - 40 && e.clientY < box.bottom + 40;
  touches.set(e.pointerId, {x: e.clientX, y: e.clientY, dir: old ? old.dir : inside});
  read();
}
function release(e) { if (touches.delete(e.pointerId)) read(); }
padEl.addEventListener('pointerdown', follow);
addEventListener('pointermove', follow);
addEventListener('pointerup', release);
addEventListener('pointercancel', release);
padEl.addEventListener('contextmenu', e => e.preventDefault());
// Safari on the iPhone makes the page larger after 2 fast touches.
padEl.addEventListener('touchstart', e => { if (!e.target.closest('#tools')) e.preventDefault(); }, {passive: false});

function setMode() {
  dirEl.classList.toggle('stick', stick);
  modeEl.textContent = stick ? 'Use D-pad' : 'Use stick';
}
modeEl.onclick = () => { stick = !stick; localStorage.setItem('stick', stick ? '1' : '0'); touches.clear(); read(); setMode(); };
fullEl.hidden = !document.documentElement.requestFullscreen; // the iPhone has no full screen for pages
fullEl.onclick = async () => {
  if (document.fullscreenElement) return document.exitFullscreen();
  await document.documentElement.requestFullscreen();
  screen.orientation?.lock?.('landscape').catch(() => {});
};

// With a code, the page logs in only when the phone has no session. A second scan then keeps the player.
async function connect(code) {
  if (socket || document.hidden) return;
  let status;
  try { status = (await fetch('/api/pad')).status; } catch { show(!padEl.hidden, 'Romakase does not answer.'); return; }
  if (status === 401) { show(false, ''); if (code) login(code); return; }
  if (status !== 200 || socket) return;
  show(true, 'Connecting...');
  const mine = socket = new WebSocket(`ws://${location.host}/api/pad`);
  mine.binaryType = 'arraybuffer';
  answered = Date.now();
  mine.onopen = () => { show(true, 'Connected'); setTimeout(() => { if (stateEl.textContent === 'Connected') stateEl.textContent = ''; }, 2000); send(true); };
  mine.onmessage = () => { answered = Date.now(); };
  mine.onclose = e => {
    if (socket !== mine) return;
    socket = null;
    stateEl.textContent = e.reason || 'The connection is lost. It comes back by itself.';
  };
}
function drop() { const old = socket; socket = null; old?.close(); }

setInterval(() => {
  if (!padEl.hidden && !socket) connect();
  if (socket && Date.now() - answered > 5000) { drop(); stateEl.textContent = 'The connection is lost. It comes back by itself.'; }
  send(true);
}, 1000);
document.addEventListener('visibilitychange', () => {
  touches.clear();
  read();
  if (document.hidden) drop();
  else if (!padEl.hidden) connect();
});

async function login(secret) {
  show(false, 'Checking...');
  try {
    const r = await fetch('/api/login', {method: 'POST', body: `${await proofFor(secret)}&for=pad`});
    show(false, r.ok ? '' : await r.text());
    if (r.ok) { secretEl.value = ''; await connect(); }
  } catch { show(false, 'Romakase does not answer. Try again.'); }
}
loginEl.onsubmit = e => { e.preventDefault(); login(secretEl.value.trim()); };

// The QR code on the Romakase screen has the code after the #.
setMode();
const code = location.hash.slice(1);
history.replaceState(null, '', location.pathname);
connect(code);
</script>
</body>
</html>
)HTML";

} // namespace

std::string phone_pad_page() { return std::string(kPadHead) + kLoginJs + kPadScript; }

} // namespace rk
