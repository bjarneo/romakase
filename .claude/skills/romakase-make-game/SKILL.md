---
name: romakase-make-game
description: Create, edit or test a built-in Romakase game in Lua with LÖVE 11.5. Use this skill for games under games/<slug> and standalone .love packages.
---

# Make a Romakase game

Read `docs/game-spec.md` for the current game format, controls, package commands and save paths.
These steps are for a LÖVE game. For a game of b2d, read the part "Games of b2d" there: the code is in another repository, and `games/<slug>/` has only `meta.yml` and `screenshot.png`.

1. Define the goal, controls, loss condition, score and difficulty curve.
2. For a new game, copy `games/TEMPLATE` to a new directory under `games/`.
3. Give each game a unique LÖVE identity. Keep saves separate from the archive.
4. Use the controller and keyboard conventions in the specification.
5. Test gameplay, pause, retry, save and quit with LÖVE 11.5.
6. Add a gameplay screenshot for the launcher.
7. Validate all games with `./scripts/play-game.sh --validate`.
8. Package the game and run the resulting archive to check the assets.

When you change `games/studio.lua` or `games/arcade.lua`, test each game that links to that module.
