#!/usr/bin/env bash
# Print the files that the handheld needs until the menu shows. The build runs
# this script inside the root filesystem. The initramfs hook reads the files
# from the card while systemd starts. Each line is one reader.
set -euo pipefail

# The files and their libraries, without the leading slash. A start uses only a
# small part of these large libraries, so the kernel reads that part later.
later='lib(icudata|crypto|opus|vorbisenc|FLAC|mp3lame|mpg123|brotlienc|SPIRV-Tools)[.-]'
with_libraries() {
  { ldd "$1" 2>/dev/null | grep -oE '/usr/lib/[^ ]+' || true; printf '%s\n' "$@"; ldd "$@" 2>/dev/null | grep -oE '/usr/lib/[^ ]+' || true; } |
    grep -vE "$later" | { xargs readlink -e || true; } | awk '!seen[$0]++' | sed 's|^/||' | paste -sd' '
}

shopt -s nullglob
# systemd needs its files first, and it opens four libraries that ldd does not show.
# Then the launcher starts. So each reader begins with one half of the files of systemd.
with_libraries /usr/lib/systemd/{systemd,libsystemd-core-*.so} /usr/bin/{bash,seatd,cage} \
  /usr/lib/lib{EGL_mesa,GLESv2,EGL}.so.? /usr/lib/gbm/dri_gbm.so /usr/lib/libgallium-*.so
with_libraries /usr/lib/systemd/libsystemd-shared-*.so /usr/lib/lib{kmod,mount,bpf,seccomp}.so.? \
  /usr/lib/systemd/{systemd-executor,systemd-udevd} /usr/bin/udevadm \
  /usr/bin/romakase-ui /usr/lib/libSDL3.so.0 /usr/lib/libwayland-{egl,cursor}.so.? \
  /usr/share/fonts/TTF/JetBrainsMono-{Regular,Medium,Bold}.ttf /usr/share/romakase/fonts/*.ttf
