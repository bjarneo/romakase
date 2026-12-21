#!/usr/bin/env bash
#
# Build the Romakase Web Demo (aarch64 zstd EROFS for browser Wasm Linux / unkernel).
#
# Produces:
#   out/web-demo/distros/romakase.manifest.json
#   out/web-demo/distros/chunks/<digest16>/NNN.bin   (<=45 MiB each)
#
# Preinstalls free/open-source homebrew games from ROMAKASE_WEB_ROMS
# (default: /home/bjarneo/romakase-roms) ONLY inside this browser demo image.
# The x86_64 OS image remains strictly ROM-free.
#
# Usage: ./scripts/build-web-demo.sh [base] [repo] [rootfs] [pack]  (default: all)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/work/web-demo"
OUT_REPO="$ROOT/out/web-repo"
OUT_WEB="$ROOT/out/web-demo"
ROMS_DIR="${ROMAKASE_WEB_ROMS:-/home/bjarneo/romakase-roms}"
ALARM_URL="http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz"
BASE_IMG="romakase-alarm-base:latest"
MIRROR='https://arm-stable-mirror.omarchy.org/$arch/$repo'

STAGES=("$@")
((${#STAGES[@]})) || STAGES=(base repo rootfs pack)
for s in "${STAGES[@]}"; do
  case "$s" in base | repo | rootfs | pack) ;; *) echo "unknown stage: $s" >&2; exit 1 ;; esac
done

log() { printf '\033[1;35m==> build-web-demo:\033[0m %s\n' "$*"; }
mkdir -p "$WORK/cache" "$WORK/erofs-out" "$OUT_REPO" "$OUT_WEB"

stage_base() {
  if docker image inspect "$BASE_IMG" >/dev/null 2>&1 && [[ "${REBUILD_BASE:-0}" != 1 ]]; then
    log "base image $BASE_IMG already imported"
    return 0
  fi
  local tar="$WORK/cache/alarm.tar.gz"
  if [[ ! -f "$tar" ]]; then
    log "downloading ArchLinuxARM-aarch64-latest.tar.gz"
    curl -fL "$ALARM_URL" -o "$tar.part"
    mv "$tar.part" "$tar"
  fi
  log "importing $BASE_IMG (--platform linux/arm64)"
  zcat "$tar" | docker import --platform linux/arm64 - "$BASE_IMG" >/dev/null
}

stage_repo() {
  log "building aarch64 local packages into out/web-repo"
  docker run --rm --platform linux/arm64 \
    -v "$ROOT:/src" \
    -v romakase-web-work:/work \
    -v romakase-web-pacman-cache:/var/cache/pacman/pkg \
    -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
    -e FORCE="${FORCE:-0}" \
    -w /src "$BASE_IMG" bash -euo pipefail -c '
      echo "Server = https://arm-stable-mirror.omarchy.org/\$arch/\$repo" >/etc/pacman.d/mirrorlist
      grep -q "^DisableSandbox" /etc/pacman.conf || sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
      sed -i "s/^#\?ParallelDownloads.*/ParallelDownloads = 8/" /etc/pacman.conf
      pacman-key --init >/dev/null 2>&1 || true
      pacman-key --populate archlinuxarm >/dev/null 2>&1 || true
      # Drop kernel/firmware so pacman -Syu is fast
      for p in $(pacman -Qq 2>/dev/null | grep -E "^(linux-aarch64|linux-firmware|mkinitcpio)" || true); do
        pacman -Rdd --noconfirm "$p" >/dev/null 2>&1 || true
      done
      pacman -Syy --noconfirm archlinux-keyring archlinuxarm-keyring >/dev/null 2>&1 || true
      pacman -Syu --noconfirm >/dev/null
      pacman -S --noconfirm --needed \
        base-devel cmake pkgconf git \
        libjpeg-turbo openexr openjpeg2 libwebp libraw libtiff jxrlib extra/mesa glu \
        bluez-libs curl ffmpeg freetype2 gettext harfbuzz icu libgit2 poppler pugixml sdl2 >/dev/null

      id builder >/dev/null 2>&1 || useradd -m -u "$HOST_UID" -o builder
      mkdir -p /work/makepkg/build /work/makepkg/src /src/out/web-repo
      chown -R builder /work/makepkg /src/out/web-repo

      build_as_builder() {
        local name="$1"
        su -s /bin/bash builder -c "
          set -euo pipefail
          export PKGDEST=/src/out/web-repo
          export BUILDDIR=/work/makepkg/build
          export SRCDEST=/work/makepkg/src
          export MAKEFLAGS=\"-j\$(nproc)\"
          REPO_DB=/src/out/web-repo/romakase.db.tar.zst
          dir=\"/src/packages/$name\"
          mapfile -t outs < <(cd \"\$dir\" && makepkg --packagelist)
          ok=1
          for f in \"\${outs[@]}\"; do
            if [[ ! -f \"\$f\" ]] || [[ -n \"\$(find -L \"\$dir\" -newer \"\$f\" -print -quit)\" ]]; then ok=0; fi
          done
          if [[ \$ok -eq 1 && \"\${FORCE:-0}\" != 1 ]]; then
            echo \"==> web-repo: $name is up to date\"
          else
            echo \"==> web-repo: building $name\"
            (cd \"\$dir\" && makepkg --nodeps --noconfirm --cleanbuild --clean --force)
          fi
          repo-add --remove --quiet \"\$REPO_DB\" \"\${outs[@]}\"
        "
      }

      build_as_builder freeimage
      pacman -U --needed --noconfirm --asdeps /src/out/web-repo/freeimage-*.pkg.tar.* >/dev/null
      build_as_builder emulationstation-de
      build_as_builder romakase-configgen
      build_as_builder romakase-theme
      chown -R "$HOST_UID:$HOST_GID" /src/out/web-repo
    '
}

stage_rootfs() {
  log "assembling lean aarch64 Romakase Web rootfs + preinstalled homebrew ROMs"
  [[ -d "$ROMS_DIR" ]] || { echo "ROMS_DIR not found: $ROMS_DIR" >&2; exit 1; }

  docker run --rm --privileged --platform linux/arm64 \
    -v "$ROOT:/src" \
    -v "$ROMS_DIR:/roms:ro" \
    -v "$WORK/erofs-out:/erofs-out" \
    -v romakase-web-work:/work \
    -v romakase-web-pacman-cache:/var/cache/pacman/pkg \
    -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
    -w /src "$BASE_IMG" bash -euo pipefail -c '
      echo "Server = https://arm-stable-mirror.omarchy.org/\$arch/\$repo" >/etc/pacman.d/mirrorlist
      grep -q "^DisableSandbox" /etc/pacman.conf || sed -i "/^\[options\]/a DisableSandbox" /etc/pacman.conf
      sed -i "s/^#\?ParallelDownloads.*/ParallelDownloads = 8/" /etc/pacman.conf
      pacman-key --init >/dev/null 2>&1 || true
      pacman-key --populate archlinuxarm >/dev/null 2>&1 || true
      for p in $(pacman -Qq 2>/dev/null | grep -E "^(linux-aarch64|linux-firmware|mkinitcpio)" || true); do
        pacman -Rdd --noconfirm "$p" >/dev/null 2>&1 || true
      done
      pacman -Syy --noconfirm archlinux-keyring archlinuxarm-keyring >/dev/null 2>&1 || true
      pacman -Syu --noconfirm >/dev/null
      pacman -S --noconfirm --needed arch-install-scripts python zstd >/dev/null

      ROOTFS=/work/web-rootfs
      rm -rf --one-file-system "$ROOTFS"
      mkdir -p "$ROOTFS"

      cat >/work/web-pacman.conf <<EOF
[options]
Architecture = aarch64
CheckSpace
ParallelDownloads = 8
DisableSandbox
SigLevel = Optional TrustAll
NoExtract = usr/share/doc/* usr/share/man/* usr/share/gtk-doc/* usr/share/info/* usr/include/*
NoExtract = usr/share/locale/* !usr/share/locale/en_US/* !usr/share/locale/locale.alias
NoExtract = usr/share/qt6/translations/* usr/share/gir-1.0/* usr/lib/cmake/* usr/lib/pkgconfig/*
NoExtract = usr/share/retroarch/assets/xmb/*
NoExtract = usr/share/es-de/themes/modern-es-de/* usr/share/es-de/themes/slate-es-de/*
NoExtract = usr/share/es-de/themes/linear-es-de/* !usr/share/es-de/themes/linear-es-de/system/logos/* !usr/share/es-de/themes/linear-es-de/LICENSE !usr/share/es-de/themes/linear-es-de/CREDITS.md
NoExtract = usr/share/es-de/resources/locale/* !usr/share/es-de/resources/locale/en_US/*
NoExtract = usr/share/libretro/shaders/shaders_slang/bezel/* usr/share/libretro/shaders/shaders_slang/border/* usr/share/libretro/shaders/shaders_slang/reshade/* usr/share/libretro/shaders/shaders_slang/stereoscopic-3d/* usr/share/libretro/shaders/shaders_slang/hdr/* usr/share/libretro/shaders/shaders_slang/vhs/*
NoExtract = usr/share/file/misc/magic.mgc usr/share/hwdata/oui.txt usr/share/kbd/*
NoExtract = usr/lib/libasan.so* usr/lib/libtsan.so* usr/lib/libhwasan.so* usr/lib/liblsan.so* usr/lib/libubsan.so* usr/lib/libgfortran.so* usr/lib/libobjc.so* usr/lib/libPyImath*
NoExtract = usr/lib/qt6/plugins/sqldrivers/* usr/lib/qt6/plugins/printsupport/* usr/lib/qt6/plugins/tls/* usr/lib/qt6/plugins/networkinformation/* usr/lib/qt6/plugins/generic/* usr/lib/libQt6Sql.so* usr/lib/libQt6PrintSupport.so* usr/lib/libQt6Test.so* usr/lib/libQt6Xml.so*
NoExtract = usr/lib/python3.*/idlelib/* usr/lib/python3.*/tkinter/* usr/lib/python3.*/ensurepip/* usr/lib/python3.*/pydoc_data/* usr/lib/python3.*/unittest/* usr/lib/python3.*/test/* usr/lib/python3.*/config-3.*/*
NoExtract = usr/lib/python3.*/site-packages/vapoursynth/* usr/lib/python3.*/site-packages/imath* usr/lib/python3.*/site-packages/OpenEXR*
NoExtract = usr/bin/xgettext usr/bin/rsvg-convert usr/bin/rav1e usr/bin/x264 usr/bin/sqlite3_expert usr/bin/sqldiff usr/bin/showdb usr/bin/index_usage usr/bin/dbhash usr/bin/ld.gold

[core]
Server = https://arm-stable-mirror.omarchy.org/\$arch/\$repo

[extra]
Server = https://arm-stable-mirror.omarchy.org/\$arch/\$repo

[romakase]
SigLevel = Optional TrustAll
Server = file:///src/out/web-repo
EOF

      PKGS=(
        filesystem bash coreutils util-linux procps-ng grep sed findutils gawk
        systemd systemd-sysvcompat dbus-broker-units shadow sudo
        seatd extra/mesa cage
        pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber
        retroarch retroarch-assets-ozone libretro-shaders-slang
        libretro-nestopia libretro-snes9x libretro-mgba libretro-genesis-plus-gx
        ttf-jetbrains-mono python python-yaml
        emulationstation-de romakase-configgen romakase-theme
      )

      echo "==> web-rootfs: pacstrap (${#PKGS[@]} packages)"
      pacstrap -C /work/web-pacman.conf -c -G -M "$ROOTFS" "${PKGS[@]}"

      # Core Romakase launcher
      install -Dm755 /src/overlay-rootfs/usr/local/bin/romakase-configgen "$ROOTFS/usr/local/bin/romakase-configgen"

      # Unkernel browser VM identification
      printf "romakase\n" >"$ROOTFS/usr/lib/kw-distro"
      printf "romakase-web-erofs\n" >"$ROOTFS/usr/lib/kw-image"

      # Locale, hostname, volatile journal
      ln -sf /usr/share/zoneinfo/UTC "$ROOTFS/etc/localtime"
      sed -i "s/^#\(en_US.UTF-8 UTF-8\)/\1/" "$ROOTFS/etc/locale.gen"
      echo "LANG=en_US.UTF-8" >"$ROOTFS/etc/locale.conf"
      echo "romakase" >"$ROOTFS/etc/hostname"
      mkdir -p "$ROOTFS/etc/systemd/journald.conf.d"
      printf "[Journal]\nStorage=volatile\nRuntimeMaxUse=16M\n" >"$ROOTFS/etc/systemd/journald.conf.d/volatile.conf"
      if [[ -f "$ROOTFS/etc/nsswitch.conf" ]]; then
        sed -i -E "s/^(passwd|shadow|gshadow):.*/\1: files/; s/^group:.*/group: files/" "$ROOTFS/etc/nsswitch.conf"
      fi

      # Unkernel services: seatd (VT-less), kwtty, hvc0 autologin, romakase-web
      cat >"$ROOTFS/etc/systemd/system/seatd.service" <<EOF
[Unit]
Description=Seat management daemon (VT-less for unkernel)
ConditionPathExists=/dev/dri/card0
DefaultDependencies=no
After=systemd-udevd.service
Before=romakase-web.service

[Service]
Environment=SEATD_VTBOUND=0
ExecStart=/usr/bin/seatd -g video
Restart=always
RestartSec=1

[Install]
WantedBy=multi-user.target
EOF

      cat >"$ROOTFS/etc/systemd/system/kwtty.service" <<EOF
[Unit]
Description=unkernel kwtty vsock terminal server
After=systemd-udevd.service

[Service]
ExecStart=/usr/bin/kwbox tty serve
Restart=always
RestartSec=1

[Install]
WantedBy=multi-user.target
EOF

      mkdir -p "$ROOTFS/etc/systemd/system/serial-getty@hvc0.service.d"
      cat >"$ROOTFS/etc/systemd/system/serial-getty@hvc0.service.d/autologin.conf" <<EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty -o '\''-p -f -- \\u'\'' --noclear --autologin root - \$TERM
EOF

      cat >"$ROOTFS/usr/local/bin/romakase-web-session" <<'\''SESS'\''
#!/bin/bash
set -u
[ -e /dev/dri/card0 ] || { echo "no GPU here, not starting Romakase"; exit 0; }
pgrep -x cage >/dev/null && exit 0

U=romakase
UID_=$(id -u "$U")

for _ in $(seq 1 100); do
  [ -S /run/seatd.sock ] && break
  sleep 0.05
done

systemctl start --no-block "user@${UID_}.service" 2>/dev/null || true
install -d -m 0700 -o "$U" -g "$U" "/run/user/$UID_"
for _ in $(seq 1 60); do
  [ -S "/run/user/$UID_/bus" ] && break
  sleep 0.05
done

LOG="/var/log/romakase-web.log"
: >"$LOG"
chmod 0644 "$LOG"

BUS_ENV=()
if [ -S "/run/user/$UID_/bus" ]; then
  BUS_ENV=(DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_/bus")
fi

exec runuser -u "$U" -- env -i \
  HOME="/home/$U" \
  USER="$U" \
  LOGNAME="$U" \
  SHELL=/bin/bash \
  PATH="/usr/local/bin:/usr/bin" \
  XDG_RUNTIME_DIR="/run/user/$UID_" \
  XDG_SESSION_TYPE=wayland \
  XDG_SEAT=seat0 \
  LIBSEAT_BACKEND=seatd \
  ROMAKASE_DISPLAY=cage \
  WLR_BACKENDS=drm,libinput \
  WLR_DRM_DEVICES=/dev/dri/card0 \
  WLR_NO_HARDWARE_CURSORS=1 \
  WLR_RENDERER=gles2 \
  SDL_VIDEODRIVER=wayland \
  SDL_AUDIODRIVER=pulseaudio \
  MESA_NO_ERROR=1 \
  EGL_LOG_LEVEL=fatal \
  MESA_GLES_VERSION_OVERRIDE=3.0 \
  LANG=en_US.UTF-8 \
  TERM=xterm-256color \
  "${BUS_ENV[@]}" \
  cage -d -s -- env MESA_GL_VERSION_OVERRIDE=3.3 MESA_GLSL_VERSION_OVERRIDE=330 es-de >>"$LOG" 2>&1
SESS
      chmod 0755 "$ROOTFS/usr/local/bin/romakase-web-session"

      # RetroArch on Arch Linux ARM is built for OpenGL ES, so clear Desktop-GL
      # overrides before execing /usr/bin/retroarch.
      cat >"$ROOTFS/usr/local/bin/retroarch" <<EOF
#!/bin/sh
unset MESA_GL_VERSION_OVERRIDE MESA_GLSL_VERSION_OVERRIDE SDL_RENDER_DRIVER
exec /usr/bin/retroarch "\$@"
EOF
      chmod 0755 "$ROOTFS/usr/local/bin/retroarch"

      cat >"$ROOTFS/etc/systemd/system/romakase-web.service" <<EOF
[Unit]
Description=Romakase console UI on browser tab GPU
ConditionPathExists=/dev/dri/card0
After=seatd.service systemd-udevd.service dbus.socket systemd-logind.service
Wants=seatd.service

[Service]
ExecStart=/usr/local/bin/romakase-web-session
Restart=on-failure
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

      # Configure user, /userdata, preinstalled homebrew ROMs, and ES-DE configs inside chroot
      mount --bind "$ROOTFS" "$ROOTFS"
      arch-chroot "$ROOTFS" /bin/bash -euo pipefail <<'\''CHROOT'\''
locale-gen >/dev/null
if ! id romakase >/dev/null 2>&1; then
  useradd -m -s /bin/bash -U -G wheel,video,input,audio,render,seat romakase
fi
passwd -d romakase
echo "romakase ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/romakase
chmod 0440 /etc/sudoers.d/romakase
mkdir -p /var/lib/systemd/linger
touch /var/lib/systemd/linger/romakase

install -d -o romakase -g romakase \
  /userdata /userdata/{roms,bios,saves,states,screenshots,media,themes,system} \
  /userdata/roms/{nes,snes,gbc,gba,megadrive} \
  /userdata/system/{es-de,es-de/settings,es-de/custom_systems,retroarch}
ln -sfn /userdata/system/es-de /home/romakase/ES-DE
mkdir -p /home/romakase/.config
ln -sfn /userdata/system/retroarch /home/romakase/.config/retroarch
chown -h romakase:romakase /home/romakase/ES-DE /home/romakase/.config /home/romakase/.config/retroarch

install -m 0644 -o romakase -g romakase /usr/share/romakase/es_settings.xml /userdata/system/es-de/settings/es_settings.xml
/usr/local/bin/romakase-configgen --es-systems --output /userdata/system/es-de/custom_systems/es_systems.xml
chown romakase:romakase /userdata/system/es-de/custom_systems/es_systems.xml

cat >/userdata/system/romakase.conf <<CONF
# Romakase Web Demo defaults (tuned for WebGL2 virgl + Web Audio in a browser tab)
global.shader=sharp
global.scaling=fit
global.autosave=false
global.retroarch.video_driver=gl
global.retroarch.video_context_driver=wayland
global.retroarch.input_driver=wayland
global.retroarch.desktop_menu_enable=false
global.retroarch.video_threaded=false
global.retroarch.video_hard_sync=false
global.retroarch.video_vsync=false
global.retroarch.audio_latency=96
global.retroarch.audio_driver=sdl2
global.retroarch.microphone_driver=null
global.retroarch.midi_driver=null
global.retroarch.camera_driver=null
global.retroarch.location_driver=null
CONF
chown romakase:romakase /userdata/system/romakase.conf

# Stub MAME XMLs (4.4 MiB) for fast ES-DE boot
[[ -f /usr/share/es-de/resources/MAME/mamenames.xml ]] && printf "<mamenames/>\n" >/usr/share/es-de/resources/MAME/mamenames.xml
[[ -f /usr/share/es-de/resources/MAME/mamebioses.xml ]] && printf "<mamebioses/>\n" >/usr/share/es-de/resources/MAME/mamebioses.xml
[[ -f /usr/share/es-de/resources/MAME/mamedevices.xml ]] && printf "<mamedevices/>\n" >/usr/share/es-de/resources/MAME/mamedevices.xml

# Verify core binaries have no missing shared libs
for bin in /usr/bin/cage /usr/bin/es-de /usr/bin/retroarch /usr/bin/seatd /usr/bin/pipewire; do
  if ldd "$bin" 2>&1 | grep -q "not found"; then
    echo "ERROR: broken lib in $bin:"
    ldd "$bin" | grep "not found"
    exit 1
  fi
done
CHROOT
      umount "$ROOTFS"

      # Copy the 8 free homebrew ROMs into /userdata/roms (web demo only!)
      for sys in nes snes gbc gba megadrive; do
        if [[ -d "/roms/$sys" ]]; then
          cp -a "/roms/$sys/." "$ROOTFS/userdata/roms/$sys/"
        fi
      done
      chown -R 1000:1000 "$ROOTFS/userdata"

      # Enable browser VM services & mask unused ones
      systemctl --root="$ROOTFS" set-default multi-user.target
      systemctl --root="$ROOTFS" enable seatd.service kwtty.service romakase-web.service
      systemctl --root="$ROOTFS" --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
      for unit in \
        getty@tty1.service systemd-firstboot.service systemd-journal-flush.service \
        systemd-coredump.socket systemd-sysupdate.socket systemd-update-utmp.service \
        systemd-random-seed.service systemd-userdbd.service systemd-userdbd.socket \
        systemd-userdb-load-credentials.service proc-sys-fs-binfmt_misc.mount \
        sys-fs-fuse-connections.mount modprobe@configfs.service modprobe@drm.service \
        modprobe@fuse.service systemd-remount-fs.service user@0.service \
        systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service \
        systemd-resolved.service alsa-restore.service; do
        ln -sf /dev/null "$ROOTFS/etc/systemd/system/$unit"
      done
      : >"$ROOTFS/etc/machine-id"

      # Final trim
      rm -rf "$ROOTFS"/var/cache/pacman/pkg/* "$ROOTFS"/var/lib/pacman/sync/* \
        "$ROOTFS"/var/log/* "$ROOTFS"/tmp/* "$ROOTFS"/root/.cache \
        "$ROOTFS"/usr/share/i18n/* "$ROOTFS"/usr/share/licenses/gcc-libs \
        "$ROOTFS"/usr/bin/{as,ld,ld.bfd,objdump,objcopy,readelf,nm,ar,ranlib,strip,gprof,addr2line,c++filt,elfedit,size,strings} \
        "$ROOTFS"/usr/lib/libbfd-*.so "$ROOTFS"/usr/lib/libopcodes-*.so "$ROOTFS"/usr/lib/libctf*.so*
      find "$ROOTFS/usr/lib" -name "*.a" -delete
      mkdir -p "$ROOTFS"/{proc,sys,dev,run,tmp,data,mnt}

      echo "==> web-rootfs uncompressed size: $(du -sh "$ROOTFS" | cut -f1)"

      # Export boot-ordered Tier 0 (boot.tar) and Tier 1 (cold.tar) for 2-pass EROFS
      python3 - "$ROOTFS" <<'\''PY'\''
import os, subprocess, sys

ROOT = sys.argv[1]
seed_bins = [
    "/usr/lib/systemd/systemd",
    "/usr/lib/systemd/systemd-udevd",
    "/usr/lib/systemd/systemd-journald",
    "/usr/lib/systemd/systemd-logind",
    "/usr/lib/systemd/systemd-tmpfiles",
    "/usr/lib/systemd/systemd-user-sessions",
    "/usr/bin/systemctl",
    "/usr/bin/dbus-broker",
    "/usr/bin/dbus-broker-launch",
    "/usr/bin/seatd",
    "/usr/bin/cage",
    "/usr/bin/es-de",
    "/usr/bin/pipewire",
    "/usr/bin/wireplumber",
    "/usr/bin/bash",
    "/usr/bin/runuser",
    "/usr/bin/agetty",
    "/usr/lib/dri/libdril_dri.so",
    "/usr/lib/libEGL_mesa.so.0",
    "/usr/lib/libGLESv2.so.2",
]

hot_paths = set()
def add_resolved(abs_path):
    cur = abs_path
    seen = set()
    while cur and cur not in seen:
        seen.add(cur)
        rel = cur.lstrip("/")
        if rel:
            hot_paths.add(rel)
        full = os.path.join(ROOT, rel)
        if os.path.islink(full):
            target = os.readlink(full)
            cur = os.path.normpath(target if target.startswith("/") else os.path.join(os.path.dirname(cur), target))
        else:
            break

for b in seed_bins:
    if os.path.lexists(os.path.join(ROOT, b.lstrip("/"))):
        add_resolved(b)
        try:
            out = subprocess.check_output(["chroot", ROOT, "ldd", b], stderr=subprocess.DEVNULL, text=True)
            for line in out.splitlines():
                for tok in line.strip().split():
                    if tok.startswith("/"):
                        add_resolved(tok)
        except Exception:
            pass

HOT_PREFIXES = (
    "bin", "sbin", "lib", "lib64", "etc/", "home/romakase/", "userdata/",
    "usr/local/", "usr/lib/os-release", "usr/lib/kw-",
    "usr/lib/systemd/", "usr/lib/udev/", "usr/lib/tmpfiles.d/", "usr/lib/sysusers.d/",
    "usr/lib/security/", "usr/lib/pam.d/", "usr/lib/dbus-1.0/",
    "usr/lib/dri/", "usr/lib/gbm/", "usr/lib/pipewire-", "usr/lib/spa-", "usr/lib/wireplumber-",
    "usr/share/es-de/", "usr/share/fonts/", "usr/share/romakase/",
    "usr/share/dbus-1/", "usr/share/glvnd/", "usr/share/drirc.d/",
    "usr/share/pipewire/", "usr/share/wireplumber/", "usr/share/xkeyboard-config",
)
SPARSE_EXCLUDE = (
    "usr/lib/libicudata",
    "usr/lib/udev/hwdb",
    "userdata/roms/",
)

boot_files, cold_files = [], []
for dirpath, dirnames, filenames in os.walk(ROOT, followlinks=False):
    dirnames.sort()
    filenames.sort()
    rel_dir = os.path.relpath(dirpath, ROOT)
    if rel_dir in ("proc", "sys", "dev", "run", "tmp", "data", "mnt"):
        dirnames[:] = []
        boot_files.append(rel_dir)
        continue
    if rel_dir != ".":
        boot_files.append(rel_dir)
    for d in list(dirnames):
        full_d = os.path.join(dirpath, d)
        if os.path.islink(full_d):
            rel = d if rel_dir == "." else os.path.join(rel_dir, d)
            boot_files.append(rel)
            dirnames.remove(d)
    for name in filenames:
        rel = name if rel_dir == "." else os.path.join(rel_dir, name)
        if any(rel.startswith(p) for p in SPARSE_EXCLUDE):
            cold_files.append(rel)
        elif rel in hot_paths or any(rel.startswith(p) for p in HOT_PREFIXES):
            boot_files.append(rel)
        else:
            cold_files.append(rel)

with open("/tmp/boot.list", "w") as f:
    f.write("\n".join(boot_files) + "\n")
with open("/tmp/cold.list", "w") as f:
    f.write("\n".join(cold_files) + "\n")
print(f"==> web-rootfs tier split: boot={len(boot_files)} entries, cold={len(cold_files)} entries")
PY

      tar -C "$ROOTFS" --no-recursion --numeric-owner -cf /erofs-out/boot.tar -T /tmp/boot.list
      tar -C "$ROOTFS" --no-recursion --numeric-owner -cf /erofs-out/cold.tar -T /tmp/cold.list
      chown "$HOST_UID:$HOST_GID" /erofs-out/boot.tar /erofs-out/cold.tar
      ls -lh /erofs-out/boot.tar /erofs-out/cold.tar
    '
}

stage_pack() {
  log "packing boot-ordered zstd EROFS + <=45 MiB chunks"
  node "$ROOT/scripts/pack-web-erofs.mjs"
}

for s in "${STAGES[@]}"; do
  "stage_$s"
done
