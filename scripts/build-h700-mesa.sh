#!/usr/bin/env bash
#
# Build Mesa for the Mali-G31 of the Anbernic H700 handhelds, without LLVM.
#
# The Mesa package of Arch Linux ARM has the drivers of all graphics chips, and
# it loads LLVM: 214 MB together. The handheld needs only Panfrost, which has
# its own compiler. The menu shows about 3 seconds earlier with this package.
#
# Usage: ./scripts/build-h700-mesa.sh
#
# The script compiles on an x86-64 computer with a cross compiler, and it needs
# no ARM emulation. The result is out/h700/mesa/mesa-panfrost-*.pkg.tar.zst.
# Nothing happens when the result is up to date.
#
# Environment:
#   ENGINE                  docker | podman (default: docker if available)
#   ROMAKASE_BUILDER_IMAGE  Arch Linux image for the build
#   JOBS                    compile jobs (default: all processor cores)
#   FORCE=1                 build again
#
set -euo pipefail

VERSION=26.3.1
SHA256=4e4e438eac7b840a9383988cbb7c08dad8041da544b9319fc26d319fa7348961
RELEASE=1

log() { printf '\033[1;35m==> h700-mesa:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> h700-mesa:\033[0m %s\n' "$*" >&2; exit 1; }

if [[ "${1:-}" == --in-container ]]; then
  log "install the tools from the Arch Linux snapshot $SNAPSHOT"
  echo "Server = https://archive.archlinux.org/repos/$SNAPSHOT/\$repo/os/\$arch" >/etc/pacman.d/mirrorlist
  grep -q '^DisableSandbox' /etc/pacman.conf || sed -i '/^\[options\]/a DisableSandbox' /etc/pacman.conf
  pacman -Syy --noconfirm --needed archlinux-keyring >/dev/null
  pacman -Suu --noconfirm --needed base-devel aarch64-linux-gnu-gcc meson bison flex cmake \
    python-mako python-yaml python-packaging python-ply llvm clang libclc spirv-llvm-translator \
    spirv-tools glslang libdrm libelf expat zlib zstd wayland wayland-protocols libglvnd >/dev/null

  SOURCE_DATE_EPOCH="$(date -u -d "${SNAPSHOT//\//-}" +%s)"
  export SOURCE_DATE_EPOCH

  # The headers and the libraries of the handheld image, from the locked packages.
  SYS=/build/sysroot
  mkdir -p "$SYS"
  for file in /packages/*.pkg.tar.*; do
    tar -C "$SYS" -xf "$file" --wildcards 'usr/include/*' 'usr/lib/*' 'usr/share/pkgconfig/*' 2>/dev/null || true
  done
  ln -s usr/lib "$SYS/lib"
  mkdir -p "$SYS/usr/share/pkgconfig"
  cp /usr/share/pkgconfig/wayland-protocols.pc "$SYS/usr/share/pkgconfig/"
  cp -r /usr/share/wayland-protocols "$SYS/usr/share/"

  cd /build
  tar -xf "/sources/mesa-$VERSION.tar.xz"
  cd "mesa-$VERSION"
  options=(--prefix=/usr --libdir=lib --wrap-mode=nodownload --buildtype=release --optimization=2
    -D b_ndebug=true -D platforms=wayland -D glx=disabled -D glvnd=enabled -D gles1=disabled
    -D gallium-drivers=panfrost -D vulkan-drivers= -D gallium-va=disabled -D video-codecs=
    -D lmsensors=disabled -D libunwind=disabled -D valgrind=disabled -D build-tests=false)

  # Panfrost has small programs for the graphics chip. These tools compile them,
  # and they need LLVM, but only here.
  log "compile the tools"
  meson setup /build/host "${options[@]}" -D llvm=enabled -D mesa-clc=enabled -D precomp-compiler=enabled >/tmp/log 2>&1 ||
    { tail -25 /tmp/log; die "could not configure the tools"; }
  mapfile -t tools < <(ninja -C /build/host -t targets all | sed -nE 's/^([^:]*\/(mesa_clc|vtn_bindgen2|panfrost_compile)):.*/\1/p' | sort -u)
  ((${#tools[@]} == 3)) || die "expected 3 tools, found: ${tools[*]}"
  ninja -C /build/host -j"$JOBS" "${tools[@]}" >/tmp/log 2>&1 || { grep -E 'error|FAILED' /tmp/log | head -20; die "could not compile the tools"; }
  for tool in "${tools[@]}"; do install -m755 "/build/host/$tool" /usr/local/bin/; done

  link="'--sysroot=$SYS', '-L$SYS/usr/lib', '-Wl,-rpath-link=$SYS/usr/lib'"
  cat >/build/cross.ini <<EOF
[binaries]
c = 'aarch64-linux-gnu-gcc'
cpp = 'aarch64-linux-gnu-g++'
ar = 'aarch64-linux-gnu-gcc-ar'
strip = 'aarch64-linux-gnu-strip'
pkg-config = 'pkg-config'
[built-in options]
c_args = ['--sysroot=$SYS', '-mcpu=cortex-a53']
cpp_args = ['--sysroot=$SYS', '-mcpu=cortex-a53']
c_link_args = [$link]
cpp_link_args = [$link]
[properties]
sys_root = '$SYS'
pkg_config_libdir = '$SYS/usr/lib/pkgconfig:$SYS/usr/share/pkgconfig'
[host_machine]
system = 'linux'
cpu_family = 'aarch64'
cpu = 'cortex-a53'
endian = 'little'
EOF
  log "compile Mesa $VERSION for ARM64"
  meson setup /build/arm "${options[@]}" --cross-file /build/cross.ini \
    -D llvm=disabled -D spirv-tools=disabled -D mesa-clc=system -D precomp-compiler=system >/tmp/log 2>&1 ||
    { tail -25 /tmp/log; die "could not configure Mesa"; }
  ninja -C /build/arm -j"$JOBS" >/tmp/log 2>&1 || { grep -E 'error|FAILED' /tmp/log | head -20; die "could not compile Mesa"; }

  PKG=/build/pkg
  DESTDIR="$PKG" meson install -C /build/arm --strip >/dev/null
  install -Dm644 docs/license.rst "$PKG/usr/share/licenses/mesa-panfrost/license.rst"
  mapfile -t libraries < <(find "$PKG/usr/lib" -type f -name '*.so*')
  if aarch64-linux-gnu-readelf -d "${libraries[@]}" | grep -E 'NEEDED.*(LLVM|SPIRV)'; then die "Mesa still needs LLVM"; fi

  cat >"$PKG/.PKGINFO" <<EOF
pkgname = mesa-panfrost
pkgbase = mesa-panfrost
pkgver = 1:$VERSION-$RELEASE
pkgdesc = Open-source OpenGL ES driver for the Mali graphics chips, without LLVM
url = https://www.mesa3d.org/
builddate = $SOURCE_DATE_EPOCH
packager = Romakase
size = $(du -sb "$PKG" | cut -f1)
arch = aarch64
license = MIT AND BSD-3-Clause AND SGI-B-2.0
conflict = mesa
provides = mesa=1:$VERSION-$RELEASE
provides = opengl-driver
$(printf 'depend = %s\n' expat glibc libdrm libgcc libglvnd libstdc++ wayland zlib zstd)
EOF
  rm -rf /out/new
  mkdir -p /out/new
  (cd "$PKG" && LC_ALL=C tar --sort=name --mtime="@$SOURCE_DATE_EPOCH" --owner=0 --group=0 -cf - .PKGINFO usr) |
    zstd -q -19 -T0 -o "/out/new/mesa-panfrost-$VERSION-$RELEASE-aarch64.pkg.tar.zst"
  chown -R "$HOST_UID:$HOST_GID" /out/new
  exit 0
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
IMAGE="${ROMAKASE_BUILDER_IMAGE:-docker.io/library/archlinux:base-devel}"
SOURCES="$ROOT/work/h700/sources"
OUT="$ROOT/out/h700/mesa"
LOCK="$ROOT/config/h700/packages.lock"

locked="$(sed -nE 's|.* extra/mesa-1:([0-9.]+)-.*|\1|p' "$LOCK")"
[[ "$locked" == "$VERSION" ]] || die "packages.lock has Mesa $locked. Set VERSION and SHA256 in this script to that version."
SNAPSHOT="$(sed -nE 's|^Server = https://archive.archlinux.org/repos/([0-9]{4}/[0-9]{2}/[0-9]{2})/.*|\1|p' "$ROOT/config/pacman.conf" | head -n1)"
[[ -n "$SNAPSHOT" ]] || die "could not read the snapshot date from config/pacman.conf"

stamp="$( (echo "$SNAPSHOT" && cat "$LOCK" "$ROOT/scripts/build-h700-mesa.sh") | sha256sum | cut -d' ' -f1)"
if [[ "${FORCE:-0}" != 1 && -f "$OUT/.stamp" && "$(<"$OUT/.stamp")" == "$stamp" ]]; then
  log "out/h700/mesa is up to date"
  exit 0
fi

"$ROOT/scripts/h700-packages.sh" fetch
mkdir -p "$SOURCES" "$OUT"
file="$SOURCES/mesa-$VERSION.tar.xz"
if ! echo "$SHA256  $file" | sha256sum --check --status 2>/dev/null; then
  log "download mesa-$VERSION.tar.xz"
  curl -fL --silent --show-error --retry 5 --retry-delay 3 -o "$file.part" "https://archive.mesa3d.org/mesa-$VERSION.tar.xz"
  echo "$SHA256  $file.part" | sha256sum --check --status || die "wrong SHA-256: mesa-$VERSION.tar.xz"
  mv "$file.part" "$file"
fi

# The packages that Mesa compiles against.
packages="$(mktemp -d "$ROOT/work/h700/mesa.XXXXXX")"
trap 'rm -rf "$packages"' EXIT
while read -r name; do
  if [[ "$name" =~ ^(glibc|linux-api-headers|gcc|libgcc|libstdc\+\+|libatomic|expat|libdrm|libelf|libffi|libglvnd|wayland|xz|bzip2|zlib|zstd)-([0-9]+:)?[0-9][^-]*-[0-9.]+-[a-z0-9_]+\.pkg ]]; then
    ln "$ROOT/work/h700/packages/$name" "$packages/"
  fi
done < <("$ROOT/scripts/h700-packages.sh" list build)

"$ENGINE" run --rm --platform linux/amd64 \
  -v "$packages:/packages:ro" \
  -v "$SOURCES:/sources:ro" \
  -v "$ROOT/scripts/build-h700-mesa.sh:/build-h700-mesa.sh:ro" \
  -v "$OUT:/out" \
  -v romakase-pacman-cache:/var/cache/pacman/pkg \
  -e SNAPSHOT="$SNAPSHOT" -e JOBS="${JOBS:-$(nproc)}" -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  "$IMAGE" bash /build-h700-mesa.sh --in-container

rm -f "$OUT"/*.pkg.tar.zst
mv "$OUT"/new/* "$OUT/"
rmdir "$OUT/new"
echo "$stamp" >"$OUT/.stamp"
log "done: $(du -h "$OUT"/*.pkg.tar.zst | cut -f1) in out/h700/mesa"
