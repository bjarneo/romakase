#!/usr/bin/env bash
#
# Test the community games of the launcher: the list, the covers, an install, a
# new version and a removal. The script compiles only this part of the launcher.
# A small web server in Node takes the place of the website and of GitHub.
#
# Needs a C++20 compiler, the OpenSSL headers, curl and Node.
#
# Usage: ./scripts/test-community.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/packages/romakase-ui/app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/main.cpp" <<'CPP'
#include "community.hpp"
#include "library.hpp"
#include <chrono>
#include <cstdio>
#include <thread>
int main(int, char** argv) {
    const std::string user = argv[1], url = argv[2], command = argv[3], id = argv[4];
    rk::Paths paths;
    paths.roms_dir = user + "/roms";
    paths.media_dir = user + "/media";
    paths.community_dir = user + "/system/community";
    paths.community_url = url;
    if (command == "library") {
        for (const auto& system : rk::scan_library(paths, {}))
            for (const auto& g : system.games)
                std::printf("%s|%s|%s|%s|%s\n", g.filename.c_str(), g.title.c_str(), g.desc.c_str(), g.genre.c_str(), g.cover_path.c_str());
        return 0;
    }
    if (command == "remove") {
        std::puts(rk::remove_community_game(paths, id).c_str());
        return 0;
    }
    const auto list = rk::fetch_community_games(paths, {});
    if (!list.error.empty()) std::puts(list.error.c_str());
    if (command == "list") {
        for (const auto& g : list.games) std::printf("%s|%s|%d\n", g.id.c_str(), g.name.c_str(), static_cast<int>(g.state));
    }
    if (command == "covers") rk::fetch_community_covers(paths, list.games, {});
    for (const auto& g : list.games) {
        if (g.id != id) continue;
        if (command == "install") std::puts(rk::install_community_game(paths, g, {}).c_str());
        if (command == "stop") {
            std::jthread worker([&](std::stop_token stop) { std::puts(rk::install_community_game(paths, g, stop).c_str()); });
            std::this_thread::sleep_for(std::chrono::milliseconds(300));
        }
    }
}
CPP
jobs=()
for src in "$TMP/main.cpp" "$APP"/{community,config,library,process}.cpp; do
  "${CXX:-g++}" -std=c++20 -O1 -Wall -Wextra -I"$APP" -c -o "$TMP/$(basename "$src" .cpp).o" "$src" &
  jobs+=($!)
done
for job in "${jobs[@]}"; do wait "$job"; done
"${CXX:-g++}" -o "$TMP/community" "$TMP"/*.o -lcrypto -pthread

DIR="$TMP" node --input-type=module - <<'JS'
import {execFile} from 'node:child_process';
import {createHash} from 'node:crypto';
import {existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync} from 'node:fs';
import {createServer} from 'node:http';
import {promisify} from 'node:util';

const {DIR} = process.env;
const user = DIR + '/userdata';
const rom = id => `${user}/roms/romakase/${id}.love`;
const covers = user + '/system/community/covers';
mkdirSync(user + '/roms/romakase', {recursive: true});

let failures = 0;
const check = (name, ok, detail = '') => {
  console.log(ok ? 'PASS ' : 'FAIL ', name, ok ? '' : JSON.stringify(detail));
  if (!ok) failures++;
};

const files = {};
let seen = [];
const server = createServer((request, response) => {
  seen.push(request.url);
  const body = files[request.url];
  if (request.url === '/slow.love') return void response.write('x'); // never ends
  if (request.url === '/moved.love') return void response.writeHead(302, {Location: '/one.love'}).end();
  if (body === undefined) return void response.writeHead(404).end();
  response.end(body);
}).listen(0, '127.0.0.1');
await new Promise(ready => server.once('listening', ready));
const base = `http://127.0.0.1:${server.address().port}`;

const run = async (command, id = '-', url = base + '/index.json') =>
  (await promisify(execFile)(DIR + '/community', [user, url, command, id])).stdout.trim();
const hash = data => createHash('sha256').update(data).digest('hex');
const game = (id, data, more = {}) => ({
  id, name: `Name of ${id}`, desc: `The "best"\u0007 game — ${id} 🍣`, genre: 'Puzzle', players: '1', author: 'someone',
  repo: 'https://github.com/someone/' + id, cover: `${base}/${id}.webp`, version: 'v1', date: '2026-12-24',
  file: `${base}/${id}.love`, size: Buffer.byteLength(data), sha256: hash(data), ...more});
const publish = (games, more = {}) => {
  // Escape each character above ASCII, so that the test also covers \u in the reader.
  files['/index.json'] = JSON.stringify({format: 1, games, ...more})
    .replace(/[\u0080-\uffff]/g, c => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));
};

const one = 'first version of one'.repeat(5000);
files['/one.love'] = one;
files['/one.webp'] = 'cover of one';
files['/two.webp'] = 'cover of two';
const all = [
  game('one', one),
  game('two', 'x', {sha256: hash('y')}),
  game('mine', 'x'),
  game('gone', 'x'),
  game('slow', 'x'.repeat(100)),
  game('moved', one),
  game('huge', 'x', {size: 2 ** 52}),
];
const bad = [
  game('../../evil', one), game('', one), game('Upper', one), game('-dash', one),
  game('no-file', one, {file: 'file:///etc/passwd'}), game('quote', one, {file: base + '/a"\noutput = "x'}),
  game('no-hash', one, {sha256: ''}), game('no-size', one, {size: 0}), {id: 'empty'},
];
publish([...all, ...bad], {later: [{a: [1, 2]}, null, true]});
writeFileSync(rom('mine'), 'a file of the player');

let out = await run('list');
check('the list has the good games in the order of the website', out ===
  all.map(g => `${g.id}|${g.name}|0`).join('\n'), out);

await run('covers');
check('covers', existsSync(covers) && readdirSync(covers).sort().join() === 'one.webp,two.webp', existsSync(covers) && readdirSync(covers));
seen = [];
await run('covers');
check('a cover loads one time', !seen.includes('/one.webp') && seen.includes('/gone.webp'), seen);

check('install', (out = await run('install', 'one')) === '' && readFileSync(rom('one'), 'utf8') === one, out);
check('the list shows the installed game', (await run('list')).startsWith('one|Name of one|1'));
out = await run('library');
check('the library has the title, the text and the cover', out.includes(
  `one.love|Name of one|The "best"\u0007 game — one 🍣|Puzzle|${user}/media/romakase/covers/one.webp`), out);
check('a redirect works', (await run('install', 'moved')) === '' && readFileSync(rom('moved'), 'utf8') === one);

out = await run('install', 'two');
files['/two.love'] = 'x';
const wrong = await run('install', 'two');
check('an absent file', out.includes('did not finish'), out);
check('a file with another hash', wrong.includes('not the one from the list') && !existsSync(rom('two')), wrong);
files['/mine.love'] = 'x';
out = await run('install', 'mine');
check('a file of the player stays', out.includes('another mine.love') && readFileSync(rom('mine'), 'utf8') === 'a file of the player', out);
check('a full drive', (out = await run('install', 'huge')).includes('free space'), out);
const start = Date.now();
out = await run('stop', 'slow');
check('a stop ends the download', Date.now() - start < 3000 && !existsSync(rom('slow')), out);
check('no part of a file stays', readdirSync(user + '/system/community').sort().join() === 'covers,installed.json',
  readdirSync(user + '/system/community'));

const next = 'second version of one';
files['/one.love'] = next;
files['/one-2.webp'] = 'new cover';
publish([game('one', next, {version: 'v2', cover: base + '/one-2.webp'})]);
check('the list shows a new version', (await run('list')) === 'one|Name of one|2');
await run('covers');
check('old covers go away', readdirSync(covers).join() === 'one-2.webp', readdirSync(covers));
check('install the new version', (await run('install', 'one')) === '' && readFileSync(rom('one'), 'utf8') === next &&
  readFileSync(user + '/media/romakase/covers/one.webp', 'utf8') === 'new cover');

check('remove', (await run('remove', 'one')) === '' && !existsSync(rom('one')) &&
  !existsSync(user + '/media/romakase/covers/one.webp'));
check('the list shows the removed game as new', (await run('list')) === 'one|Name of one|0');
check('only a game of the list can go', (await run('remove', 'mine')).includes('not installed') && existsSync(rom('mine')));
rmSync(rom('moved'));
publish([game('moved', one)]);
check('a game that the player deleted is new', (await run('list')) === 'moved|Name of moved|0');

publish([], {format: 2});
check('a list for a newer launcher', (out = await run('list')).includes('newer system'), out);
for (const text of ['', '<html>', '{"format": 1, "games": [{]}', '{"x": [}', '{"format": 1, "games": [{"id": "one"', '[[[']) {
  files['/index.json'] = text;
  check(`a broken list ends: ${text}`, !(await run('list')).includes('|'));
}
check('no network', (out = await run('list', '-', 'http://127.0.0.1:1/index.json')).includes('Check the network'), out);

server.closeAllConnections();
server.close();
console.log('failures:', failures);
process.exit(failures ? 1 : 0);
JS
