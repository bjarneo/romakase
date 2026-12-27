#!/usr/bin/env bash
#
# Test the Web Drop login and the phone gamepad. The script compiles only the
# server and runs the JavaScript of its page in Node. A text file takes the
# place of the gamepad in the kernel.
#
# Needs a C++20 compiler, the OpenSSL headers and Node.
#
# Usage: ./scripts/test-webdrop.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/packages/romakase-ui/app"
TMP="$(mktemp -d)"
server=""
cleanup() {
  [[ -z "$server" ]] || kill "$server" 2>/dev/null || true
  rm -rf "$TMP"
}
trap cleanup EXIT

cat >"$TMP/main.cpp" <<'CPP'
#include "webdrop.hpp"
int main(int argc, char** argv) { return rk::run_webdrop_server(argc, argv); }
CPP
cat >"$TMP/pad.cpp" <<'CPP'
#include "pad_device.hpp"
#include <atomic>
#include <cstdio>
#include <cstdlib>
static void log(int pad, const char* text) {
    if (FILE* out = std::fopen(std::getenv("PADS"), "a")) {
        std::fprintf(out, "%d %s\n", pad, text);
        std::fclose(out);
    }
}
static std::atomic<int> count{0};
rk::PadDevice::PadDevice() : fd_(++count) { log(fd_, "new"); }
rk::PadDevice::~PadDevice() { log(fd_, "gone"); }
void rk::PadDevice::set(const PadState& s) {
    if (s == now_) return;
    now_ = s;
    char text[32];
    std::snprintf(text, sizeof(text), "%d %d %d", s.buttons, s.x, s.y);
    log(fd_, text);
}
CPP
jobs=()
for src in "$TMP/main.cpp" "$TMP/pad.cpp" "$APP"/{webdrop,webdrop_auth,phone_pad,config,net_bt,process}.cpp; do
  "${CXX:-g++}" -std=c++20 -O1 -Wall -Wextra -I"$APP" -c -o "$TMP/$(basename "$src" .cpp).o" "$src" &
  jobs+=($!)
done
for job in "${jobs[@]}"; do wait "$job"; done
"${CXX:-g++}" -o "$TMP/webdrop" "$TMP"/*.o -lcrypto -pthread

mkdir -p "$TMP/userdata/system/access" "$TMP/userdata/roms/snes" "$TMP/userdata/bios" "$TMP/run"
password='correct horse 9"<é'
printf '%s\n' "$password" | "$TMP/webdrop" --hash-password >"$TMP/userdata/system/access/webdrop"

port=$((20000 + RANDOM % 20000))
PADS="$TMP/pads" RUNTIME_DIRECTORY="$TMP/run" "$TMP/webdrop" --port "$port" --userdata "$TMP/userdata" \
  --card-roms "$TMP/card/roms" 2>/dev/null &
server=$!
for _ in {1..100}; do [[ -s "$TMP/run/pad" ]] && break; sleep 0.05; done

PASSWORD="$password" CODE="$(<"$TMP/run/code")" CODE_MODE="$(stat -c %a "$TMP/run/code" "$TMP/run/pad" | xargs)" \
  PAD_CODE="$(<"$TMP/run/pad")" PADS="$TMP/pads" URL="http://127.0.0.1:$port" \
  FILES="$TMP/userdata" CARD="$TMP/card" node --input-type=module - <<'JS'
import {createHash, createHmac, pbkdf2Sync} from 'node:crypto';
import {chmodSync, existsSync, mkdirSync, readFileSync, rmSync} from 'node:fs';
import {connect} from 'node:net';

const {PASSWORD, CODE, CODE_MODE, PAD_CODE, PADS, URL: base, FILES, CARD} = process.env;
let failures = 0;
const check = (name, ok, detail = '') => {
  console.log(ok ? 'PASS ' : 'FAIL ', name, ok ? '' : detail);
  if (!ok) failures++;
};

const home = await fetch(base + '/');
const page = await home.text();
const source = page.slice(page.indexOf('const K ='), page.indexOf('const loginEl'));
const {sha256, hmac, pbkdf2, toHex, utf8} =
  new Function(source + 'return {sha256, hmac, pbkdf2, toHex, utf8};')();

// The JavaScript functions against Node.
const bytes = n => Uint8Array.from({length: n}, (_, i) => i * 7 + n & 255);
check('SHA-256', [0, 1, 55, 56, 63, 64, 65, 119, 120, 1000].every(n =>
  toHex(sha256(bytes(n))) === createHash('sha256').update(bytes(n)).digest('hex')));
check('HMAC-SHA256', [1, 63, 64, 65, 200].every(k => [0, 32, 55, 64, 300].every(n =>
  toHex(hmac(bytes(k)).sign(bytes(n))) === createHmac('sha256', bytes(k)).update(bytes(n)).digest('hex'))));
check('PBKDF2', [1, 2, 1000].every(rounds => [8, 64, 90].every(k =>
  toHex(pbkdf2(bytes(k), utf8('salt'), rounds)) === pbkdf2Sync(bytes(k), 'salt', rounds, 32, 'sha256').toString('hex'))));

const challenge = async () => (await fetch(base + '/api/login')).json();
const prove = (secret, c) => toHex(hmac(utf8(toHex(pbkdf2(utf8(secret), utf8(c.salt), c.rounds)))).sign(utf8(c.nonce)));
const send = (nonce, proof) => fetch(base + '/api/login', {method: 'POST', body: `nonce=${nonce}&proof=${proof}`});
const login = async secret => { const c = await challenge(); return send(c.nonce, prove(secret, c)); };
const cookieOf = r => (r.headers.get('set-cookie') ?? '').split(';')[0];

check('another site cannot show the page in a frame', home.headers.get('x-frame-options') === 'DENY');
check('the code has 8 digits', /^\d{8}$/.test(CODE), CODE);
check('only the owner can read the codes', CODE_MODE === '600 600', CODE_MODE);

const calls = [['GET', '/api/status'], ['GET', '/api/systems'], ['GET', '/api/conf'], ['PUT', '/api/conf'],
  ['PUT', '/api/upload?target=roms/snes&name=a.sfc'], ['DELETE', '/api/file?target=roms/snes&name=a.sfc'], ['POST', '/api/logout']];
for (const cookie of ['', 'romakase_session=', 'romakase_session=' + '0'.repeat(64)]) {
  const all = await Promise.all(calls.map(([method, path]) => fetch(base + path, {method, headers: {cookie}})));
  check(`401 for every call with the cookie "${cookie.slice(0, 22)}"`, all.every(r => r.status === 401), all.map(r => r.status));
}
check('no file from a call without a login', !existsSync(FILES + '/roms/snes/a.sfc'));

const byPassword = await login(PASSWORD);
const setCookie = byPassword.headers.get('set-cookie') ?? '';
check('log in with the password', byPassword.status === 200, byPassword.status);
check('the cookie is HttpOnly and SameSite=Strict', /HttpOnly/.test(setCookie) && /SameSite=Strict/.test(setCookie), setCookie);
const byCode = await login(CODE);
check('log in with the code', byCode.status === 200, byCode.status);
check('each login has its own session', cookieOf(byCode) !== cookieOf(byPassword));

const headers = {cookie: 'other=1; ' + cookieOf(byCode)};
const call = (method, path, body) => fetch(base + path, {method, headers, body});
check('status after the login', (await call('GET', '/api/status')).status === 200);
const name = `it's "<img src=x>" & 100%.sfc`;
const query = `target=roms/snes&name=${encodeURIComponent(name)}`;
const big = bytes(200000);
check('upload', (await call('PUT', '/api/upload?' + query, big)).status === 200);
check('the upload has the same bytes', Buffer.from(big).equals(readFileSync(FILES + '/roms/snes/' + name)));
const list = await (await call('GET', '/api/systems')).json();
check('the list has the file', list.targets.find(t => t.id === 'roms/snes').files.some(f => f.name === name && f.size === 200000));
check('no upload outside the folders', (await call('PUT', '/api/upload?target=roms/snes&name=..%2Fx', 'x')).status === 400 &&
  (await call('PUT', '/api/upload?target=system/access&name=webdrop', 'x')).status === 400);
check('delete', (await call('DELETE', '/api/file?' + query)).status === 200 && !existsSync(FILES + '/roms/snes/' + name));
const conf = 'ui.music=0\n' + '# text\n'.repeat(3000);
check('save the settings', (await call('PUT', '/api/conf', conf)).status === 200 && await (await call('GET', '/api/conf')).text() === conf);
check('no handler text in the page', !/onclick="/.test(page));

// The second card of a handheld.
const text = path => existsSync(path) ? readFileSync(path, 'utf8') : null;
const put = (target, name, body) => call('PUT', `/api/upload?target=${target}&name=${name}`, body).then(r => r.status);
const state = async () => (await call('GET', '/api/status')).json();
check('no second card in the status', !('card_free_bytes' in await state()));
check('a call without the card does not make its folder', (await call('DELETE', '/api/file?target=roms/snes&name=a.sfc&card=1')).status === 404 &&
  !existsSync(CARD));
await put('roms/snes', 'old.sfc', 'one');
mkdirSync(CARD + '/roms', {recursive: true});
check('the status has the free space of the second card', (await state()).card_free_bytes > 0);
check('a new game goes to the second card', await put('roms/snes', 'new.sfc', 'two') === 200 &&
  text(CARD + '/roms/snes/new.sfc') === 'two' && !existsSync(FILES + '/roms/snes/new.sfc'));
check('a game of the system card stays there', await put('roms/snes', 'old.sfc', 'three') === 200 &&
  text(FILES + '/roms/snes/old.sfc') === 'three' && !existsSync(CARD + '/roms/snes/old.sfc'));
check('a BIOS file goes to the system card', await put('bios', 'a.bin', 'b') === 200 && text(FILES + '/bios/a.bin') === 'b');
const cards = (await (await call('GET', '/api/systems')).json()).targets.find(t => t.id === 'roms/snes').files
  .map(f => f.name + (f.card ? '@card' : '')).join(' ');
check('the list shows the files of both cards', cards === 'old.sfc new.sfc@card', cards);
check('no path out of the second card', await put('roms/..', 'x', 'x') === 400 &&
  (await call('DELETE', '/api/file?target=bios&name=a.bin&card=1')).status === 400);
check('delete on the second card', (await call('DELETE', '/api/file?target=roms/snes&name=new.sfc&card=1')).status === 200 &&
  !existsSync(CARD + '/roms/snes/new.sfc'));
if (process.getuid() !== 0) {
  chmodSync(CARD + '/roms', 0o555);
  check('a read-only card gets no upload', !('card_free_bytes' in await state()) && await put('roms/snes', 'c.sfc', 'c') === 200 &&
    text(FILES + '/roms/snes/c.sfc') === 'c');
  chmodSync(CARD + '/roms', 0o755);
}
rmSync(CARD, {recursive: true});
check('uploads work after the card is gone', await put('roms/snes', 'd.sfc', 'd') === 200 && text(FILES + '/roms/snes/d.sfc') === 'd');
let pageError = '';
try { new Function(`return async () => {${page.split('<script>')[1].split('</script>')[0]}}`); } catch (error) { pageError = error.message; }
check('the script of the page has no syntax error', !pageError, pageError);

check('log out', (await call('POST', '/api/logout')).status === 200 && (await call('GET', '/api/status')).status === 401);
check('the other session stays', (await fetch(base + '/api/status', {headers: {cookie: cookieOf(byPassword)}})).status === 200);

// The phone gamepad.
const wait = ms => new Promise(done => setTimeout(done, ms));
const padLogin = async secret => {
  const c = await challenge();
  return fetch(base + '/api/login', {method: 'POST', body: `nonce=${c.nonce}&proof=${prove(secret, c)}&for=pad`});
};
const pads = () => existsSync(PADS) ? readFileSync(PADS, 'utf8').trim().split('\n') : [];
const frame = (opcode, data, mask = [1, 2, 3, 4]) => Buffer.from([0x80 | opcode, 0x80 | data.length, ...mask, ...data.map((b, i) => b ^ mask[i % 4])]);
const press = (buttons, x = 0, y = 0) => frame(2, [buttons & 255, buttons >> 8, x & 255, y & 255]);
// Opens a WebSocket by hand, so that the test can send wrong data too. `out` collects the answers.
const phone = async (cookie, {origin = base, early = Buffer.alloc(0)} = {}) => {
  const socket = connect(new URL(base).port, '127.0.0.1');
  const p = {socket, out: Buffer.alloc(0), ended: false, send: data => socket.write(data)};
  socket.on('data', data => { p.out = Buffer.concat([p.out, data]); }).on('close', () => { p.ended = true; }).on('error', () => {});
  socket.write(Buffer.concat([Buffer.from(`GET /api/pad HTTP/1.1\r\nHost: ${new URL(base).host}\r\nOrigin: ${origin}\r\nConnection: Upgrade\r\n` +
    `Upgrade: websocket\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\nCookie: ${cookie}\r\n\r\n`), early]));
  await wait(150);
  p.head = p.out.toString('latin1').split('\r\n\r\n')[0];
  p.out = p.out.subarray(p.head.length + 4);
  return p;
};
const padPage = await (await fetch(base + '/pad')).text();
check('the page of the gamepad has the login', padPage.includes('function pbkdf2') && padPage.endsWith('</html>\n'));
let syntax = '';
try { new Function(`return async () => {${padPage.split('<script>')[1].split('</script>')[0]}}`); } catch (error) { syntax = error.message; }
check('the script of the gamepad has no syntax error', !syntax, syntax);
check('the two codes are different', PAD_CODE !== CODE && /^\d{8}$/.test(PAD_CODE));
check('the code of the gamepad does not open Web Drop', (await login(PAD_CODE)).status === 403);
const padEntry = await padLogin(PAD_CODE);
const padCookie = cookieOf(padEntry);
check('log in to the gamepad', padEntry.status === 200 && padCookie.startsWith('romakase_pad='), padCookie);
const asSession = {cookie: padCookie.replace('romakase_pad', 'romakase_session')};
check('the session of the gamepad opens no files', (await Promise.all(calls.map(([method, path]) =>
  fetch(base + path, {method, headers: asSession})))).every(r => r.status === 401));
check('no gamepad without a login', (await fetch(base + '/api/pad')).status === 401 && (await phone('')).head.startsWith('HTTP/1.1 401'));
check('no gamepad from another website', (await phone(padCookie, {origin: 'http://evil.example'})).head.startsWith('HTTP/1.1 403') && !pads().length, pads());

const one = await phone(padCookie, {early: press(1)});
check('the handshake', one.head.startsWith('HTTP/1.1 101') && one.head.includes('Sec-WebSocket-Accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo='), one.head);
one.send(Buffer.concat([press(1 | 128), press(2048 | 8192, -127, 127)]));
one.send(press(0, -128, 5).subarray(0, 5));
await wait(100);
one.send(press(0, -128, 5).subarray(5));
await wait(100);
check('buttons, the stick and a message in 2 parts', pads().join() === '1 new,1 1 0 0,1 129 0 0,1 10240 -127 127,1 0 -127 5', pads());
one.send(press(0x8000 | 4));
one.send(frame(9, [104, 105]));
await wait(100);
check('the phone gets its answers', one.out.equals(Buffer.from([0x82, 1, 0x31, 0x8a, 2, 104, 105])) && pads().at(-1) === '1 4 0 0', [...one.out]);
one.socket.destroy();
await wait(150);
check('a lost phone releases its buttons', pads().at(-1) === '1 0 0 0', pads());
const again = await phone(padCookie, {early: press(2)});
check('the phone comes back as the same gamepad', pads().at(-1) === '1 2 0 0' && !pads().includes('2 new'), pads());
const newer = await phone(padCookie, {early: press(8)});
again.send(press(64));
await wait(150);
check('the newest connection of a phone has the control', pads().at(-1) === '1 8 0 0' && again.ended, pads());
for (const [text, data] of [['no mask', Buffer.from([0x82, 1, 0])], ['a long message', Buffer.from([0x82, 0xfe, 1, 0])], ['a part', Buffer.from([0x02, 0x81, 0, 0, 0, 0, 0])]]) {
  const wrong = await phone(padCookie);
  wrong.send(data);
  await wait(150);
  check(`wrong data ends the connection: ${text}`, wrong.ended);
}
const others = [];
for (let i = 0; i < 4; i++) others.push(await phone(cookieOf(await padLogin(i ? PAD_CODE : PASSWORD)), {early: press(1)}));
check('4 phones at most', pads().filter(line => line.endsWith('new')).length === 4 && others[3].out.toString().includes('4 phones'), pads());
const silent = Date.now();
while (!others[0].ended && Date.now() - silent < 8000) { for (const p of others.slice(1, 3)) p.send(press(1)); await wait(200); }
check('a silent phone leaves, the others stay', others[0].ended && !others[1].ended && pads().at(-1) === '2 0 0 0', pads());
others[1].send(frame(8, []));
await wait(150);
check('a phone that closes the page leaves', others[1].ended);
void newer;

const c = await challenge();
check('a nonce works', (await send(c.nonce, prove(CODE, c))).status === 200);
check('a nonce works only once', (await send(c.nonce, prove(CODE, c))).status === 403);
check('an unknown nonce', (await send('f'.repeat(32), prove(CODE, {...c, nonce: 'f'.repeat(32)}))).status === 403);
check('a wrong password', (await login('romakase')).status === 403);
check('an empty proof', (await send((await challenge()).nonce, '')).status === 403);
for (let i = 0; i < 6; i++) await send('x', 'y');
const blocked = await login(PASSWORD);
check('10 wrong logins block the next one', blocked.status === 429, blocked.status);
check('a session works during the block', (await fetch(base + '/api/status', {headers: {cookie: cookieOf(byPassword)}})).status === 200);

console.log('failures:', failures);
process.exit(failures ? 1 : 0);
JS
