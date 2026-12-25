---
name: RomakaseOS
description: Retro gaming OS for PCs and handhelds. The landing page is a sushi counter in daylight with a conveyor belt of consoles. The community page is the same bar at night, in the scheme of the launcher.
colors:
  scheme-bg: "#05182e"
  scheme-fg: "#f6dcac"
  scheme-bright-fg: "#f6dcac"
  scheme-dark-fg: "#3f8f8a"
  scheme-muted: "#2a6b78"
  scheme-accent: "#faa968"
  scheme-selection: "#134e5a"
  night: "#05182e"
  cream: "#f6dcac"
  lamp: "#faa968"
  sky-top: "#04133a"
  sky: "#07275f"
  dark-room: "#050f22"
  wet-street: "#04142b"
  nori: "#0e1f1b"
  rice: "#f3f5f1"
  salmon: "#ff6b4a"
  wasabi: "#b9da4c"
  soy: "#3d6fe0"
  egg: "#f2b632"
typography:
  landing-display:
    fontFamily: "Dela Gothic One, Arial Black, sans-serif"
    fontSize: "clamp(54px, 11.4vw, 166px)"
    fontWeight: 400
    lineHeight: 0.98
  landing-headline:
    fontFamily: "Dela Gothic One, Arial Black, sans-serif"
    fontSize: "clamp(36px, 5.1vw, 74px)"
    fontWeight: 400
    lineHeight: 1.02
  landing-body:
    fontFamily: "Zen Kaku Gothic New, Hiragino Sans, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 500
    lineHeight: 1.55
  landing-mono:
    fontFamily: "M PLUS 1 Code, ui-monospace, monospace"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.75
  display:
    fontFamily: "Jersey 15, Archivo Variable, sans-serif"
    fontSize: "clamp(92px, 13.9vw, 202px)"
    fontWeight: 400
    lineHeight: 0.8
  headline:
    fontFamily: "Jersey 15, Archivo Variable, sans-serif"
    fontSize: "clamp(56px, 7.4vw, 112px)"
    fontWeight: 400
    lineHeight: 0.86
  title:
    fontFamily: "Jersey 15, Archivo Variable, sans-serif"
    fontSize: "46px"
    fontWeight: 400
    lineHeight: 1
  button:
    fontFamily: "Jersey 15, Archivo Variable, sans-serif"
    fontSize: "30px"
    fontWeight: 400
    lineHeight: 1
  body:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 400
    lineHeight: 1.55
  mono:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.75
rounded:
  none: "0px"
spacing:
  gutter: "clamp(20px, 2.8vw, 40px)"
  container: "1440px"
  section: "clamp(64px, 5.8vw, 84px)"
components:
  cta-solid:
    backgroundColor: "{colors.lamp}"
    textColor: "{colors.night}"
    typography: "{typography.button}"
    rounded: "{rounded.none}"
    padding: "0 28px"
    height: "60px"
  cta-line:
    backgroundColor: "{colors.night}"
    textColor: "{colors.cream}"
    typography: "{typography.button}"
    rounded: "{rounded.none}"
    padding: "0 28px"
    height: "60px"
  act:
    textColor: "{colors.scheme-fg}"
    rounded: "{rounded.none}"
    padding: "0 20px"
    height: "52px"
  dish-selected:
    backgroundColor: "{colors.scheme-bg}"
    textColor: "{colors.scheme-fg}"
    rounded: "{rounded.none}"
    padding: "6px 16px"
  keycap:
    backgroundColor: "{colors.scheme-selection}"
    textColor: "{colors.scheme-fg}"
    rounded: "{rounded.none}"
    height: "52px"
---

# Design System: RomakaseOS

## Overview

The website has two looks. The landing page is **The Counter by Day**. The community page at `/games/` is **The Sushi Bar at Night**. The handheld guide and `/try/` use the logo, the fonts and the scheme of the night look.

The section "Landing page" describes the day look. The sections from "Colors" to "Do's and Don'ts" describe the night look.

## Landing page

**Creative North Star: "The Counter by Day"**

The visitor sits at a bright counter, and the consoles go past on a conveyor belt. The styles are in `site/src/styles/landing.css`, and the script is `site/src/scripts/landing.ts`. The user supplied the design on 2026-12-25 as the canvas "RomakaseOS landing page".

### Colours
- **Nori** `nori`, **Rice** `rice`, **Salmon** `salmon` and **Wasabi** `wasabi`: The grounds of the sections. Text is nori on the three light grounds and rice on nori.
- **Plates**: The colour of a plate names the shader. Salmon is CRT, wasabi is LCD, `soy` is sharp and `egg` is native.
- **Hardware section**: The only section with the scheme tokens. It starts with Tokyo Night, as the launcher does. The 12 swatches re-ink it and save the scheme for the other pages.

### Type and shape
- Dela Gothic One sets the headings, Zen Kaku Gothic New the text and M PLUS 1 Code the code. Jersey 15 appears only on the screens of the TV and the handheld.
- Buttons are pills. Pictures have a radius of 20px, and code blocks have a radius of 16px.
- Lists have a rule of 3px at the top and rules of 1px between the rows.

### Parts
- **Belt**: 15 plates that move by 4500px in 110 seconds. The track holds the plates twice, so the loop has no seam. The belt stops on hover, on keyboard focus and with the button "Stop the belt".
- **Plates**: `site/public/plates/<id>.webp` has the console without its background. `site/src/data/systems.ts` has its size.
- **One selection**: The plates, the two arrows and the TV select the same system. The scene, the facts, the TV and the handheld follow it.
- **TV and handheld**: Both draw the launcher itself, at 1920 by 1080 and 640 by 480 units. The visitor selects a system and a game with the pointer or with the arrow keys. `site/src/data/launcher.ts` has the geometry and the names of the games. Change it together with the launcher.
- **Nigiri**: The salmon is memory, the seaweed is the system and the rice is the partition of the player. Roe shows a change, and a blue grain shows a saved item. A power cut lifts the salmon and removes the roe.
- **Gamepad**: SELECT is always lit. The chosen shortcut lights the second button.
- **Social image**: `site/public/og.png` is the hero at 1200 by 630 pixels.

### Rules
- **Do** use a nori focus ring on salmon and wasabi, because the blue ring has too little contrast there.
- **Do** keep the belt still under `prefers-reduced-motion`. The visitor then scrolls it.
- **Don't** use the scheme tokens outside the hardware section.

## Colors

These are the colours of the night look.

### Scheme roles
- **`--bg`**, **`--fg`**, **`--accent`**, **`--muted`**, **`--selection`**, **`--bright-fg`** and **`--dark-fg`**: The seven roles of the launcher. The frontmatter lists Retro 82, the default of the website. The values come from `site/src/data/schemes.ts`.
- **`--soft`**: Ink 82% into the ground. Use it for support text. On paper it is ground 86% into ink.
- **`--line`**: Ink 26% into the ground. Use it for 3px rules.
- **`--deep`**: The ground 72% into black. Use it for code blocks and for the base of a keycap.

### Night colours
- **Night** `night`, **Cream** `cream` and **Lamp** `lamp`: The ground, the ink and the accent on night surfaces.
- **Sky** `sky-top`: The ground of the hero.
- **Wet Street** `wet-street`: The ground of the footer.

### Named Rules
**The Two Surfaces Rule.** A scheme surface uses scheme tokens only. A night surface uses night colours only. Do not mix them in one section.

**The Paper Rule.** A paper section swaps `--bg` and `--fg`. It adds no new colour.

**The One Accent Rule.** `--accent` marks the selected item, the primary action and links. Do not use it as a section fill.

## Typography

**Display Font:** Jersey 15, the pixel font of the launcher
**Body Font:** Archivo Variable
**Mono Font:** JetBrains Mono, without ligatures

### Hierarchy
- **Display** `display`: The hero h1. The community page uses 172px at most, on two lines.
- **Headline** `headline`: Section headings.
- **Title** `title`: Subheadings, from 40px to 64px. Slab titles are 32px.
- **Button** `button`: Main buttons at 30px. Smaller controls use 24px to 28px.
- **Body** `body`: Running text at 18px. Genres, chips and footer text use 16px.
- **Mono** `mono`: Commands. Inline code is 0.9em.

### Named Rules
**The Pixel Font Rule.** Jersey 15 has one weight. Set it at `font-weight: 400`, because a browser smears a false bold. Do not set it below 23px.

## Layout

- **Container:** 1440px wide, with side padding from 20px to 40px.
- **Section heads:** The heading is on the left. A lede of 480px at most is on the right and aligns with the bottom of the heading.
- **Full-width art:** The hero art and the footer art ignore the container.
- **Wrapping:** Splits use flex-wrap with a flex-basis, so they need no breakpoint.
- **Breakpoint:** At 760px the navigation keeps 2 links, and one pixel of the belt is 4 CSS pixels.

## Motion

- **Belt:** The belt moves 1 pixel in each step.
- **Buttons:** Hover moves a button up 4px in 2 steps. A press moves it down 2px.

**The Sprite Rule.** Small movements use `steps()`.

**The Still Rule.** Under `prefers-reduced-motion`, no animation or transition runs.

## Shapes

Every surface is square. Borders and rules are 3px. A dashed border marks an empty seat.

## Components

### Logo
`Logo.astro` draws the ROMAKASE cartridge. It prints with the scheme roles by default. On night surfaces it uses fixed Retro 82 inks. The hero logo is 146px wide, and the footer logo is up to 728px wide. The landing page sets its own inks and sizes.

### Belt
The hero of `/games/` shows the counter inside the bar, and a conveyor belt runs along its lower edge. The belt uses the sushi of the installer from `site/src/assets/belt.png`, at 6 CSS pixels for each pixel. It moves 1 pixel in each step. One plate is empty, because it waits for a new game. The heading stays on the dark side of the art, on two lines.

### Shared games
Full-width rows with 3px rules between them. The cover is on the left with a 3px border. The name, the facts, the text, the release and two links are on the right. The risk text stands beside the heading of the list. An empty list shows the dashed seat with a link to the steps.

### Focus
A 3px solid outline at 4px offset. It uses `--accent` on scheme surfaces, `--bg` on paper and `lamp` on night surfaces.

## Do's and Don'ts

### Do:
- **Do** use the scenes from `packages/romakase-theme/art/scenes` and real captures from the games.
- **Do** keep game captures at `image-rendering: pixelated`.
- **Do** mark a selection with size, a border or swapped ink, and with `aria-pressed`.
- **Do** check a new section in 3 schemes: Retro 82, Tokyo Night and Kanagawa.
- **Do** compare facts on the page with `README.md`.

### Don't:
- **Don't** use a fixed hex value on a scheme surface.
- **Don't** set body text or code in Jersey 15.
- **Don't** round corners, or add soft shadows or card grids.
- **Don't** add labels above headings.
- **Don't** show ROMs, BIOS files or invented game data.

## Launcher

`romakase-ui` is a separate surface. It draws on a virtual canvas that is 1080 units high, and it uses only the seven scheme roles.

- **Logo:** The cartridge prints with `bright-fg` for the shell and the letters, `dark-fg` for the grip, `selection` for the label, `muted` for the neck and `accent` for the pins. Each cell covers whole display pixels. Only the start screen shows it.
- **Type:** Jersey 15 sets the home screen, the menu, the Game Menu and the hints. Its em is a 27-pixel grid, so `FontManager` snaps a size to a multiple of 27 when it is within 12%. The smallest size is 27 display pixels. JetBrains Mono sets the search, the notes in the menu and the arrows.
- **Line:** One slanted accent line with a slope of 0.22 divides each screen. The art is on one side and the text is on the other. The rows of a list follow the slope, and the selected row is a solid accent slab with an arrow, so the selection does not depend on color.
- **Home screen:** The art of the system or the capture of the selected game sits on the left, with its name in large type below. The list sits on the right with 6 rows. On wide screens, slices of the previous and next systems stand at the edges, and a row of ticks shows the position. The name of the system, the battery and the clock stand above the list.
- **Menu:** The groups sit on the left of the line and the rows of the group sit on the right. The slab turns to `selection` when the cursor is in the rows. Compact screens move the line to the left for the rows. The group Colours shows each scheme as a slice with its own colours.
- **Game Menu:** The commands sit on the left, and the stopped picture of the game sits on the right. Save state and Load state show the slots as slanted cards with their pictures. A dashed card is an empty slot.
- **Loading screen:** The art fills the upper part. A row of slanted tiles divides it from the title and the buttons.
- **Community:** The page has three lists: games, colours and shaders. Left and right change the list, and a hint names the next one. The page takes the colours of the selected colour scheme, so the launcher is its own preview. The page uses the layout of the home screen. A check mark shows an installed game, and a down arrow shows a new version. A bar on the edge of the capture shows a download. The question before an installation has the risk text and a QR code of the repository. Without a cover or a list, the page shows `sushi-bar.webp`.
- **Introduction:** Four screens at the first start. The art `sushi-bar.webp` fills the upper part, and the slanted tiles of the boot picture fill up with each step. The hints name the keys of the keyboard when no gamepad is connected.
- **Kids mode:** The pages are in the menu. A picked game has a filled box, so the pick does not depend on color. The PIN keypad shows a new PIN and hides an old one. The countdown of the play time uses only numbers, so a child who does not read can follow it. It has the place and the shape of the FPS box.
- **Layouts:** Screens of 1660 units or more use the wide layout. 4:3, 3:2 and 1:1 handhelds use the compact layout, without the slices of the other systems.
- **Console scenes:** Each console fills the lower half of its 1536 by 1024 scene and has a light rim, so it reads against the background.

## Installer

`installer/` is the third surface. It is a night surface, so it uses the night colours and the art `sushi-bar.webp`.

- **Bar:** The bar is dark when the installer starts. The lights come on from left to right as the installation progresses, and all lights are on at the end. A lamp flashes twice before it stays on.
- **Belt:** The spinner is a conveyor belt with 4 kinds of sushi on coloured plates. It moves only while the player waits.
- **Tiles:** The progress bar is the row of 15 slanted tiles from the boot picture.
- **Panel:** The text sits on the left 42% of the screen. An ordered-dither edge joins the panel and the art.
- **Type:** Jersey 15 at whole multiples of its 27-pixel em, from `installer/font.hpp`.
- **Selection:** The selected drive swaps the ground and the ink and has an arrow.
- **Danger:** The player holds the button for 1.2 seconds to erase a drive. The key fills with the accent during that time.
