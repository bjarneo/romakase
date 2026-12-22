#!/usr/bin/env bash
#
# Test the Web Drop login. The script compiles only the server and runs the
# JavaScript of its page in Node.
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
jobs=()
for src in "$TMP/main.cpp" "$APP"/{webdrop,webdrop_auth,config,net_bt,process}.cpp; do
  "${CXX:-g++}" -std=c++20 -O1 -Wall -Wextra -I"$APP" -c -o "$TMP/$(basename "$src" .cpp).o" "$src" &
  jobs+=($!)
done
for job in "${jobs[@]}"; do wait "$job"; done
"${CXX:-g++}" -o "$TMP/webdrop" "$TMP"/*.o -lcrypto -pthread

mkdir -p "$TMP/userdata/system/access" "$TMP/userdata/roms/snes" "$TMP/userdata/bios" "$TMP/run"
password='correct horse 9"<é'
printf '%s\n' "$password" | "$TMP/webdrop" --hash-password >"$TMP/userdata/system/access/webdrop"

port=$((20000 + RANDOM % 20000))
RUNTIME_DIRECTORY="$TMP/run" "$TMP/webdrop" --port "$port" --userdata "$TMP/userdata" 2>/dev/null &
server=$!
for _ in {1..100}; do [[ -s "$TMP/run/code" ]] && break; sleep 0.05; done

PASSWORD="$password" CODE="$(<"$TMP/run/code")" CODE_MODE="$(stat -c %a "$TMP/run/code")" URL="http://127.0.0.1:$port" \
  FILES="$TMP/userdata" node --input-type=module - <<'JS'
import {createHash, createHmac, pbkdf2Sync} from 'node:crypto';
import {existsSync, readFileSync} from 'node:fs';

const {PASSWORD, CODE, CODE_MODE, URL: base, FILES} = process.env;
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
check('only the owner can read the code', CODE_MODE === '600', CODE_MODE);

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

check('log out', (await call('POST', '/api/logout')).status === 200 && (await call('GET', '/api/status')).status === 401);
check('the other session stays', (await fetch(base + '/api/status', {headers: {cookie: cookieOf(byPassword)}})).status === 200);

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
