#!/usr/bin/env bash
#
# Test the built-in games in a container with the packages of the PC image. It builds romakase-ui and
# romakase-games, then the launcher program starts a LÖVE game and each b2d game without a screen.
#
# Usage: ./scripts/test-games.sh
#
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/test-lib.sh"

# The same date of the Arch Linux archive as the image.
snapshot="$(sed -nE 's|^Server = https://archive.archlinux.org/repos/([0-9]{4}/[0-9]{2}/[0-9]{2})/.*|\1|p' /src/config/pacman.conf | head -n1)"
echo "Server = https://archive.archlinux.org/repos/$snapshot/\$repo/os/\$arch" >/etc/pacman.d/mirrorlist
grep -q '^DisableSandbox' /etc/pacman.conf || sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
pacman -Syyuu --noconfirm >/dev/null 2>&1
pacman -S --noconfirm --needed love cmake python python-yaml sdl2 sdl3 mesa freetype2 libarchive libwebp libpng \
  libjpeg-turbo libsndfile openssl zlib curl libglvnd libvorbis mpg123 >/dev/null 2>&1

useradd -m -U romakase
install -d -o romakase -g romakase /tmp/build /tmp/build/{src,pkg} /userdata /userdata/{roms,system}
cp -r /src/packages /src/games /src/scripts /src/config /tmp/build/
chown -R romakase /tmp/build
for pkg in romakase-ui romakase-games; do
  # --nodeps, because the theme is not a part of this test. pacman checks the libraries of the games below.
  runuser -u romakase -- env -C "/tmp/build/packages/$pkg" BUILDDIR=/tmp/build/src SRCDEST=/tmp/build/src \
    PKGDEST=/tmp/build/pkg makepkg --nodeps --noconfirm >"/tmp/$pkg.log" 2>&1 ||
    { tail -40 "/tmp/$pkg.log"; echo "FAIL  build $pkg"; exit 1; }
  ok "build $pkg"
done
check "all libraries of the games are packages of the image" pass "" \
  pacman -U --noconfirm /tmp/build/pkg/romakase-games-*.pkg.tar.zst
pacman -Udd --noconfirm /tmp/build/pkg/romakase-ui-*.pkg.tar.zst >/dev/null 2>&1
install -Dm644 /src/config/defaults.yml /usr/share/romakase/defaults.yml

GAMES=/usr/share/romakase/games
ROMS=/userdata/roms/romakase
runuser -u romakase -- ln -s "$GAMES" "$ROMS"
start() { # file, more environment
  env "${@:2}" ROMAKASE_USERDATA=/userdata SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy \
    timeout -s TERM -k 5 60 romakase-configgen --system romakase --rom "$1"
}
export -f start
run() { start "$@"; }

# --- The list of games ------------------------------------------------------

b2d=()
while read -r meta; do b2d+=("$(basename "$(dirname "$meta")")"); done < <(grep -lx 'engine: b2d' /src/games/*/meta.yml)
check "the package has a file, a picture and a name for each game" pass "" bash -ec '
  for meta in /src/games/*/meta.yml; do
    slug=$(basename "$(dirname "$meta")")
    [[ $slug != TEMPLATE ]] || continue
    ls '"$GAMES"'/"$slug".{love,b2d} 2>/dev/null | grep -q .
    [[ -f '"$GAMES"'/screenshots/$slug.png ]]
    grep -q "<path>./$slug\." '"$GAMES"'/gamelist.xml
  done'

# --- b2d games --------------------------------------------------------------

for slug in "${b2d[@]}"; do
  (start "$ROMS/$slug.b2d" B2D_SHOT="40:/tmp/$slug.png" >"/tmp/$slug.out" 2>&1; echo $? >"/tmp/$slug.exit") &
done
wait
for slug in "${b2d[@]}"; do
  cp "/tmp/$slug.out" /tmp/out
  if [[ "$(<"/tmp/$slug.exit")" == 0 && -s "/tmp/$slug.png" ]]; then ok "$slug starts and draws"; else bad "$slug starts and draws"; fi
done

one="$ROMS/${b2d[0]}.b2d"
check "a dry run names the folder for saves" pass 'saves_dir = "/userdata/saves/romakase"' \
  romakase-configgen --system romakase --rom "$one" --dry-run
check "OpenGL ES also works, as on the handheld" pass "" run "$one" B2D_GL=es B2D_SHOT=5:/tmp/es.png
check "the frame rate and the countdown do not stop a game" pass "" \
  run "$one" ROMAKASE_STOP_AT=60 ROMAKASE_DISPLAY=cage B2D_SHOT=5:/tmp/notice.png

# The launcher ends a game with this signal, when the play time is over.
runs() { # file, process: it runs until the signal, and ends without an error
  start "$1" & local job=$!
  sleep 6
  pkill -TERM -x "$2" || return 1
  wait "$job"
}
export -f runs
expect "a b2d game ends when the launcher asks" pass "" bash -c "runs $one ${b2d[0]}.b2d"
expect "a LÖVE game still starts and ends" pass "" bash -c "runs $ROMS/maki-stack.love love"

# Files of the player, as Web Drop writes them.
mkdir /tmp/mine
cp "$GAMES/${b2d[0]}.b2d" /tmp/mine/mine.b2d
echo 'not a game' >/tmp/mine/text.b2d
cp "$GAMES/${b2d[0]}.b2d" /tmp/mine/other.b2d
printf '\x03' | dd of=/tmp/mine/other.b2d bs=1 seek=18 conv=notrunc status=none # another processor in the ELF header
chmod 644 /tmp/mine/*
chown -R romakase /tmp/mine
expect "a file without the program mark starts" pass "" bash -c 'start /tmp/mine/mine.b2d B2D_SHOT=5:/tmp/mine/mine.png'
expect "a game for another processor says so" fail "not for the processor" bash -c 'start /tmp/mine/other.b2d'
expect "a file that is not a game does not start" fail "cannot start" bash -c 'start /tmp/mine/text.b2d'

finish
