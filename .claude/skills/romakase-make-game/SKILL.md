---
name: romakase-make-game
description: >
  Create, edit, or test a retro game for the built-in Romakase section in ES-DE.
  Games are single-file Lua cartridges for TIC-80 stored under games/<slug>/,
  packed into .tic files by scripts/pack-tic.py, and played inside RetroArch
  through tic80_libretro.so. Covers scaffolding from games/TEMPLATE/, RetroPad
  button mapping, synthesized SFX in RAM, persistent high scores, pixel-art
  screenshots, validation, and testing in QEMU. Triggers: make a romakase game,
  new romakase game, add a game to romakase, TIC-80 game, retro game for romakase,
  games/<slug>.
---

# Making a Romakase Game

Every built-in Romakase game lives in `games/<slug>/` as three files:

```text
games/<slug>/
  game.lua        # TIC-80 Lua source, up to 65535 bytes
  meta.yml        # ES-DE metadata and optional 16-color palette
  screenshot.png  # 960x544 pixel-art gameplay image for the ES-DE card
```

`packages/romakase-games/PKGBUILD` runs `scripts/pack-tic.py` to pack each game into `/usr/share/romakase/games/<slug>.tic` and generate `gamelist.xml`. On boot, `romakase-userdata-init` symlinks built-in cartridges into `/userdata/roms/romakase/`.

Every game launches inside RetroArch with `tic80_libretro.so`, so it automatically gets Romakase shaders, SDL GameController mapping, save states, and `SELECT + START` quit to ES-DE.

## 1. Define the game

Before you write code, settle five facts in one sentence each:

- **Goal**: What the player tries to do.
- **Controls**: Which gamepad buttons perform each action.
- **Fail state**: What ends a run or costs a life.
- **Score or win**: What the game counts and whether a round can be won.
- **Escalation**: What gets harder or faster as play continues.

Pick a short lowercase slug with letters, digits, and dashes, such as `neon-drift` or `omarchy-dash`.

## 2. Scaffold from the template

Copy `games/TEMPLATE/` into `games/<slug>/`:

```sh
cp -r games/TEMPLATE games/<slug>
```

Update `games/<slug>/meta.yml` with the required keys:

```yaml
name: Game Title
desc: One-sentence description shown in ES-DE.
genre: Arcade
players: "1"
developer: Romakase
publisher: Romakase
releasedate: "20261221T000000"
```

To replace the default Sweetie-16 palette, add a `palette:` list of 16 hex color strings in `meta.yml`.

## 3. Follow the TIC-80 and Romakase contract

### Display and loop

- Screen size is `240` by `136` pixels at 60 frames per second.
- Define a global `function TIC()` as the main loop.
- Keep `game.lua` under 65535 bytes.
- Keep HUD text large, high contrast, and legible at 3 meters on a 1080p TV.

### Gamepad mapping rules

Use gamepad input only. Never require a mouse or keyboard text entry.

| Button | Player 1 ID | Player 2 ID | Keyboard mirror |
|---|---|---|---|
| Up | `0` | `8` | Up arrow |
| Down | `1` | `9` | Down arrow |
| Left | `2` | `10` | Left arrow |
| Right | `3` | `11` | Right arrow |
| A | `4` | `12` | `X` |
| B | `5` | `13` | `Z` |
| X | `6` | `14` | `S` |
| Y | `7` | `15` | `A` |

`tic80_libretro.so` maps RetroPad B (`Z` on keyboard and the South face button on Xbox pads) to TIC-80 button `5`, and RetroPad A (`X` on keyboard and East on Xbox pads) to button `4`.

- Always accept `btnp(4) or btnp(5)` on title screens and retry screens so both South and East start the game.
- Accept `btn(4) or btn(5)` for single-button actions such as jump or fire.
- Never bind `SELECT` or `START` to required gameplay actions. RetroArch reserves `SELECT + START` to exit to ES-DE.

### Synthesized sound effects

`scripts/pack-tic.py` writes `CHUNK_DEFAULT`, which loads TIC-80's default waveforms `0` through `3` for triangle, square, saw, and noise. SFX slots at `0x100E4` start empty, so initialize your sound slots in Lua at startup:

```lua
local function mk_sfx(id, wave_id, vols, pitches, speed, oct, note)
 local base = 0x100E4 + id * 66
 for i = 0, 65 do poke(base + i, 0) end
 for i = 1, math.min(#vols, 30) do
  local v = math.max(0, math.min(15, vols[i]))
  local p = pitches and pitches[i] or 0
  if p < 0 then p = p + 16 end
  poke(base + (i - 1) * 2, ((wave_id & 15) << 4) | (15 - v))
  poke(base + (i - 1) * 2 + 1, ((p & 15) << 4))
 end
 poke(base + 60, (oct & 7) | (((speed + 8) & 7) << 4))
 poke(base + 61, note & 15)
end
```

Trigger slots with `sfx(id, note, duration, channel, volume)`.

### Persistent scores and polish

- Save high scores or best progress with `pmem(0)` through `pmem(255)`. RetroArch persists them under `/userdata/saves/romakase/`.
- Use forgiving inner hitboxes on hazards so near misses feel fair.
- Use inverse-mapped coordinate rotation when spinning pixel bitmaps so rotation never leaves blank pixels.
- Open on a clean title screen where one button press starts play, and provide instant restart on game over.

## 4. Create the ES-DE screenshot

Add `games/<slug>/screenshot.png` as a 960x544 PNG, which is a 4x nearest-neighbor upscale of a 240x136 gameplay frame using your game's palette. ES-DE crops this image inside the skewed center card in the gamelist view.

## 5. Validate and test

1. Check Lua syntax:

```sh
luac -p games/<slug>/game.lua
```

2. Validate all cartridges and metadata:

```sh
./scripts/play-game.sh --validate
```

3. Run the game directly on your host if RetroArch with `tic80_libretro.so` or standalone `tic80` is installed:

```sh
./scripts/play-game.sh games/<slug>
```

4. Rebuild the OS image and test end-to-end in QEMU:

```sh
./scripts/build-in-container.sh
./scripts/run-qemu.sh --snapshot
```

## 6. Sideload onto a running Romakase box

To test a game on real hardware without rebuilding the full OS image, pack one `.tic` file and copy it into `/userdata/roms/romakase/`:

```sh
python3 scripts/pack-tic.py pack games/<slug> /tmp/opencode/<slug>.tic
scp /tmp/opencode/<slug>.tic romakase@romakase:/userdata/roms/romakase/
```

Quit ES-DE from its menu to reload the gamelist.
