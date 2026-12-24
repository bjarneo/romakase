# Community

This folder has the LÖVE games, the colour schemes and the shaders that players
share for RomakaseOS. They show on
[the website](https://bjarneo.github.io/romakase/games/) and in the launcher,
under `Community` in the settings.

- [Share a game](#share-a-game)
- [Share a colour scheme](#share-a-colour-scheme)
- [Share a shader](#share-a-shader)

A game is a link to a GitHub repository. The game, its code and its releases
stay in that repository. The files of a colour scheme or a shader are here.

> **Install these games at your own risk.** RomakaseOS does not check them. A
> game is a program, so it can read, change and delete the files on the device.

## Share a game

You need a public GitHub repository and a game for LÖVE 11.5. To make one, see
[Create a game](../docs/game-spec.md#create-a-game).

1. Tag a release in your repository, and attach exactly one `.love` file to it:

   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   gh release create v1.0.0 my-game.love
   ```

2. Fork this repository and add the folder `community/my-game/`. The game gets
   the name of the folder on the device: `/userdata/roms/romakase/my-game.love`.
3. Add `community/my-game/meta.yml`:

   ```yaml
   name: My Game
   desc: One or two sentences about the game.
   genre: Puzzle
   players: "1"
   repo: https://github.com/you/my-game
   ```

4. Add `community/my-game/cover.png`, a picture of the game.
5. Open a pull request.

To see your entry before the pull request, run the same check as the workflow.
It needs Node 22 or newer, `unzip` and a network:

```bash
cd site
npm ci
CHECK_GAMES=my-game npm run build
npm run preview
```

### Fields

| Item | Rule |
| --- | --- |
| Folder | Small letters, digits and single hyphens, 40 characters at most. A built-in game cannot have the same name. The names `schemes` and `shaders` are not for games. |
| `name` | 30 characters at most |
| `desc` | 180 characters at most |
| `genre` | 20 characters at most |
| `players` | One number or a range, for example `"1"` or `"1-4"` |
| `repo` | `https://github.com/<owner>/<repository>` |
| `developer` | Optional, 30 characters at most. Without it, the list shows the owner of the repository. |
| `cover.png` | PNG, 960 by 544 pixels, from the game |
| Release | The latest release, with exactly one `.love` file and with `main.lua` at the top of the archive. A draft or a pre-release does not count. |

The list ignores other fields, so you can copy the `meta.yml` of a game that
uses the template. Kids mode shows a shared game only after a parent selects it.

### Rules

- Share your own game, or a game with a licence that permits it.
- Do not add ROMs, BIOS files or other material that you cannot share.
- Make the game playable with a D-pad and buttons, and readable at 640 by 480.
- Describe each network connection of the game in the README of your repository.

## Publish a new version

Tag a new release in your repository and attach the new `.love` file. The
website looks for new releases one time each day. After that, the launcher
offers the update. You do not need another pull request.

To change the text or the cover, open a pull request with the change.

## Remove a game

Open a pull request that deletes the folder, or open an issue. A game also
leaves the list when its repository or its release is gone. It stays on the
devices that have it.

## Share a colour scheme

1. Fork this repository and add the file `community/schemes/my-colours/meta.yml`:

   ```yaml
   name: My Colours
   desc: One sentence about the colours.
   author: you
   colours:
     bg: "#1a1b26"
     fg: "#a9b1d6"
     bright_fg: "#c0caf5"
     dark_fg: "#565f89"
     muted: "#414868"
     accent: "#7aa2f7"
     selection: "#292e42"
   ```

2. Open a pull request.

| Colour | Use |
| --- | --- |
| `bg` | The background |
| `fg` | Text |
| `bright_fg` | The selected text and the titles |
| `dark_fg` | Text of less importance |
| `muted` | Lines and items that are off |
| `accent` | The arrow, the marks and the main button |
| `selection` | The background of boxes |

`name` has 20 characters at most, `desc` has 80, and `author` has 30. Write the
colours in quotation marks, with small letters.

A person must be able to read the text from the couch. The check measures the
contrast: `fg` and `bright_fg` on `bg`, and `bright_fg` on `selection`, need 4.5
or more. `accent` on `bg`, and `fg` on `selection`, need 3 or more.

To see the colours before the pull request, write them to a file on your device
and select them in the settings. In this file, a colour has no quotation marks:

```ini
# /userdata/system/schemes/my-colours.conf
label=My Colours
bg=#1a1b26
fg=#a9b1d6
bright_fg=#c0caf5
dark_fg=#565f89
muted=#414868
accent=#7aa2f7
selection=#292e42
```

## Share a shader

A shader is one fragment shader in GLSL. It draws the picture of a game on the
screen. The same file must compile for OpenGL 3.3 and for OpenGL ES 3.0.

1. Fork this repository and add the folder `community/shaders/my-shader/`.
2. Add `shader.glsl`. This one shows the picture without a change:

   ```glsl
   in vec2 vUv;
   out vec4 fragColor;

   uniform sampler2D uTex;

   void main() {
       fragColor = vec4(texture(uTex, vUv).rgb, 1.0);
   }
   ```

3. Add `meta.yml` with `name`, `desc` and `author`. The limits are the same as
   for a colour scheme.
4. Compile the shader for the two systems. The script needs `glslangValidator`:

   ```bash
   ./scripts/test-shaders.sh community/shaders/my-shader/shader.glsl
   ```

5. Make `preview.png` from a picture of a game in its original size:

   ```bash
   ./scripts/preview-shader.sh community/shaders/my-shader/shader.glsl \
     picture.png community/shaders/my-shader/preview.png
   ```

6. Open a pull request.

To try the shader in a game, copy the file to
`/userdata/system/shaders/my-shader.glsl` and select `my-shader` in the Game Menu.

### Values for a shader

| Name | Type | Value |
| --- | --- | --- |
| `vUv` | `vec2` | The place in the texture |
| `uTex` | `sampler2D` | The texture with the picture. It mixes the colours between two pixels. |
| `uTexSize` | `vec2` | The size of the texture |
| `uInvTexSize` | `vec2` | `1.0 / uTexSize` |
| `uInputSize` | `vec2` | The size of the picture |
| `uOutputSize` | `vec2` | The size of the picture on the screen |
| `uFrameCount` | `float` | The number of the frame, from 0 to 65535 |
| `uSmooth` | `float` | 1.0 when `smooth` is on |

The texture can be larger than the picture. `vUv * uTexSize` is the place in
pixels of the game, and it goes from 0 to `uInputSize`.

### Rules for a shader

- Do not write `#version`. The player adds the correct line.
- Keep the file below 16384 characters.
- Keep it fast. The handheld must draw it 60 times each second, so use 10 or
  fewer reads of the texture.
- Look at the result at 640 by 480 too, where a pixel of a game can be only 2
  pixels wide.
- Share your own shader, or a shader with a licence that permits it. Name the
  source in a comment.

## The list for programs

[`games/index.json`](https://bjarneo.github.io/romakase/games/index.json) has
the same list. The build of the website writes it, see
[`site/src/data/community.ts`](../site/src/data/community.ts).

```json
{
  "format": 1,
  "games": [
    {
      "id": "my-game",
      "name": "My Game",
      "desc": "One or two sentences about the game.",
      "genre": "Puzzle",
      "players": "1",
      "author": "you",
      "repo": "https://github.com/you/my-game",
      "cover": "https://bjarneo.github.io/romakase/_astro/cover.hash.webp",
      "version": "v1.0.0",
      "date": "2026-12-24",
      "file": "https://github.com/you/my-game/releases/download/v1.0.0/my-game.love",
      "size": 1048576,
      "sha256": "64 hexadecimal digits"
    }
  ],
  "schemes": [
    {
      "id": "my-colours",
      "name": "My Colours",
      "desc": "One sentence about the colours.",
      "author": "you",
      "bg": "#1a1b26",
      "fg": "#a9b1d6",
      "bright_fg": "#c0caf5",
      "dark_fg": "#565f89",
      "muted": "#414868",
      "accent": "#7aa2f7",
      "selection": "#292e42"
    }
  ],
  "shaders": [
    {
      "id": "my-shader",
      "name": "My Shader",
      "desc": "One sentence about the shader.",
      "author": "you",
      "cover": "https://bjarneo.github.io/romakase/_astro/preview.hash.webp",
      "code": "the text of shader.glsl"
    }
  ]
}
```

The newest release comes first. `size` is in bytes. The launcher compares the
size and the SHA-256 of a download with this list before it installs the game.
