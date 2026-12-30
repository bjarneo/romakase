# Games made with b2d

These games are for RomakaseOS. They use [b2d](https://github.com/bjarneo/b2d), and the language is [Blood](https://blood-lang.org). They are not in the package `romakase-games` yet.

| Folder | Game | Players |
|---|---|---|
| `clouds` | Cloud Shepherd: push sleepy clouds over a dry land until rain wakes it, eight lands with 64 animals | 1-2 |
| `curling` | Curling Night: slide, sweep and win the cup of a village at night | 1-2 |
| `dragon` | Dragon Kitchen: a baby dragon cooks with its breath for hungry monsters | 1-2 |
| `ducks` | Duck Armada: rubber ducks are pirates in bathtubs, 16 fights with four bosses, and duels | 1-2 |
| `farhaul` | Far Haul, a horror game for adults (18+): fly between 30 planets, dig, fight, trade, and build a ship larger and larger | 1 |
| `firefly` | Firefly Jar: light up ten dark forests, for small children | 1-2 |
| `fishing` | Ice Fishing: drop a hook into five depths of a living lake | 1-2 |
| `goats` | Goat Football: two goats against two goats, and one huge ball | 1-2 |
| `golf` | Nine Holes: mini golf on four courses with 36 holes | 1-4 |
| `graveyard` | Graveyard Shift: hold the zombies back, wave after wave | 1-2 |
| `grudge` | Grudge Monsters: two teams, silly weapons, and ground that breaks, on 20 maps | 1-2 |
| `moofo` | Moo-FO: fly a small ship over farms at night, and lift cows with a beam | 1-2 |
| `picnic` | Picnic Heist: lead up to 1,000 ants to a picnic, and carry all of it home | 1-2 |
| `pinball` | Midnight Pinball: three haunted tables with missions | 1-4 |
| `powder` | Powder Panic: ski down for ever, before the snow monster eats you | 1-2 |
| `shadows` | A paper hero walks on the shadows of toys, and you move the lamp. Puzzle and platform game with 20 scenes. | 1-2 |
| `snails` | Paint Snails: four snails race over a grey garden and leave thick bright paint | 1-2 |
| `spin` | A sock looks for its friends in a washing machine, and the whole drum turns by a quarter. Puzzle with 24 rooms. | 1 |
| `sumo` | Sumo Slimes: push the others off the ice | 1-2 |
| `underbed` | Under the Bed: toy cars race at night through a giant bedroom, in 3D | 1 |
| `yarn` | Yarn Cat: a kitten and its ball of yarn in a world where all is knitted, 16 levels | 1-2 |

## Folders

| Path | What it has |
|---|---|
| `SLUG/src/main.blood` | The game. The namespace is `game`. More files in `src/` are fine. |
| `SLUG/art/` | The drawings: SVG files, or `make.py`, which writes SVG files. A large game has one `sheet_NAME.py` for each sheet, and `tools/build.sh SLUG art NAME` makes only that one. |
| `SLUG/data/` | What goes in the program: `art.png`, `art.txt`, `font.ttf`, sounds and music. |
| `SLUG/art/engine` | The release of b2d for this game, such as `v0.10.0`. Without this file, the game uses v0.9.0. |
| `SLUG/sounds.txt` | Where each sound comes from. `tools/sound.sh` writes it. |
| `shared/src/rk.blood` | The kit for all games: screen size, picture parts, text, players, menus, pause. |
| `tools/` | `build.sh`, `atlas.py`, `sound.sh`, `pack.py` and `device.py`. Each one explains itself at its top. |

## Commands

```sh
tools/build.sh sumo art                    # drawings to data/art.png
tools/build.sh sumo run                    # build and play
SCENE=arena2 tools/build.sh sumo shot 300 /tmp/a.png
SIZE=640x480 tools/build.sh sumo shot 60 /tmp/b.png
SCENE=arena1 tools/build.sh sumo sheet 720 /tmp/c.jpg   # 12 pictures of 12 seconds
tools/sound.sh sumo hit1 sfx 37-hitspunches/... # from the library in ~/.cache/romakase-b2d/sounds
tools/build.sh sumo pack sumo.b2d
tools/build.sh sumo pack sumo-arm.b2d arm64            # for the handheld
tools/build.sh sumo apk sumo.apk                       # for Android, only for a game with b2d v0.10.0 or later in art/engine
tools/device.py install romakase@192.168.1.20 sumo      # on the handheld, with an entry in the launcher
tools/device.py measure romakase@192.168.1.20 sumo      # frame times on its screen
```

The compiler is in `~/.cache/romakase-b2d/blood`, and the Python tools are in `~/.cache/romakase-b2d/venv`.

## Rules for each game

### Picture

- No pixel art. Figures have thick dark outlines in the colour `0x1D1420`, two or three flat tones, and a white highlight. `sumo/art/make.py` is the example.
- Draw figures from parts: body, head, arms, eyes. Move the parts in code, with springs, so that a figure is never stiff.
- Draw at the size of the screen or larger: `atlas.py` makes 2 pixels for each unit. Each part needs a `data-pivot`.
- Each game has its own colours, its own background that moves, and its own idea of light. It must not look like the game beside it.
- Everything that happens has an answer: a jump of the size, particles, a shake, a sound, a short stop for hard hits.

### Screen

- `rk.View` has at least 960 by 720 units. A handheld has 640 by 480 pixels, a TV has 16:9, and one handheld is square. Test 1280x720, 640x480 and 720x720.
- Text has 22 units or more. All that a player must see is in the middle 960 by 720, or at the edges of `v.w` and `v.h`.

### Players and buttons

- Everything works with a D-pad and A, B, X, L and R. No game needs a stick or a mouse.
- A game for Android also needs `g.touch_pad` while it runs, `Menu.tap` for its menus, and `g.leaves` to pause.
- `rk.Hands` reads all keys and gamepads. Use `hands.all` for one player, for menus, and when players take turns.
- Use `hands.one` and `hands.two` when two play at the same time. Show `rk.Join` before such a game. Two players can share one handheld: one has the D-pad and L1, and the other has the round buttons and R1. So such a game needs only a direction and one main button for each player. L2 and R2 are a small extra.
- The title screen shows the game, which plays itself, with a menu over it. `rk.Pause` is in each game.
- The game saves records with `g.save`.

### Sound

- Use files with the CC0 licence only. `tools/sound.sh` makes them equally loud. One piece of music has 90 to 120 seconds at most, and a game has 6 MB at most. `farhaul` is much larger than the others and can have 16 MB.
- `tools/small.py SLUG` makes the picture sheets about 70 percent smaller. Run it as the last step before a commit, because `tools/build.sh SLUG art` writes the full pictures again. For `farhaul` use `--keep la_pat`, because the floors need all their colors.
- `tools/device-speed.sh SLUG user@host "SCENE"` measures a game on a device over SSH: frames, work, temperatures and clocks. With `local` in place of the device it runs on this PC. The game needs a scene for it that ends alone and saves `speed.txt`.
- A game with many large sheets can have the empty file `art/half_on_arm`. The pack for the handhelds then uses `tools/half.py`, which makes each sheet half as wide and half as high. This needs a quarter of the memory, and looks the same on 640x480. `farhaul` uses it.
- `music_volume` is 0.5 to 0.6. A sound that plays often gets a random pitch between 0.9 and 1.1.

### Speed

- The handheld has a Mali-G31 and four slow cores. Keep `g.stats().work` below 3 ms on a PC. Use `g.many` for crowds, `g.layer` or a canvas for backgrounds that do not change, and few large transparent images.
- Use at most one shader over the whole screen, without loops.
- A game with the empty file `art/engine_3d` uses the 3D part of `b2d`. No release has it yet, so `tools/build.sh` takes it from a local clone with the branch `3d`. The clone is in `~/.cache/romakase-b2d/b2d-3d`.

### Tests

- `RK_SCENE` starts a game at a place for a test. `rk.scene()` reads it. Give each level and each screen a name there.
- A scene `measure` plays many rounds without a picture and shows numbers: how long, who wins, and how hard it is.
- Let the game play itself for some minutes in different places. It must not stop.

## Facts about Blood and b2d that cost time

- `test`, `region`, `recur` and `move` are reserved words.
- Each function that draws or plays needs `needs { b2d.Host }` after its parameters.
- `if` with two bare numbers has no type: write `let k: f32 = if ... { 1.0 } else { 0.0 }`.
- The array of a struct is a copy. Take an element out, change it, and write it back: `let s = m.list[i]`, then `m.list[i] = s`.
- One statement stands on each line. `;` works only inside `{ }` on one line.
- `g.shader_value(s, 1, ...)` sets `value(1)`, which has four numbers. The index is not a count of single numbers.
- `rk.white` is a part of an image: in a shader, its `uv` goes from 0.25 to 0.75.
- `u32` and `u64` stop the program below 0. Compare before you subtract.
- Music needs a file. Other sounds can come from numbers with `g.make_sound`.
- b2d makes each letter again for each new pixel size. Text that grows must use steps of size, for example 8 sizes.
- `g.play_music_with` opens the file and decodes one second in the same frame. Start a song in a quiet moment.
- `B2D_SHOT` and `B2D_FILM` always use the same random numbers. Put a number in the scene name to get another run.
- `rk.Pause` holds the music, but not the sound loops. The game must hold its own loops.
- `B2D_PACK` stores `data/font.ttf`, but the games load `font.ttf`. Use `tools/build.sh SLUG pack OUT.b2d`, which stores the right names.
- A test must not save. When `rk.scene()` is not empty, do not call `g.save`.
- `g.make_sound` never frees its memory. Make each sound one time, and use it again.
- `g.stats().work` counts real time, so a fast film shows false peaks. Call `g.frame_rate(60.0)` when you measure.
