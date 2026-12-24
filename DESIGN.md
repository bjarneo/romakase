---
name: RomakaseOS
description: Retro gaming OS for PCs and handhelds. The landing page is a sushi bar on a rainy night, and the page prints in the scheme of the launcher.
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
typography:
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

**Creative North Star: "The Sushi Bar at Night"**

The landing page starts in front of a small sushi bar in the rain. The visitor sits down, picks a console, reads the menu and leaves along the wet street. The community page at `/games/` shows the counter inside the bar. The page uses the art, the font and the colour schemes of the launcher, so the website and the TV look like one product.

The page has two kinds of surface. Scheme surfaces print with the live scheme tokens, and the 12 swatches re-ink them. Night surfaces show art, so their colours stay the same. These are the hero, the hardware section and the footer.

Hierarchy comes from very large pixel type and from full-width art. The page has no cards, no rounded corners and no soft shadows.

**Key Characteristics:**
- Full-width pixel art in the hero, with rain, lantern light and a cat that reacts to a click.
- Jersey 15 at a very large size for headings. Archivo for text. JetBrains Mono for code.
- Retro 82 as the default scheme, and 12 schemes that re-ink the page.
- Dark sections and paper sections that alternate. Paper swaps the ground and the ink.
- 3px rules and 3px borders.
- Controls that behave like the launcher: a skewed system band with arrow keys.

## Colors

### Scheme roles
- **`--bg`**, **`--fg`**, **`--accent`**, **`--muted`**, **`--selection`**, **`--bright-fg`** and **`--dark-fg`**: The seven roles of the launcher. The frontmatter lists Retro 82, the default of the website. The values come from `site/src/data/schemes.ts`.
- **`--soft`**: Ink 82% into the ground. Use it for support text. On paper it is ground 86% into ink.
- **`--line`**: Ink 26% into the ground. Use it for 3px rules.
- **`--deep`**: The ground 72% into black. Use it for code blocks and for the base of a keycap.

### Night colours
- **Night** `night`, **Cream** `cream` and **Lamp** `lamp`: The ground, the ink and the accent on night surfaces.
- **Sky** `sky-top` to `sky`: The gradient above the art in the hero.
- **Dark Room** `dark-room`: The ground of the hardware section.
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
- **Display** `display`: The hero h1. 202px is the largest size that stays on one line.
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
- **Full-width art:** The hero art, the system band and the footer art ignore the container.
- **System band:** 430px high. Slices have a skew of -10deg, and the scenes inside stay upright. The selected slice has a flex-grow of 10, and each other slice has 1.
- **Wrapping:** Splits use flex-wrap with a flex-basis, so they need no breakpoint.
- **Breakpoint:** At 760px the navigation keeps 2 links, the band is 300px high, and only the 2 nearest slices on each side stay.

## Motion

- **Rain:** `site/src/scripts/landing.ts` draws the rain on a canvas. One canvas pixel is 3 CSS pixels. The rain runs at 25 frames per second and stops off screen.
- **Lanterns:** Three light spots flicker in steps.
- **Buttons:** Hover moves a button up 4px in 2 steps. A press moves it down 2px.
- **Chips:** A new chip drops 14px in 4 steps.
- **Band:** The selected slice grows in 420ms with an ease-out.

**The Sprite Rule.** Small movements use `steps()`. Only the system band moves smoothly, because the launcher does the same.

**The Still Rule.** Under `prefers-reduced-motion`, the rain is a still picture, and no animation or transition runs.

## Shapes

Every surface is square. Borders and rules are 3px. The outline of the selected slice is 5px. A dashed border marks a thing that is not permanent, such as memory or the empty eighth seat.

## Components

### Logo
`Logo.astro` draws the ROMAKASE cartridge. It prints with the scheme roles by default. On night surfaces it uses fixed Retro 82 inks. The hero logo is 146px wide, and the footer logo is up to 728px wide.

### System band
Twelve buttons with the scenes of the launcher. A click, a tap, the arrow keys and the two named buttons below select a system. The selected slice shows its shader as an overlay. The facts below name the core, the shader, the scaling and the ROM folder.

### Swatches
Twelve buttons, each in its own scheme. A click re-inks the page, sets `aria-pressed` and saves the scheme in localStorage. The other pages of the site read the same value.

### Menu
A list of seven games on paper. The selected row swaps the ground and the ink. The capture, the description and the size of the game are beside the list.

### Belt
The hero of `/games/` shows the counter inside the bar, and a conveyor belt runs along its lower edge. The belt uses the sushi of the installer from `site/src/assets/belt.png`, at 6 CSS pixels for each pixel. It moves 1 pixel in each step. One plate is empty, because it waits for a new game. The heading stays on the dark side of the art, on two lines.

### Shared games
Full-width rows with 3px rules between them. The cover is on the left with a 3px border. The name, the facts, the text, the release and two links are on the right. The risk text stands beside the heading of the list. An empty list shows the dashed seat with a link to the steps.

### Slabs
Three stacked layers show the read-only system. Three buttons add a change, save an item and cut the power. A power cut empties the memory slab only.

### Keycaps
A square key in `--selection` with a 5px base in `--deep`. The first key uses `--accent`.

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

- **Logo:** The cartridge prints with `bright-fg` for the shell and the letters, `dark-fg` for the grip, `selection` for the label, `muted` for the neck and `accent` for the pins. Each cell covers whole display pixels. The game list has no logo.
- **Type:** Jersey 15 sets the picker, the game list and the hints. Its em is a 27-pixel grid, so `FontManager` snaps a size to a multiple of 27 when it is within 12%. The smallest size is 27 display pixels. JetBrains Mono sets the settings, the search and the Game Menu.
- **Picker:** A 1000 by 600 card stands on a full-width band of 250-unit slices with a slope of 0.22. The focused card has a doubled accent outline, so focus does not depend on color.
- **Game list:** The list sits on the left. A capture and a description box sit on the right. An ordered-dither edge joins them. The selected game has an arrow and brighter text. On wide screens its name is also larger. Only the name of the system stands above the list. The clock and the battery are on the picker.
- **Community:** The page has three lists: games, colours and shaders. L1 and R1 change the list, and a hint names the next one. The page takes the colours of the selected colour scheme, so the launcher is its own preview. The page uses the layout of the game list. A check mark shows an installed game, and a down arrow shows a new version. A bar on the edge of the capture shows a download. The question before an installation has the risk text and a QR code of the repository. Without a cover or a list, the page shows `sushi-bar.webp`.
- **Introduction:** Four screens at the first start. The art `sushi-bar.webp` fills the upper part, and the slanted tiles of the boot picture fill up with each step. The hints name the keys of the keyboard when no gamepad is connected.
- **Kids mode:** The pages use the settings panel. A picked game has a filled box, so the pick does not depend on color. The PIN keypad shows a new PIN and hides an old one. The countdown of the play time uses only numbers, so a child who does not read can follow it. It has the place and the shape of the FPS box.
- **Layouts:** Screens of 1660 units or more use the wide layout. 4:3, 3:2 and 1:1 handhelds use the compact layout, with the hints under both columns.
- **Console scenes:** Each console fills the lower half of its 1536 by 1024 scene and has a light rim, so it reads against the background.

## Installer

`installer/` is the third surface. It is a night surface, so it uses the night colours and the art `sushi-bar.webp`.

- **Bar:** The bar is dark when the installer starts. The lights come on from left to right as the installation progresses, and all lights are on at the end. A lamp flashes twice before it stays on.
- **Belt:** The spinner is a conveyor belt with 4 kinds of sushi on coloured plates. It moves only while the player waits.
- **Tiles:** The progress bar is the row of 15 slanted tiles from the boot picture.
- **Panel:** The text sits on the left 42% of the screen. An ordered-dither edge joins the panel and the art, as in the game list.
- **Type:** Jersey 15 at whole multiples of its 27-pixel em, from `installer/font.hpp`.
- **Selection:** The selected drive swaps the ground and the ink and has an arrow.
- **Danger:** The player holds the button for 1.2 seconds to erase a drive. The key fills with the accent during that time.
