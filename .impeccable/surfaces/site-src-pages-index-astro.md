---
version: 1
slug: "site-src-pages-index-astro"
primary_target: "site/src/pages/index.astro"
related_targets: ["site"]
---

## Scope

GitHub Pages landing site for Romakase (`site/`, Astro + Tailwind v4). Mode: Persuade. Visitor: a retro-gaming tinkerer, often an Omarchy user, deciding whether to flash an image. Action: download the x86_64 image from GitHub Releases, then follow How it works. Proof: real QEMU screenshots, the immutable layer model, the controls, the 12 colour schemes. Constraints: base path `/romakase`; no ROMs, BIOS or fake game data; Linear logos credited CC BY-NC-SA.

## Direction contract

THESIS: The hero is the console. A live Omarchy-style picker strip you drive with arrows, taps or swipes sits where a marketing hero would, then the download. It refuses the category default: a product screenshot beside a headline with a feature-icon grid below.

OWN-WORLD: Omarchy palette tokens (Tokyo Night default, 12 swappable live); flat ground; 1px rules; 3px accent border on the selected card only; square corners; JetBrains Mono everywhere; parallelogram skew slope 0.22; authored 16-bit pixel-art scenes rendered pixelated; the R pixel icon and ROMAKASE arcade wordmark.

STORY: The visitor sees the box's own UI working, understands it boots to a picker, learns it cannot break (read-only + overlay + SHARE), sees real screenshots and controls, re-themes the page, downloads.

FIRST VIEWPORT: Top bar nav (icon + wordmark left; How it works, Controls, Docs, GitHub right; 1px rule). Centred band: skewed card ~38% width with three dim slices per side. System logo, dim mono details line, headline "Plug in. Pick. Play.", solid Download + outlined How it works. Bottom bar: 1px rule, key hints.

FORM: Live Picker, the approved comp `.impeccable/mocks/decision/lp-picker.png` from the landing-page decision round (payload-lp.json); comp-first; no roll seed key (chosen in that round).

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
