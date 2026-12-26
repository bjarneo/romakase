# RomakaseOS games

RomakaseOS runs games of two engines, side by side in the same section:

| Engine | Language | File | Where the code is |
|---|---|---|---|
| [LÖVE 11.5](https://love2d.org/) | Lua | `.love`, a ZIP archive with `main.lua` at its root | `games/<slug>/` |
| [b2d](https://github.com/bjarneo/b2d) | Blood | `.b2d`, one program for one kind of processor | The repository of the game |

The rules for controls, screens and `meta.yml` on this page are the same for both. The other parts are about LÖVE, except [Games of b2d](#games-of-b2d).

## Create a LÖVE game

1. Install LÖVE 11.5, Python 3 and PyYAML.
2. Copy the template with `cp -r games/TEMPLATE games/my-game`.
3. Set `name`, `desc`, `genre` and `players` in `games/my-game/meta.yml`. Add `kids: true` when the game is right for small children. [Kids mode](../README.md#kids-mode) then picks it first.
4. Edit `games/my-game/main.lua`.
5. Run `./scripts/play-game.sh games/my-game`.
6. Add a gameplay capture at `games/my-game/screenshot.png`. Use a 960 by 544 PNG for the library.
7. Check the package with `./scripts/play-game.sh --validate`.
8. Create the archive with `python3 scripts/pack-games.py pack games/my-game my-game.love`.
9. Test the archive with `love my-game.love`.

The package script reads each game directory and includes local assets and linked modules. It excludes `meta.yml` and `screenshot.png` from the archive.
The OS package installs games, screenshots and `gamelist.xml` under `/usr/share/romakase/games`.
To add a game manually, copy the archive to `/userdata/roms/romakase/`.

## Games of b2d

The ten demo games of b2d are a part of RomakaseOS: Cavern, Drift, Dunes, Gems, Hop, Horde, Koi, Pulse, Siege and Swarm. Their folders in `games/` have only `meta.yml`, with `engine: b2d`, and `screenshot.png`. `packages/romakase-games/PKGBUILD` downloads the programs from a release of b2d. It has the version and a checksum of each file.

- To play one on your computer, run `./scripts/play-game.sh games/koi`.
- To move to a newer release of b2d, change `_b2d` and the checksums in the `PKGBUILD`, and increase `pkgrel`.
- To test the games of both engines in a container, run `./scripts/test-games.sh`.

### Make your own

[The guide of b2d](https://github.com/bjarneo/b2d/blob/master/docs/getting-started.md) starts from zero. A `.b2d` file is a program, so each device needs its own:

| Device | Processor | Command |
|---|---|---|
| PC | `x86_64` | `BLOOD_CPU=generic blood build my-game.main --release` |
| Anbernic H700 | `aarch64` | The same with `--target linux-arm64`. See [Handhelds and other ARM computers](https://github.com/bjarneo/b2d/blob/master/docs/sharing.md#handhelds-and-other-arm-computers). |

`BLOOD_CPU=generic` is necessary. Without it, the program stops on the handheld and on PCs without AVX2.

Copy the file to `/userdata/roms/romakase/` with the ending `.b2d`, for example with Web Drop. The launcher marks it as a program. If the file is for another processor, the launcher shows that the game did not start.

The launcher helps a b2d game in the same way as a LÖVE game: the loading screen, the frame rate, the countdown of kids mode, and saves in `/userdata/saves/romakase`. It also makes the game fill the screen, and gives it the buttons by their label. So `.A` is the button with the letter A, also on a Nintendo controller.

## Share a game

The community page takes LÖVE games. A LÖVE game can also stay in its own GitHub repository. Tag a release with the `.love` file, then add the link to `community/`. The game shows on the website and in the launcher under `Community`. [community/README.md](../community/README.md) has the steps and the rules.

## Runtime of LÖVE

Use `love.load`, `love.update` and `love.draw` for a standalone game. Use the LuaJIT syntax that LÖVE 11.5 supports.
Set a unique `t.identity` in `conf.lua`. Store progress with `love.filesystem`.
The launcher sets `XDG_DATA_HOME` to `/userdata/saves/romakase` for original games.
The launcher draws the frame rate over the top right corner of the game when **Show FPS** is on. A game needs no code for it.
The launcher shows its loading screen until the first picture of the game. Do slow work in `love.load`, before that picture.

Lava Chicken uses its own renderer and physics. It keeps the `chicken` package name and save directory. Four games share `games/studio.lua` for graphics, sound, controls and progress.
`games/arcade.lua` manages acts, menus and music for Duel Tanks, Maki Stack and Neon Drift.
The packer includes these files in each archive. Each game runs independently.

## Controls

Support a D-pad and a keyboard. Accept either A or B to start and retry.
Use Start to pause. Reserve Back plus Start and Right Shift plus Enter to quit.
Support Escape as an alternative. A game must not need a mouse. Check both the 640 by 480 handheld layout and a widescreen layout.

The four games that use `studio.lua` map arrows to movement, Z and X to actions, S to the special action and P to pause.
Duel Tanks maps player two to I, J, K and L for movement, N or M for fire and H for reflection.

### The b2d games

The D-pad and the left stick move. The help at the bottom of each game shows its buttons.
Start pauses, and Back plus Start quits. Until a player presses a button, each game plays itself.

### Lava Chicken

Use Left and Right to select a world. Press Z to start Wild Worlds, X for Story or S for Arcade.
The gamepad equivalents are A, B and X.

In Wild Worlds, press Z to flap. Hold X to dash. Press Down in the air to slam.
Press C for Lava Roar. The gamepad equivalents are A, B, Down and Y.
Press P or Start to pause.

Dash through the titan's mark or use Lava Roar near it. Two counters earn the titan's help against the guardian.
The chicken revives once per attempt. The game saves each world's best score in `worlds.txt`.
