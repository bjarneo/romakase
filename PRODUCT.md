# Product

<!-- impeccable:product-schema 1 -->

## Platform

native Linux appliance: an ES-DE (EmulationStation Desktop Edition) theme rendered full screen under gamescope/cage, plus brand assets (logo, app icon, boot splash). Not web, iOS or Android.

## Users

One person on a couch with a gamepad, looking at a TV across the room, choosing a retro game to play. Often an Omarchy user who wants the same opinionated, cohesive feel on a living-room box. No keyboard or mouse in the normal path.

## Product Purpose

RomakaseOS is an immutable, console-style retro gaming OS built from Arch Linux: read-only SquashFS root, RAM overlay, persistent `/userdata` share, emulator configs generated at launch. It boots straight into the game browser. Success is: power on, pick a system, pick a game, play, with no desktop. The first start shows an introduction of 4 screens, and one button skips it.

## Positioning

"Omakase" for retro gaming: an appliance architecture with Omarchy's opinionated defaults (shaders, hotkeys, scaling, unified theming) and Omarchy's visual language, on generic x86_64 UEFI hardware.

## Operating Context

- 10-foot viewing distance, 1080p or 4K TV, dim living room.
- Input is a gamepad (D-pad, A/B, shoulders, Select hotkey). Hotkeys in game are Select + button (keyboard mirrors them with Right Shift).
- ES-DE views in use: system view (pick a console) and gamelist view (pick a game), plus ES-DE's own menus.
- In QEMU and on GPUs without gamescope support the session falls back to cage; the theme must render the same under both.

## Capabilities and Constraints

- Theme is ES-DE theme XML (`packages/romakase-theme/es-de/romakase-es-de/`), with variants, color schemes and aspect ratios as ES-DE supports them; no HTML/CSS/JS.
- 57 color schemes, ported from the Omarchy themes of Pristine and the themes that Omarchy ships. The default is Romakase.
- Third-party ROMs, BIOS and scraped media live only in `/userdata`; RomakaseOS ships its own original MIT-licensed LÖVE and b2d games in the `romakase` section so first boot is immediately playable. The theme must still look complete for user games with no box art, screenshots or descriptions.
- Fonts must ship in the image (OFL/free licences only).
- Systems present by default: `romakase` (built-in original games), plus whatever the user drops into `/userdata/roms/<system>`; `romakase-ui` hides empty systems.

## Brand Commitments

- Name: RomakaseOS (rom + omakase).
- Visual world pinned by the user: look and feel like Omarchy 4.6, adapted for a console/TV context.
- Logo: ROMAKASE on a pixel-art game cartridge, with grip lines above the letters and gold pins below. The app icon is the same cartridge with the R alone. The launcher prints the logo in the inks of the active scheme. Replaces the earlier banded title font.

## Evidence on Hand

- Free homebrew test library (in `~/romakase-roms`, not shipped): Nova the Squirrel, 240p Test Suite (NES); Super Boss Gaiden, N-Warp Daisakusen (SNES); uCity (GBC); Anguna (GBA); Old Towers, Miniplanets (Mega Drive).
- No scraped artwork ships; do not fabricate box art, ratings or descriptions for real games.
- Omarchy 4.6 reference: `/usr/share/omarchy` (shell QML tokens, themes, logo).

## Product Principles

1. Boot to play: every screen is one decision away from a running game.
2. Opinionated defaults over settings; settings stay possible but out of the way.
3. Immutable and honest: nothing on screen implies data the box does not have.
4. Legible from the couch before anything else.

## Accessibility & Inclusion

Text legible at 3 m on a 1080p TV; focus must never depend on color alone (a 1080p TV may be viewed by players with low vision or color blindness).
