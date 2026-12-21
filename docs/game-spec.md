# Romakase game specification

Romakase games are small, original retro titles written in Lua for TIC-80. Every game runs inside RetroArch through `tic80_libretro.so`, so it gets Romakase shaders, hotkeys, gamepad mapping, and save states automatically.

## Directory layout

Create one folder per game under `games/<slug>/`:

```text
games/<slug>/
  game.lua        # TIC-80 Lua source, up to 65535 bytes
  meta.yml        # Gamelist metadata and optional 16-color palette
  screenshot.png  # crisp gameplay image for the gamelist card
```

Copy `games/TEMPLATE/` to start a new game.

## Metadata schema

Every game requires a `meta.yml` file with four mandatory keys:

```yaml
name: Neon Drift
desc: Dodge asteroid waves and chain combos in a fast retro space shooter.
genre: Shooter
players: "1"
developer: Romakase
publisher: Romakase
releasedate: "20261221T000000"
```

You can also add a `palette:` key with 16 hex color strings to replace the default Sweetie-16 palette.

## Hardware limits

- **Screen**: 240x136 pixels, 16 colors, 60 frames per second.
- **Code**: One `game.lua` file under 65535 bytes with a `function TIC()` loop.
- **Audio**: 4 channels with triangle, square, saw, and noise waveforms. Write SFX slots to RAM at `0x100E4` during startup and trigger them with `sfx()`.
- **Saves**: Store high scores or unlocks in `pmem(0)` through `pmem(255)`. RetroArch persists them under `/userdata/saves/romakase/`.

## Controls

Support gamepad input only. Never require a mouse or text typing.

| Button | Player 1 ID | Player 2 ID | Keyboard mirror |
|---|---|---|---|
| Up | `0` | `8` | Up arrow |
| Down | `1` | `9` | Down arrow |
| Left | `2` | `10` | Left arrow |
| Right | `3` | `11` | Right arrow |
| A | `4` | `12` | Z |
| B | `5` | `13` | X |
| X | `6` | `14` | A |
| Y | `7` | `15` | S |

Do not bind `SELECT` or `START` for critical gameplay actions. RetroArch reserves `SELECT + START` to quit back to `romakase-ui`.

## Design rules for TV play

- Keep text large and high contrast so it stays legible at 3 meters on a 1080p TV.
- Open on a clear title screen where pressing A starts play in one tap.
- Show the score, lives, and current state without clutter.
- Include instant restart on the game-over screen.
- Add short sound effects for movement, actions, scoring, and hits.

## Validate and test

Validate all games in `games/`:

```sh
./scripts/play-game.sh --validate
```

Run a single game locally on your host:

```sh
./scripts/play-game.sh games/<slug>
```

Build the local package for the OS image:

```sh
./scripts/build-repo.sh romakase-games
```
