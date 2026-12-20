---
name: Romakase
description: Immutable, console-style retro gaming OS for x86_64 UEFI PCs. The site is the box's own picker, running in a browser.
colors:
  ground: "#1a1b26"
  text: "#a9b1d6"
  text-bright: "#c0caf5"
  text-dark: "#565f89"
  muted: "#414868"
  accent: "#7aa2f7"
  selection: "#292e42"
typography:
  display:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "max(28px, calc(62 * var(--k)))"
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: "normal"
  section-title:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "clamp(32px, 3.4vw, 48px)"
    fontWeight: 700
    lineHeight: 1.1
  body:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.6
  code:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.7
rounded:
  none: "0px"
  keycap: "3px"
spacing:
  rule: "1px"
  gutter: "20px"
  section: "clamp(72px, 9vw, 136px)"
components:
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.ground}"
    rounded: "{rounded.none}"
  button-primary-hover:
    backgroundColor: "{colors.text-bright}"
    textColor: "{colors.ground}"
  button-outline:
    backgroundColor: "transparent"
    textColor: "{colors.accent}"
    rounded: "{rounded.none}"
  button-outline-hover:
    backgroundColor: "{colors.selection}"
    textColor: "{colors.text-bright}"
  keycap:
    textColor: "{colors.text-bright}"
    rounded: "{rounded.keycap}"
    height: "2em"
---

# Design System: Romakase

## Overview

The site behaves like the console it sells. The first viewport is the box's own ES-DE picker: a row of skewed pixel-art scene slices around one bordered card, a system logo, a dim mono details line, the headline, the download, and a key-hint bar. Every section below it stays in that world: flat Omarchy palette ground, JetBrains Mono everywhere, 1px rules, square corners, and the R pixel icon with the ROMAKASE arcade wordmark. Mode on the landing page is Persuade. The visitor is a retro-gaming tinkerer deciding whether to flash an image.

The palette is not fixed. The twelve Omarchy schemes that ES-DE ships (UI Settings > Color scheme) re-theme the page live, so every colour rule is written against the seven palette roles, never against Tokyo Night hex values.

## Colors

The frontmatter lists Tokyo Night, the default. Each scheme supplies the same seven roles (`bg fg brightFg darkFg muted accent selection`), copied exactly from `packages/romakase-theme/es-de/romakase-es-de/theme.xml` into `site/src/data/schemes.ts`.

### Primary
- **accent** (`--accent`): the selected card's 3px border, the primary button fill, links, focus rings, `::selection`. It is the only colour that says "this one".

### Neutral
- **ground** (`--bg`): flat page field. No gradients, no texture.
- **text** (`--fg`): body copy.
- **text-bright** (`--bright-fg`): headings, keycaps, commands.
- **text-dark** (`--dark-fg`): shell prompts, secondary metadata.
- **muted** (`--muted`): scrollbar thumb, the icon's shadow pixels.
- **selection** (`--selection`): hover fill on outline buttons, selected rows.

Derived, never hand-picked: `--rule` (accent 38% into ground), `--rule-quiet` (muted 70% into ground), `--well` (ground 78% into black, for command blocks and screen bezels), `--dim` (fg 82% into ground).

### Named Rules
- **One accent per decision.** The accent marks the current selection and the primary action. It never decorates.
- **Roles, not values.** Any new colour must come from `color-mix()` of palette roles so it survives a scheme swap.

## Typography

JetBrains Mono (400/500/700, self-hosted with @fontsource) for everything: display, body, code and labels. `calt` is off so `->` and `!=` stay literal in commands.

### Hierarchy
- **Display** (hero headline): 700 weight, scales with `--k` (62px at 1920x1080).
- **Section title**: 700 weight, `clamp(32px, 3.4vw, 48px)`.
- **Step title**: 26px, 700 weight.
- **Body**: 17px with 1.6 line height. Measure is held under about 70ch.
- **Code / commands**: 15px with 1.7 line height, in a `--well` block that scrolls horizontally.

## Layout

- The hero is sized in 1920x1080 units: `--k = min(100vw/1920, 100svh/1130)`. Every hero dimension is `calc(n * var(--k))`, so the comp reproduces at any desktop size. On widths of 760px or less, `--k = 100vw/820` and the card fills the width with slices peeking at the edges.
- Picker geometry: the card is 636x446 (row width, bounding box 734) and slices are 167x351, with a 16px gap and three slices per side. Skew is `atan(0.22)` = 12.407deg with the top edge shifted right. The images inside are counter-skewed.
- Below the hero: `.wrap` is 1320px max with 20px gutters. Sections use a two-column grid (title and lede on the left, body on the right) separated by 1px rules, and collapse to one column on mobile. Grid tracks are `minmax(0, 1fr)` so long commands scroll inside their block instead of widening the page.

## Elevation & Depth

None. Depth comes from the selected card's size, border and brightness against dimmed slices (`brightness(0.8)`). There are no shadows anywhere.

## Shapes

Square corners everywhere. The single exception is the keycap's 3px radius, which mirrors the real key-hint glyphs in the ES-DE theme. The parallelogram at slope 0.22 is the brand's signature shape: picker tiles, swatch previews.

## Components

### Buttons
- **Primary**: solid accent with ground-coloured text, 2px accent border, 700 weight. Hover turns it bright-fg.
- **Outline**: 2px accent border with accent text. Hover fills it with selection.

### Command block (`Shell.astro`)
A `--well` field with a 1px quiet rule. A `$` prompt in text-dark, followed by the command in bright-fg. The copy button sits in its own column at the top right and never covers the text.

### Screens
Real 1920x1080 QEMU captures inside a plain `--well` bezel with a 1px rule. They are framed like a screen, never inside a fake device mockup.

### Navigation
A top bar with a 1px rule under it: icon and wordmark on the left, How it works / Controls / Docs / GitHub on the right. A bottom key-hint bar with a 1px rule above it uses keycaps (← → browse, ↵ select), with a tap variant on touch screens.

### Live Picker (signature)
An `<ol>` of 11 slots, ring-ordered so the neighbours match the comp. Selection changes with ←/→, a click or tap on a slice, or a horizontal swipe. Enter, or a click on the card, scrolls to How it works. Slots animate `--xk`, `--w` and `--h` (registered with @property) over 300ms ease-out, and snap without a transition when they wrap around the ring. Under `prefers-reduced-motion` the transitions are off. A polite live region announces the selected system.

### Scheme swatches
Twelve buttons, each a mini picker drawn in its own palette. Clicking one sets the seven CSS variables on `:root`, `aria-pressed`, the meta theme-color and the `romakase-scheme` key in localStorage.

## Do's and Don'ts

### Do:
- Show the real thing: the live picker, real QEMU captures, real commands.
- Keep pixel art crisp (`image-rendering: pixelated`).
- Write every colour against a palette role so all twelve schemes hold.
- Credit Linear theme logos (CC BY-NC-SA) wherever they appear.

### Don't:
- Don't use rounded cards, shadows, gradients or gradient text.
- Don't add eyebrow or kicker labels above headings, or generic icon-card feature grids.
- Don't put screenshots in fake device mockups.
- Don't show ROMs, BIOS files or invented game data.
