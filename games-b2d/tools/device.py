#!/usr/bin/env python3
"""Put b2d games of this folder on a handheld with RomakaseOS, or measure their speed there.

Usage:
  tools/device.py install user@host SLUG... [--kids]
  tools/device.py measure user@host SLUG... [--scene "SCENE"] [--seconds N]

`install` builds each game for ARM. It copies the program and the picture, and adds the game to the launcher list.
It keeps all other entries, and it saves the old list as `gamelist.xml.before-SLUG`.
With `--kids`, each profile in kids mode shows these games, also those without `kids: true` in `meta.yml`.
A later install keeps this mark.

`measure` shows the scene of each game in `SCENES` on the screen of the device, so close the game there first.
It starts the programs from a folder in /tmp, with a folder for saves of its own.

SSH is the command for the connection, such as SSH="ssh -p 2222".
"""
import argparse
import hashlib
import os
import shlex
import subprocess
import sys
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
OUT = HERE.parent / "out" / "b2d-arm"
ARM = Path(os.environ.get("B2D_ARM", Path.home() / ".cache/arm-build"))
SSH = shlex.split(os.environ.get("SSH", "ssh"))
ROMS, PICTURES = "/userdata/roms/romakase", "/userdata/media/romakase/screenshots"

# A scene with much on the screen for each game. The games explain their scenes in src/main.blood.
SCENES = {
    "clouds": ["won 2", "end", "two 2 30"],
    "curling": ["title", "run2"],
    "dragon": ["day5-work", "day10-work", "day15-work"],
    "ducks": ["fight 15 work", "fight 14 work", "ending"],
    "farhaul": ["title", "space 2 11", "ground 0 0", "ground 16 3", "boss 9", "inside 6 0", "dock 2 1"],
    "firefly": ["title", "play 4 10 2 1 2", "feast 7 0 2"],
    "fishing": ["title", "dive 0", "dive 300", "duel 2"],
    "goats": ["title", "auto"],
    "golf": ["title", "play2000", "play2130", "play2300"],
    "graveyard": ["night 0 2 1", "night 1 13 2", "crowd 1 2"],
    "grudge": ["title", "map 6", "map 11"],
    "moofo": ["n-5", "t-11", "album"],
    "picnic": ["long 10 100", "long 8 100", "long 9 100"],
    "pinball": ["table0", "multi1", "multi2"],
    "powder": ["zone2", "night", "race1"],
    "shadows": ["scene 5", "scene2 18", "scene 11", "title"],
    "snails": ["work6", "work3", "work7"],
    "spin": ["way 9 5", "way 17 4", "way 24 4", "title"],
    "sumo": ["title", "arena1"],
    "underbed": ["race 7", "race 4", "race 3"],
    "yarn": ["win-0", "play-4", "play-11"],
}


def remote(host, command, data=None, text=False):
    return subprocess.run([*SSH, host, command], input=data, stdout=subprocess.PIPE, check=True, text=text).stdout


def send(host, file, to, mode="644"):
    """The device sees the new file only when it is complete."""
    to = shlex.quote(to)
    remote(host, f"cat > {to}.part && chmod {mode} {to}.part && mv {to}.part {to}", Path(file).read_bytes())


def build(slug):
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"{slug}.b2d"
    subprocess.run([HERE / "tools/build.sh", slug, "pack", out, "arm64"], check=True, stdout=subprocess.DEVNULL)
    return out


def merged(old, slugs, kids=False):
    """The launcher list with an entry for each game. A new entry takes the place of an old one."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("pack_games", HERE.parent / "scripts/pack-games.py")
    pack = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pack)
    new = OUT / "gamelist-new.xml"
    pack.write_gamelist([(s, ".b2d", pack.load_meta(HERE / s)) for s in slugs], new)
    parser = lambda: ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
    root = ET.fromstring(old, parser()) if old.strip() else ET.Element("gameList")
    # With this comment, an update of the system writes its own list over this one.
    for node in [n for n in root if n.tag is ET.Comment and "Managed by romakase-games" in (n.text or "")]:
        root.remove(node)
    paths = {f"./{s}.b2d" for s in slugs}
    marked = paths if kids else set()
    for node in [n for n in root if n.tag == "game" and n.findtext("path") in paths]:
        if node.findtext("kidgame") == "true":
            marked = marked | {node.findtext("path")}
        root.remove(node)
    for node in ET.parse(new).getroot().iter("game"):
        if node.findtext("path") in marked and node.find("kidgame") is None:
            ET.SubElement(node, "kidgame").text = "true"
        root.append(node)
    ET.indent(root, space="    ")
    return ('<?xml version="1.0"?>\n' + ET.tostring(root, encoding="unicode") + "\n").encode()


def install(host, slugs, kids):
    with ThreadPoolExecutor(4) as pool:
        files = dict(zip(slugs, pool.map(build, slugs)))
    old = remote(host, f"cat {ROMS}/gamelist.xml 2>/dev/null || true")
    new = merged(old, slugs, kids)
    remote(host, f"mkdir -p {PICTURES}; [ ! -f {ROMS}/gamelist.xml ] || cp -n {ROMS}/gamelist.xml {ROMS}/gamelist.xml.before-{slugs[0]}")
    for s, file in files.items():
        # A program that is the same stays as it is, because somebody can play it now.
        there = remote(host, f"sha256sum {ROMS}/{s}.b2d 2>/dev/null || true", text=True).split()
        same = there[:1] == [hashlib.sha256(file.read_bytes()).hexdigest()]
        if not same:
            send(host, HERE / s / "screenshot.png", f"{PICTURES}/{s}.png")
            send(host, file, f"{ROMS}/{s}.b2d", "755")
        print(f"{s}: {'no change' if same else f'{file.stat().st_size / 1e6:.1f} MB'}", flush=True)
    (OUT / "gamelist.xml").write_bytes(new)
    send(host, OUT / "gamelist.xml", f"{ROMS}/gamelist.xml")
    print(f"the launcher list has {new.count(b'<game>')} games, before {old.count(b'<game>')}")


RUN = r"""
set -u
cd "$1"; scene=$2; out=$1/result; rm -f "$out"
while IFS= read -r -d '' pair; do
  if [[ "$pair" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then export "$pair" 2>/dev/null || true; fi
done <"/proc/$(pgrep -o -x romakase-ui)/environ"
if pgrep -f '^love |\.b2d$|^romakase-play' >/dev/null; then echo busy; exit; fi
export XDG_DATA_HOME=$1/save RK_SCENE=$scene FRAMES_SECONDS=$3 FRAMES_OUT=$out LD_PRELOAD="$1/frames.so /usr/lib/romakase/b2d-window.so"
timeout $(($3 + 40)) "./$4" >"$1/log" 2>&1
[ -s "$out" ] && cat "$out" || { echo failed; tail -3 "$1/log"; }
"""


def measure(host, slugs, scene, seconds):
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(["bwrap", "--dev-bind", "/", "/", "--bind", ARM / "sys/usr/include", "/usr/include", "--setenv", "HOME", Path.home(),
                    ARM / "arm-cc", "--target=aarch64-linux-gnu", "-O2", "-shared", "-fPIC", "-o", OUT / "frames.so", HERE / "tools/frames.c", "-ldl"], check=True)
    folder = remote(host, "mkdir -p -m 700 /tmp/b2d-speed/save; echo /tmp/b2d-speed", text=True).strip()
    send(host, OUT / "frames.so", f"{folder}/frames.so")
    print(f"{'game':10} {'scene':18} {'FPS':>5} {'late':>10} {'frame ms: middle, 95 %, longest':>32} {'work ms: middle, 95 %, longest':>32}")
    try:
        for s in slugs:
            file = build(s)
            send(host, file, f"{folder}/{s}", "755")
            for one in [scene] if scene else SCENES[s]:
                told = remote(host, f"bash -s -- {folder} {shlex.quote(one)} {seconds} {s}", RUN, text=True).strip()
                n = told.split()
                if len(n) != 9:
                    print(f"{s:10} {one:18} {told}", flush=True)
                    if told == "busy":
                        sys.exit("a game runs on the device. Close it, then measure again")
                    continue
                print(f"{s:10} {one:18} {int(n[0]) / float(n[1]):5.1f} {n[2] + ' of ' + n[0]:>10} {', '.join(n[3:6]):>32} {', '.join(n[6:9]):>32}", flush=True)
            remote(host, f"rm -f {folder}/{s}")
    finally:
        remote(host, f"rm -rf {folder}")


if __name__ != "__main__":
    raise SystemExit("start this file as a program")
parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("what", choices=["install", "measure"])
parser.add_argument("host")
parser.add_argument("slug", nargs="+")
parser.add_argument("--kids", action="store_true")
parser.add_argument("--scene", default="")
parser.add_argument("--seconds", type=int, default=8)
args = parser.parse_args()
for s in args.slug:
    if not (HERE / s / "meta.yml").is_file():
        sys.exit(f"no such game: {s}")
if args.what == "install":
    install(args.host, args.slug, args.kids)
else:
    measure(args.host, args.slug, args.scene, args.seconds)
