#!/usr/bin/env python3
"""Package the LÖVE and b2d games and generate gamelist.xml."""

import argparse
import shutil
import sys
import xml.etree.ElementTree as ET
import zipfile
from io import BytesIO
from pathlib import Path

import yaml

REQUIRED_META = ("name", "desc", "genre", "players")


def die(msg: str) -> None:
    print(f"pack-games: {msg}", file=sys.stderr)
    sys.exit(1)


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


def pack_love_dir(game_dir: Path, compressed: bool = True) -> bytes:
    buf = BytesIO()
    mode = zipfile.ZIP_DEFLATED if compressed else zipfile.ZIP_STORED
    with zipfile.ZipFile(buf, "w", compression=mode) as zf:
        for path in sorted(game_dir.rglob("*")):
            if not path.is_file():
                continue
            rel = path.relative_to(game_dir)
            if rel.name in ("meta.yml", "screenshot.png") or rel.name.startswith("."):
                continue
            zf.write(path, rel.as_posix())
    return buf.getvalue()


def is_b2d(meta: dict) -> bool:
    engine = meta.get("engine", "love")
    if engine not in ("love", "b2d"):
        die(f"unknown engine '{engine}'. Use love or b2d")
    return engine == "b2d"


def build_cart(game_dir: Path, compressed: bool = True, b2d: str | None = None) -> tuple[bytes, dict, str]:
    """The file of a game. A b2d game is a finished program: b2d is its path, with {} for the name."""
    meta = load_meta(game_dir)
    if is_b2d(meta):
        if b2d is None:
            return b"", meta, ".b2d"
        program = Path(b2d.replace("{}", game_dir.name))
        if not program.is_file() or program.read_bytes()[:4] != b"\x7fELF":
            die(f"{program}: missing, or not a program")
        return program.read_bytes(), meta, ".b2d"
    if not (game_dir / "main.lua").is_file():
        die(f"{game_dir}: missing main.lua")
    return pack_love_dir(game_dir, compressed=compressed), meta, ".love"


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
        if meta.get("kids"):
            ET.SubElement(node, "kidgame").text = "true"
    ET.indent(root, space="    ")
    xml_text = '<?xml version="1.0"?>\n' + ET.tostring(root, encoding="unicode") + "\n"
    out_path.write_text(xml_text, encoding="utf-8")


def cmd_pack(args) -> int:
    game_dir = Path(args.game_dir)
    out_file = Path(args.output)
    cart, _, ext = build_cart(game_dir)
    if ext == ".b2d":
        die(f"{game_dir}: a b2d game packs itself. See docs/game-spec.md")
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
        if args.b2d is None and is_b2d(load_meta(game_dir)):
            continue
        slug = game_dir.name
        # Store uncompressed inside .love so SquashFS/EROFS zstd solid-compresses
        # Lua and WAV assets once and LÖVE skips zlib inflate at game launch.
        cart, meta, ext = build_cart(game_dir, compressed=False, b2d=args.b2d)
        (out_dir / f"{slug}{ext}").write_bytes(cart)
        shot = game_dir / "screenshot.png"
        if shot.is_file():
            shutil.copy2(shot, shots_dir / f"{slug}.png")
        entries.append((slug, ext, meta))

    write_gamelist(entries, out_dir / "gamelist.xml")
    print(f"pack-games: built {len(entries)} games into {out_dir}")
    return 0


def cmd_validate(args) -> int:
    games_dir = Path(args.games_dir)
    games = discover_games(games_dir)
    template = games_dir / "TEMPLATE"
    if template.is_dir():
        games = [template, *games]
    for game_dir in games:
        cart, meta, ext = build_cart(game_dir)
        size = "   from b2d" if ext == ".b2d" else f"{len(cart):9d} B"
        print(f"OK  {game_dir.name:20s}  {ext:5s}  {size}  {meta['name']}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Pack the Romakase games")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_pack = sub.add_parser("pack", help="Pack one game directory into a .love file")
    p_pack.add_argument("game_dir")
    p_pack.add_argument("output")
    p_pack.set_defaults(func=cmd_pack)

    p_all = sub.add_parser("build-all", help="Pack all games and generate gamelist.xml")
    p_all.add_argument("games_dir")
    p_all.add_argument("output_dir")
    p_all.add_argument("--b2d", metavar="PATH", help="Path of the b2d games, with {} for the name. Without it, only LÖVE games")
    p_all.set_defaults(func=cmd_build_all)

    p_val = sub.add_parser("validate", help="Validate all games")
    p_val.add_argument("games_dir")
    p_val.set_defaults(func=cmd_validate)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
