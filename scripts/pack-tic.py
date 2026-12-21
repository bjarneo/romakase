#!/usr/bin/env python3
"""Pack TIC-80 Lua games into .tic cartridges and generate ES-DE gamelist.xml.

Usage:
  pack-tic.py pack <game-dir> <output.tic>
  pack-tic.py build-all <games-dir> <output-dir>
  pack-tic.py validate <games-dir>
"""

import argparse
import os
import re
import shutil
import struct
import sys
import xml.etree.ElementTree as ET
import zipfile
from io import BytesIO
from pathlib import Path

import yaml

CHUNK_TILES = 1
CHUNK_SPRITES = 2
CHUNK_MAP = 4
CHUNK_CODE = 5
CHUNK_SAMPLES = 9
CHUNK_WAVEFORM = 10
CHUNK_PALETTE = 12
CHUNK_DEFAULT = 17

MAX_CODE_BYTES = 65535
REQUIRED_META = ("name", "desc", "genre", "players")
HEX_COLOR = re.compile(r"^#?([0-9a-fA-F]{6})$")


def die(msg: str) -> None:
    print(f"pack-tic: {msg}", file=sys.stderr)
    sys.exit(1)


def encode_chunk(chunk_type: int, data: bytes, bank: int = 0) -> bytes:
    if not (0 <= bank <= 7):
        raise ValueError(f"invalid bank {bank}")
    if not (0 <= chunk_type <= 31):
        raise ValueError(f"invalid chunk type {chunk_type}")
    size = len(data)
    if size > 65535:
        raise ValueError(f"chunk type {chunk_type} exceeds 65535 bytes ({size})")
    header = struct.pack("<BHB", (bank << 5) | chunk_type, size, 0)
    return header + data


def load_meta(game_dir: Path) -> dict:
    meta_path = game_dir / "meta.yml"
    if not meta_path.is_file():
        die(f"{game_dir}: missing meta.yml")
    with open(meta_path, encoding="utf-8") as fh:
        meta = yaml.safe_load(fh)
    if not isinstance(meta, dict):
        die(f"{meta_path}: expected a YAML mapping")
    for key in REQUIRED_META:
        if not meta.get(key):
            die(f"{meta_path}: missing required key '{key}'")
    return meta


def parse_palette(colors) -> bytes:
    if not isinstance(colors, list) or len(colors) != 16:
        raise ValueError("palette must be a list of 16 hex colors")
    out = bytearray()
    for item in colors:
        match = HEX_COLOR.match(str(item).strip())
        if not match:
            raise ValueError(f"invalid hex color '{item}'")
        rgb = match.group(1)
        out.extend((int(rgb[0:2], 16), int(rgb[2:4], 16), int(rgb[4:6], 16)))
    return bytes(out)


def pack_lua_to_tic(lua_text: str, meta: dict) -> bytes:
    code_bytes = lua_text.encode("utf-8")
    if not code_bytes:
        raise ValueError("game.lua is empty")
    if len(code_bytes) > MAX_CODE_BYTES:
        raise ValueError(f"game.lua is {len(code_bytes)} bytes (limit is {MAX_CODE_BYTES})")

    chunks = [
        # Load TIC-80 defaults (Sweetie-16 palette and standard SFX waveforms).
        encode_chunk(CHUNK_DEFAULT, b""),
    ]
    if meta.get("palette"):
        chunks.append(encode_chunk(CHUNK_PALETTE, parse_palette(meta["palette"])))
    chunks.append(encode_chunk(CHUNK_CODE, code_bytes))
    return b"".join(chunks)


def pack_love_dir(game_dir: Path) -> bytes:
    buf = BytesIO()
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(game_dir.rglob("*")):
            if not path.is_file():
                continue
            rel = path.relative_to(game_dir)
            if rel.name in ("meta.yml", "screenshot.png") or rel.name.startswith("."):
                continue
            zf.write(path, rel.as_posix())
    return buf.getvalue()


def build_cart(game_dir: Path) -> tuple[bytes, dict, str]:
    meta = load_meta(game_dir)
    if (game_dir / "main.lua").is_file():
        return pack_love_dir(game_dir), meta, ".love"
    tic_src = game_dir / "game.tic"
    lua_src = game_dir / "game.lua"
    if tic_src.is_file():
        return tic_src.read_bytes(), meta, ".tic"
    if not lua_src.is_file():
        die(f"{game_dir}: missing main.lua, game.lua, or game.tic")
    lua_text = lua_src.read_text(encoding="utf-8")
    if '-- include arcade.lua' in lua_text:
        shared = (game_dir.parent / 'arcade.lua').read_text(encoding='utf-8')
        lua_text = lua_text.replace('-- include arcade.lua', shared)
    if "function TIC(" not in lua_text and "function TIC (" not in lua_text:
        die(f"{lua_src}: missing TIC() main loop function")
    try:
        cart = pack_lua_to_tic(lua_text, meta)
        # Each map bank holds one 240 by 136 background at four bits per pixel.
        for bank, path in enumerate(sorted(game_dir.glob('scene-*.bin'))):
            pixels = path.read_bytes()
            if len(pixels) != 240 * 136 // 2:
                die(f'{path}: invalid screen size')
            cart += encode_chunk(CHUNK_MAP, pixels, bank)
    except ValueError as err:
        die(f"{game_dir}: {err}")
    return cart, meta, ".tic"


def discover_games(games_dir: Path) -> list[Path]:
    if not games_dir.is_dir():
        die(f"games directory not found: {games_dir}")
    result = []
    for entry in sorted(games_dir.iterdir()):
        if not entry.is_dir():
            continue
        if entry.name.startswith(".") or entry.name == "TEMPLATE":
            continue
        result.append(entry)
    return result


def write_gamelist(entries: list[tuple[str, str, dict]], out_path: Path) -> None:
    root = ET.Element("gameList")
    root.append(ET.Comment(" Managed by romakase-games. Remove this line to take ownership. "))
    for slug, ext, meta in entries:
        node = ET.SubElement(root, "game")
        ET.SubElement(node, "path").text = f"./{slug}{ext}"
        ET.SubElement(node, "name").text = str(meta["name"])
        ET.SubElement(node, "desc").text = str(meta["desc"]).strip()
        ET.SubElement(node, "developer").text = str(meta.get("developer", "Romakase"))
        ET.SubElement(node, "publisher").text = str(meta.get("publisher", "Romakase"))
        ET.SubElement(node, "genre").text = str(meta["genre"])
        ET.SubElement(node, "players").text = str(meta["players"])
        if meta.get("releasedate"):
            ET.SubElement(node, "releasedate").text = str(meta["releasedate"])
    ET.indent(root, space="    ")
    xml_text = '<?xml version="1.0"?>\n' + ET.tostring(root, encoding="unicode") + "\n"
    out_path.write_text(xml_text, encoding="utf-8")


def cmd_pack(args) -> int:
    game_dir = Path(args.game_dir)
    out_file = Path(args.output)
    cart, _, _ = build_cart(game_dir)
    out_file.parent.mkdir(parents=True, exist_ok=True)
    out_file.write_bytes(cart)
    return 0


def cmd_build_all(args) -> int:
    games_dir = Path(args.games_dir)
    out_dir = Path(args.output_dir)
    shots_dir = out_dir / "screenshots"
    out_dir.mkdir(parents=True, exist_ok=True)
    shots_dir.mkdir(parents=True, exist_ok=True)

    entries = []
    for game_dir in discover_games(games_dir):
        slug = game_dir.name
        cart, meta, ext = build_cart(game_dir)
        (out_dir / f"{slug}{ext}").write_bytes(cart)
        shot = game_dir / "screenshot.png"
        if shot.is_file():
            shutil.copy2(shot, shots_dir / f"{slug}.png")
        entries.append((slug, ext, meta))

    write_gamelist(entries, out_dir / "gamelist.xml")
    print(f"pack-tic: built {len(entries)} games into {out_dir}")
    return 0


def cmd_validate(args) -> int:
    games_dir = Path(args.games_dir)
    games = discover_games(games_dir)
    template = games_dir / "TEMPLATE"
    if template.is_dir():
        games = [template, *games]
    for game_dir in games:
        cart, meta, ext = build_cart(game_dir)
        print(f"OK  {game_dir.name:20s}  {ext:5s}  {len(cart):6d} B  {meta['name']}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Pack Romakase TIC-80 games")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_pack = sub.add_parser("pack", help="Pack one game directory into a .tic file")
    p_pack.add_argument("game_dir")
    p_pack.add_argument("output")
    p_pack.set_defaults(func=cmd_pack)

    p_all = sub.add_parser("build-all", help="Pack all games and generate gamelist.xml")
    p_all.add_argument("games_dir")
    p_all.add_argument("output_dir")
    p_all.set_defaults(func=cmd_build_all)

    p_val = sub.add_parser("validate", help="Validate all games")
    p_val.add_argument("games_dir")
    p_val.set_defaults(func=cmd_validate)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
