# Community games

This folder is the list of the LÖVE games that players share for RomakaseOS.
The list shows on [the website](https://bjarneo.github.io/romakase/games/) and
in the launcher, under `Community games` in the settings.

An entry is a link to a GitHub repository. The game, its code and its releases
stay in that repository.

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
| Folder | Small letters, digits and single hyphens, 40 characters at most. A built-in game cannot have the same name. |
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
  ]
}
```

The newest release comes first. `size` is in bytes. The launcher compares the
size and the SHA-256 of a download with this list before it installs the game.
