# Romakase games

Romakase launches each original game with LÖVE 11.5. A `.love` file is a ZIP archive with `main.lua` at its root.

## Create a game

1. Install LÖVE 11.5, Python 3 and PyYAML.
2. Copy the template with `cp -r games/TEMPLATE games/my-game`.
3. Set `name`, `desc`, `genre` and `players` in `games/my-game/meta.yml`.
4. Edit `games/my-game/main.lua`.
5. Run `./scripts/play-game.sh games/my-game`.
6. Add a gameplay capture at `games/my-game/screenshot.png`. Use a 960 by 544 PNG for the library.
7. Check the package with `./scripts/play-game.sh --validate`.
8. Create the archive with `python3 scripts/pack-games.py pack games/my-game my-game.love`.
9. Test the archive with `love my-game.love`.

The package script reads each game directory and includes local assets and linked modules. It excludes `meta.yml` and `screenshot.png` from the archive.
The OS package installs games, screenshots and `gamelist.xml` under `/usr/share/romakase/games`.
To add a game manually, copy the archive to `/userdata/roms/romakase/`.

## Runtime

Use `love.load`, `love.update` and `love.draw` for a standalone game. Use the LuaJIT syntax that LÖVE 11.5 supports.
Set a unique `t.identity` in `conf.lua`. Store progress with `love.filesystem`.
The launcher sets `XDG_DATA_HOME` to `/userdata/saves/romakase` for original games.

Chicken uses its own renderer and physics. The four other games share `games/studio.lua` for graphics, sound, controls and progress.
`games/arcade.lua` manages acts, menus and music for Duel Tanks, Maki Stack and Neon Drift.
The packer includes these files in each archive. Each game runs independently.

## Controls

Support a D-pad and a keyboard. Accept either A or B to start and retry.
Use Start to pause. Reserve Back plus Start and Right Shift plus Enter to quit.
Support Escape as an alternative. Check both the 640 by 480 handheld layout and a widescreen layout.

The four games that use `studio.lua` map arrows to movement, Z and X to actions, S to the special action and P to pause.
Duel Tanks maps player two to I, J, K and L for movement, N or M for fire and H for reflection.
