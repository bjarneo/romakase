#!/usr/bin/env bash
# Cut the pixel-art scene masters into the images the ES-DE theme draws.
#
#   art/scenes/<scene>.webp  ->  assets/scenes/<scene>/card.webp   734x446 skewed card
#                                                      slice.webp  244x351 skewed slice
#                                                      strip.webp  1920x351 six slats, gamelist
#                                                      near.webp   734x351 strip under the card box
#   assets/chrome/*.png      masks and frames, tinted by the theme at runtime
#   assets/systems/<system>  -> ../scenes/<scene>  (one scene per system)
#
# Geometry is for a 1920x1080 screen; the theme scales it for others.
# The skew is Omarchy's picker slope: the top edge moves 0.22 px right per px of height.
# Needs ImageMagick 7 (magick). Run after changing a master or the scene map.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
art="$here/art/scenes"
theme="$here/es-de/romakase-es-de/assets"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

command -v magick >/dev/null || { echo "build-scene-assets: needs ImageMagick 7 (magick)" >&2; exit 1; }

# scene  slice-focus-x  strip-focus-y
SCENES="
dusk-lake   0.50 0.55
meadow      0.50 0.50
ocean       0.50 0.50
neon-city   0.50 0.50
ruins       0.62 0.50
snow-cabin  0.45 0.50
lighthouse  0.78 0.50
gb-forest   0.50 0.50
beach       0.30 0.50
volcano     0.65 0.45
space       0.65 0.50
sushi-bar   0.45 0.50
"

# system  scene
SYSTEMS="
snes dusk-lake
sfc dusk-lake
nes meadow
famicom meadow
fds meadow
gbc ocean
gba neon-city
megadrive ruins
genesis ruins
segacd ruins
megacd ruins
n64 snow-cabin
mastersystem lighthouse
sg-1000 lighthouse
gb gb-forest
gamegear beach
pcengine volcano
pcenginecd volcano
tg16 volcano
tg-cd volcano
psx space
auto-allgames sushi-bar
auto-favorites sushi-bar
auto-lastplayed sushi-bar
custom-collections sushi-bar
default sushi-bar
"

CARD_W=734 CARD_H=446 CARD_DX=98
SLICE_W=244 SLICE_H=351 SLICE_DX=77
STRIP_W=1920
SLAT_CENTRES="161 348 535 1385 1572 1759"   # 960 -/+ 425, 612, 799

para() { # w h dx [inset] -> polygon points
  local w=$1 h=$2 dx=$3 i=${4:-0}
  echo "$((dx + i)),$i $((w - 1 - i)),$i $((w - 1 - dx - i)),$((h - 1 - i)) $i,$((h - 1 - i))"
}

mask() { # out w h dx
  magick -size "$2x$3" xc:black -fill white -draw "polygon $(para "$2" "$3" "$4")" "$1"
}

border() { # out w h dx alpha -- 1px light edge baked into slices
  magick -size "$2x$3" xc:none -fill none -stroke "rgba(255,255,255,$5)" -strokewidth 1 \
    -draw "polygon $(para "$2" "$3" "$4")" "$1"
}

mask "$tmp/card-mask.png" $CARD_W $CARD_H $CARD_DX
mask "$tmp/slice-mask.png" $SLICE_W $SLICE_H $SLICE_DX
border "$tmp/slice-border.png" $SLICE_W $SLICE_H $SLICE_DX 0.5

# Strip mask and borders: six slats where the system view draws its slices.
strip_mask=(-size "${STRIP_W}x${SLICE_H}" xc:black -fill white)
strip_border=(-size "${STRIP_W}x${SLICE_H}" xc:none -fill none -stroke "rgba(255,255,255,0.5)" -strokewidth 1)
for c in $SLAT_CENTRES; do
  l=$((c - SLICE_W / 2))
  pts="$((l + SLICE_DX)),0 $((l + SLICE_W - 1)),0 $((l + SLICE_W - 1 - SLICE_DX)),$((SLICE_H - 1)) $l,$((SLICE_H - 1))"
  strip_mask+=(-draw "polygon $pts")
  strip_border+=(-draw "polygon $pts")
done
magick "${strip_mask[@]}" "$tmp/strip-mask.png"
magick "${strip_border[@]}" "$tmp/strip-border.png"

rm -rf "$theme/scenes" "$theme/systems" "$theme/chrome"
mkdir -p "$theme/scenes" "$theme/systems" "$theme/chrome"

echo "$SCENES" | while read -r scene fx fy; do
  [ -n "$scene" ] || continue
  src="$art/$scene.webp"
  out="$theme/scenes/$scene"
  mkdir -p "$out"

  magick "$src" -resize "${CARD_W}x${CARD_H}^" -gravity center -extent "${CARD_W}x${CARD_H}" \
    "$tmp/card-mask.png" -alpha off -compose CopyOpacity -composite \
    -define webp:alpha-quality=100 -quality 92 "$out/card.webp"

  # Slice: the scene at slice height, a column picked around the focus x.
  sw=$(magick "$src" -resize "x${SLICE_H}" -format '%w' info:)
  x0=$(awk -v w="$sw" -v f="$fx" -v s=$SLICE_W 'BEGIN { x = int(w * f - s / 2); if (x < 0) x = 0; if (x > w - s) x = w - s; print x }')
  magick "$src" -resize "x${SLICE_H}" -crop "${SLICE_W}x${SLICE_H}+${x0}+0" +repage \
    "$tmp/slice-mask.png" -alpha off -compose CopyOpacity -composite \
    "$tmp/slice-border.png" -compose Over -composite \
    -define webp:alpha-quality=100 -quality 92 "$out/slice.webp"

  # Strip: the whole scene as one panorama seen through the six slats.
  sh=$(magick "$src" -resize "${STRIP_W}x" -format '%h' info:)
  y0=$(awk -v h="$sh" -v f="$fy" -v s=$SLICE_H 'BEGIN { y = int(h * f - s / 2); if (y < 0) y = 0; if (y > h - s) y = h - s; print y }')
  magick "$src" -resize "${STRIP_W}x" -crop "${STRIP_W}x${SLICE_H}+0+${y0}" +repage \
    "$tmp/strip-mask.png" -alpha off -compose CopyOpacity -composite \
    "$tmp/strip-border.png" -compose Over -composite \
    -define webp:alpha-quality=100 -quality 88 "$out/strip.webp"
  # Near: the strip's columns under the card box. The gamelist draws it over the
  # card mask, whose corner triangles would otherwise cut the neighbouring slats.
  magick "$out/strip.webp" -crop "${CARD_W}x${SLICE_H}+$(((STRIP_W - CARD_W) / 2))+0" +repage \
    -define webp:lossless=true "$out/near.webp"
done

echo "$SYSTEMS" | while read -r system scene; do
  [ -n "$system" ] || continue
  ln -sfn "../scenes/$scene" "$theme/systems/$system"
done

# Chrome, drawn white so the theme can tint it from the colour scheme.
c="$theme/chrome"
magick -size 1x1 xc:white "$c/pixel.png"
# Hides the half-visible fourth slice at each screen edge. Drawn 2 px taller
# than the band at top and bottom (same slope) so rounding never leaves a row.
EH=$((SLICE_H + 4))
magick -size "${STRIP_W}x${EH}" xc:none -fill white \
  -draw "polygon 0,0 107,0 28,$((EH - 1)) 0,$((EH - 1))" \
  -draw "polygon 1890,0 $((STRIP_W - 1)),0 $((STRIP_W - 1)),$((EH - 1)) 1813,$((EH - 1))" \
  "$c/edge-mask.png"
# 3px accent frame inside the card's parallelogram.
magick -size "${CARD_W}x${CARD_H}" xc:none -fill white -draw "polygon $(para $CARD_W $CARD_H $CARD_DX)" \
  \( -size "${CARD_W}x${CARD_H}" xc:none -fill white -draw "polygon 101,3 730,3 633,442 4,442" \) \
  -compose DstOut -composite "$c/card-frame.png"
# Ground-coloured corners that turn a rectangular screenshot into the card shape.
magick -size "${CARD_W}x${CARD_H}" xc:none -fill white \
  -draw "polygon 0,0 $CARD_DX,0 0,$((CARD_H - 1))" \
  -draw "polygon $((CARD_W - 1)),0 $((CARD_W - 1)),$((CARD_H - 1)) $((CARD_W - 1 - CARD_DX)),$((CARD_H - 1))" \
  "$c/card-mask.png"

python3 "$here/tools/build-pixel-field.py"

echo "build-scene-assets: wrote $theme/{scenes,systems,chrome}"
