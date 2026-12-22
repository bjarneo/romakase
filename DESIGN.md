---
name: RomakaseOS
description: Retro gaming OS for PCs and handhelds. The landing page is a lit shop shelf, and RomakaseOS stands on it as a boxed release.
colors:
  shelf: "#e7ebf1"
  shelf-deep: "#dbe1ea"
  board: "#c6cfdb"
  board-edge: "#8a96ab"
  paper: "#fbfcfe"
  ink: "#141a3a"
  ink-2: "#444d70"
  sticker: "#ffd23f"
  link: "#2448c4"
  scheme-bg: "#1a1b26"
  scheme-fg: "#a9b1d6"
  scheme-bright-fg: "#c0caf5"
  scheme-dark-fg: "#565f89"
  scheme-muted: "#414868"
  scheme-accent: "#7aa2f7"
  scheme-selection: "#292e42"
  spot-thornkeep: "#9cde66"
  spot-omarchy-dash: "#bb9af7"
  spot-lava-chicken: "#ffc93c"
  spot-neon-drift: "#65efed"
  spot-maki-stack: "#f44b68"
  spot-duel-tanks: "#ff925c"
typography:
  display:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "clamp(44px, 4.9vw, 78px)"
    fontWeight: 900
    lineHeight: 0.95
    letterSpacing: "-0.03em"
    fontVariation: "'wdth' 108"
  headline:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "clamp(36px, 4.2vw, 64px)"
    fontWeight: 900
    lineHeight: 0.98
    letterSpacing: "-0.025em"
    fontVariation: "'wdth' 116"
  title:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "24px"
    fontWeight: 900
    lineHeight: 1.1
    fontVariation: "'wdth' 112"
  body:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 400
    lineHeight: 1.55
    fontVariation: "'wdth' 100"
  label:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 800
    letterSpacing: "0.08em"
    fontVariation: "'wdth' 112"
  spine:
    fontFamily: "Archivo Variable, Archivo, system-ui, sans-serif"
    fontSize: "clamp(17px, 1.65vw, 23px)"
    fontWeight: 900
    lineHeight: 1
    letterSpacing: "0.02em"
    fontVariation: "'wdth' 70"
  mono:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "13px"
    fontWeight: 500
    lineHeight: 1.6
    fontFeature: "'calt' 0"
rounded:
  none: "0px"
  keycap: "3px"
  round: "50%"
spacing:
  gutter: "20px"
  container: "1320px"
  section: "clamp(72px, 9vw, 136px)"
  shelf-board: "42px"
  stub: "30px"
components:
  tag-btn-primary:
    backgroundColor: "{colors.sticker}"
    textColor: "{colors.ink}"
    rounded: "{rounded.none}"
    padding: "0 26px"
    height: "56px"
    typography: "{typography.title}"
  tag-btn-line:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.none}"
    padding: "0 26px"
    height: "56px"
  tag-btn-line-hover:
    backgroundColor: "{colors.ink}"
    textColor: "#ffffff"
  tag-btn-dark:
    backgroundColor: "{colors.ink}"
    textColor: "#ffffff"
    rounded: "{rounded.none}"
    padding: "0 26px"
    height: "56px"
  ink-link:
    textColor: "{colors.link}"
  ink-link-hover:
    textColor: "{colors.ink}"
  sticker:
    backgroundColor: "{colors.sticker}"
    textColor: "{colors.ink}"
    rounded: "{rounded.round}"
  insert-card:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.none}"
  box-back:
    backgroundColor: "{colors.ink}"
    textColor: "#d8ddf0"
    rounded: "{rounded.none}"
  romakase-box-back:
    backgroundColor: "{colors.scheme-bg}"
    textColor: "{colors.scheme-fg}"
    rounded: "{rounded.none}"
  keycap:
    textColor: "{colors.ink}"
    rounded: "{rounded.keycap}"
    height: "2em"
---

# Design System: RomakaseOS

## Overview

**Creative North Star: "The Boxed Release"**

The landing page is a lit shop shelf. RomakaseOS stands boxed at the front of the shelf, and its six original games stand spine-out beside it. The visitor pulls a box and reads its back. Every surface is a printed object: a box, a box back, an insert card, a price tag or a sticker.

The shop has two inks. The shelf, the paper and the type use a fixed navy process ink on a pale cool ground. The RomakaseOS box uses the seven live scheme roles, so the 12 Omarchy colour schemes re-ink the box front, the spine and the printed box back in `#inside`. Each game box prints in one spot colour from its own art.

Hierarchy comes from box size and position. The RomakaseOS box is the largest object on screen. The game boxes are smaller, and the blank seventh box is a dashed outline. The page rejects the dark product hero with a screenshot beside a headline, and it rejects the feature-card grid.

**Key Characteristics:**
- Pale cool shelf ground, navy ink, white paper.
- Real 3D boxes on steel shelf boards, with soft contact shadows.
- One spot colour per game box. Live scheme ink on the RomakaseOS box.
- Archivo with the width axis. Extended for bands and headings, condensed for spines.
- JetBrains Mono only for code, fine print and data.
- Selection by position plus a doubled outline.
- Ease-out for hover and turn. A damped spring only for the box pull.

## Colors

The palette is a printed shop: navy ink on cool laminate and white paper, with one yellow sticker and one spot colour per game.

### Primary
- **Navy Process Ink** `ink`: Headings, body text, borders of the tag buttons, the masthead strip, the box backs of the games, the command blocks and the closing band. The shop prints with this ink.
- **Sticker Yellow** `sticker`: The round Try in browser sticker, the primary tag button, the install step discs, the warning note tint, text selection and the copy confirmation. It marks the action that the shop wants the visitor to take.

### Secondary
- **Catalogue Blue** `link`: Inline links on the shelf, with a 45% underline that goes solid on hover. It is also the focus ring colour on the shelf.
- **Live Scheme Roles** `scheme-bg`, `scheme-fg`, `scheme-bright-fg`, `scheme-dark-fg`, `scheme-muted`, `scheme-accent`, `scheme-selection`: The RomakaseOS box only. The frontmatter lists Tokyo Night, the default. The swatches in `site/src/data/schemes.ts` replace the seven values on `:root` live. The box top, side and band are `color-mix()` steps of `--bg` into white or black.

### Tertiary
- **Game Spot Colours** `spot-thornkeep`, `spot-omarchy-dash`, `spot-lava-chicken`, `spot-neon-drift`, `spot-maki-stack`, `spot-duel-tanks`: One per game, sampled from the game art and set as `--spot` from `site/src/data/games.ts`. The spot fills the front band and the spine, tops the box back with an 8px rule and colours the act names and the source link on that back.

### Neutral
- **Shelf Laminate** `shelf`: The page ground.
- **Deep Shelf** `shelf-deep`: The ground of alternate sections, such as install and colour schemes.
- **Steel Board** `board` and **Board Lip** `board-edge`: The shelf boards and the scrollbar thumb.
- **Paper** `paper`: Insert cards, price rail, swatches, the line tag button and the blank box.
- **Second Ink** `ink-2`: Ledes, support copy, table headers and secondary text.
- `--rule-ink` is ink 22% into shelf. Use it for 1px rules and card borders.

### Named Rules
**The Two Inks Rule.** The shop prints with `ink` on `shelf` and `paper`. The RomakaseOS box prints only with scheme roles. Never ink the RomakaseOS box with a shop token or a fixed hex value, or a scheme swap stops at its edge.

**The One Spot Rule.** Each game box gets one spot colour and no second accent. The spot colours belong to the games. Do not use them on shop surfaces.

**The Sticker Rule.** Sticker Yellow marks the primary action. Do not use it as a section fill or as decoration.

## Typography

**Display Font:** Archivo Variable with the width axis, with Archivo and system-ui as fallback
**Body Font:** Archivo Variable at 100% width
**Label/Mono Font:** JetBrains Mono, with `calt` off

**Character:** Archivo reads like box copy. Its width axis gives one family the voice of a printed band, a running paragraph and a narrow spine.

### Hierarchy
- **Display** `display`: The hero h1 and the closing line. The closing line goes up to 104px at 118% width.
- **Headline** `headline`: Section headings. They balance across 2 lines and sit beside or above a lede of 58ch at most.
- **Title** `title`: Install steps, the handheld card and the box back titles. The box back titles go up to 44px at 118% width and are uppercase.
- **Body** `body`: Running copy at 18px. Ledes are 18px to 20px in `ink-2`. Cards and tables use 17px.
- **Label** `label`: Uppercase list labels, the table header and the footer headings. A label names the list or table under it.
- **Spine** `spine`: Uppercase game names, set vertically on the spines. The price and the sticker headline use the same condensed width, from 72% to 80%.
- **Mono** `mono`: Commands, inline code, keycaps, the barcode digits, the price tag spec line, the fine print and the act numbers.

### Named Rules
**The Width Axis Rule.** Width carries the role. Bands, headings, labels and buttons use 105% to 125%. Body copy uses 100%. Spines, the price and the sticker headline use 70% to 80%.

**The Fine Print Rule.** JetBrains Mono sets code, fine print and data only. It never sets a heading, a button or a paragraph of copy.

## Layout

The page is a sequence of shelves. Each section sits in a 1320px container with 20px gutters and uses the section padding. Alternate sections change the ground from `shelf` to `shelf-deep`.

- **Hero:** A 5fr and 7fr grid. The copy is on the left. The RomakaseOS box is on the right and stands on an 84px front shelf board that runs full width. A paper price rail runs under the board.
- **Splits:** Most sections use a 4fr and 7fr grid. The heading column is sticky at 32px from the top.
- **Box sizes:** Each box sets `--bw`, and all box dimensions are fractions of it. The hero box is `min(720px, 50vw, calc((100svh - 200px) / 0.88))`. The scheme box is up to 340px and the blank box is up to 420px.
- **Breakpoints:** 1100px, 900px and 640px on the page. 900px and 560px on the game shelf. At 900px the grids collapse to one column. At 640px the tag buttons fill the width and the controls table becomes stacked rows.
- Grid tracks use `minmax(0, 1fr)`, so long commands scroll inside their block.

## Elevation & Depth

Depth is physical. Boxes are real 3D objects with a front, a side and a top, turned toward the viewer. They stand on steel shelf boards that have a lit top face, a darker front lip and a soft contact shadow. Paper objects lift off the shelf with soft shadows tinted with ink.

### Shadow Vocabulary
- **Box contact** `box3d-shadow`: A blurred ink ellipse under each 3D box, offset away from the light.
- **Board contact** `0 14px 20px -12px` ink 50%: Under the front lip of each shelf board.
- **Paper lift** `0 22px 40px -26px` ink 55% to 60%: Insert cards, the controls card and the price tag.
- **Printed object lift** `0 30px 50px -30px` ink 70%: The RomakaseOS box back and the game box backs.
- **Hover lift** `0 10px 18px -8px` to `0 10px 18px -12px`, ink 55% to 60%: The primary tag button and the swatches on hover.

### Named Rules
**The Lit Shelf Rule.** Every shadow is soft, falls downward and uses a negative spread tinted with ink. A shadow tells the visitor that an object stands in light on a shelf. Hard offset shadows are not part of this world.

## Shapes

Printed objects are square-cut. Boxes, box backs, cards, tag buttons and swatches have no radius. Only 3 shapes are round: the yellow sticker, the install step discs and the contact shadow ellipses. Keycaps keep a 3px radius. The insert card has a 30px perforated stub with a dotted rule on its left edge and a fold crease across its middle. The handheld insert card is rotated 1.1deg. The blank seventh box uses a 2px dashed outline inset into its face.

**The Square Cut Rule.** A surface is square unless it is a sticker, a disc or a keycap.

## Components

### Buttons
Printed shop labels with a 2px ink border.
- **Shape:** Square, 56px high, 26px side padding. Hero buttons are 62px high.
- **Primary:** Sticker Yellow fill with ink text and a paper lift shadow. Hover raises it 2px and deepens the shadow.
- **Line:** Paper fill with ink text. Hover fills it with ink and turns the text white.
- **Dark and ghost:** Ink fill with white text, or a white outline on the navy closing band.
- **Focus:** A 3px solid `link` outline at 3px offset. On navy bands the outline is Sticker Yellow.

### Links
Catalogue Blue at weight 650, with a 1.5px underline at 45% that goes solid on hover. On box backs the underline uses the spot colour.

### Shelf board
A 42px steel board. The top face is 26px with a lit gradient. The front lip is 16px in `board-edge`. Boxes overlap the top face so they stand on it.

### RomakaseOS box and sticker
The big box shows its front and spine and carries the uncropped cover plate. The band, spine and box back use scheme roles only. The round yellow sticker sits on the front corner at -11deg and is the Try in browser link. Hover turns it to -5deg and scales it to 1.06.

### Game shelf
Six spines in their spot colours plus a blank seventh spine that links to `#make`. A click, a tap or the arrow keys pull a box. The pulled box slides forward and turns face-out on a damped spring. Its back slides in beside it on ink, with the spot colour as an 8px top rule and on the act names.

### Insert cards
Paper cards with the perforated stub, the fold crease and the paper lift shadow. Install steps are numbered with yellow discs that have a 2px ink border.

### Scheme swatches
Paper tiles, each with a mini picker drawn in its own scheme. A click re-inks the RomakaseOS box, sets `aria-pressed` and saves the choice in localStorage.

### Command block
An ink block with light text and a muted prompt. The copy button sits in its own column and turns yellow when the copy is done.

### Navigation
A 64px navy masthead with the R icon, the ROMAKASE wordmark and 5 links at 108% width. Hover turns a link yellow. At 640px the masthead keeps only 2 links.

### Named Rules
**The Doubled Outline Rule.** Show selection by position plus a doubled outline, never by colour alone. The selected spine rises 22px and gets a 6px double ink outline. The pressed swatch and the selected capture tab get a double outline.

**The Pull Rule.** Hover and turn use exponential ease-out: `--ease-out` for colour, `--spring` for movement. Only the box pull uses the damped spring `--spring-soft`. Under `prefers-reduced-motion` both are off, and the pull does not animate.

## Do's and Don'ts

### Do:
- **Do** ink the RomakaseOS box, its spine and its box back with scheme roles and `color-mix()` steps of them, so all 12 schemes re-ink it.
- **Do** give each game box one spot colour from its own art.
- **Do** stand every box on a steel shelf board.
- **Do** set the Archivo width for the role: extended for bands and headings, condensed for spines.
- **Do** show uncropped plates and real captures, and keep pixel art at `image-rendering: pixelated`.
- **Do** mark selection with position plus a doubled outline.
- **Do** turn off the ease-out and the spring under `prefers-reduced-motion`.

### Don't:
- **Don't** ink the RomakaseOS box with shop tokens or fixed hex values.
- **Don't** give a game box a second accent, or use a spot colour on a shop surface.
- **Don't** set headings, buttons or copy in JetBrains Mono.
- **Don't** use the damped spring `--spring-soft` for hover. It belongs to the box pull.
- **Don't** round cards, boxes or buttons.
- **Don't** use hard offset shadows.
- **Don't** add eyebrow or kicker labels above headings.
- **Don't** show colour as the only sign of selection.
- **Don't** put screenshots in fake device mockups.
- **Don't** show ROMs, BIOS files or invented game data.

## Launcher

`romakase-ui` is a separate surface. It draws on a virtual canvas that is 1080 units high, and it uses only the seven scheme roles.

- **Logo:** The cartridge prints with `bright-fg` for the shell and the letters, `dark-fg` for the grip, `selection` for the label, `muted` for the neck and `accent` for the pins. Each cell covers whole display pixels. The compact game list shows the R cartridge.
- **Type:** Jersey 15 sets the picker, the game list and the hints. Its em is a 27-pixel grid, so `FontManager` snaps a size to a multiple of 27 when it is within 12%. The smallest size is 27 display pixels. JetBrains Mono sets the settings, the search and the Game Menu.
- **Picker:** A 1000 by 600 card stands on a full-width band of 250-unit slices with a slope of 0.22. The focused card has a doubled accent outline, so focus does not depend on color.
- **Game list:** The list sits on the left. A capture and a description box sit on the right. An ordered-dither edge joins them. The selected game has an arrow and brighter text. On wide screens its name is also larger.
- **Layouts:** Screens of 1660 units or more use the wide layout. 4:3, 3:2 and 1:1 handhelds use the compact layout, with the hints under both columns.
- **Console scenes:** Each console fills the lower half of its 1536 by 1024 scene and has a light rim, so it reads against the background.
