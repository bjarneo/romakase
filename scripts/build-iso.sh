#!/usr/bin/env bash
#
# Build the installer ISO from the update bundle in out/update:
#
#   out/romakase-installer-x86_64.iso          write this file to a USB stick
#   out/romakase-installer-x86_64.iso.sha256
#
# Partition 1  ROMAKASE_INSTALL  ISO 9660  the system that the installer copies
# Partition 2  (ESP)             FAT32     the kernel and the installer, as one EFI file
#
# The computer starts the EFI file, and the installer (installer/) runs from its
# initramfs. The kernel and the drivers come from romakase.sfs, so the installer
# supports the same drives as the installed system.
#
# Usage: sudo ./scripts/build-iso.sh
#
# Environment:
#   ROMAKASE_WORK   scratch directory (default: <repo>/work)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${ROMAKASE_WORK:-$ROOT/work}"
OUT="$ROOT/out"
BUNDLE="$OUT/update"
ISO="$OUT/romakase-installer-x86_64.iso"
STUB=/usr/lib/systemd/boot/efi/linuxx64.efi.stub
# shellcheck source=scripts/image-parts.sh
source "$ROOT/scripts/image-parts.sh"

log() { printf '\033[1;35m==> build-iso:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> build-iso:\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "must run as root (keeps the file owners of SHARE)"
for cmd in unsquashfs mkinitcpio xorriso mkfs.fat mcopy mmd xxh128sum efibootmgr g++; do
  command -v "$cmd" >/dev/null || die "$cmd not found"
done
[[ -f "$STUB" ]] || die "no systemd-stub at $STUB"
(cd "$BUNDLE" 2>/dev/null && sha256sum --quiet -c SHA256SUMS) ||
  die "no complete update bundle in out/update; run ./scripts/build-image.sh first"

mkdir -p "$WORK"
STAGE="$(mktemp -d "$WORK/iso.XXXXXX")"
trap 'rm -rf "$STAGE" "$ISO.part"' EXIT
export MTOOLS_SKIP_CHECK=1

# --- Installer -------------------------------------------------------------------

log "compiling romakase-installer"
# shellcheck disable=SC2016 # the inner shell expands the names
printf '%s\0' "$ROOT"/installer/*.cpp | xargs -0 -P 4 -I{} sh -c '
  g++ -std=c++20 -O2 -Wall -Wextra -Wpedantic -I"$1" -c "$2" -o "$3/$(basename "$2").o"' \
  sh "$ROOT/packages/romakase-ui/app" {} "$STAGE"
g++ -s "$STAGE"/*.o -lwebp -o "$STAGE/romakase-installer"

log "reading the drivers from romakase.sfs"
unsquashfs -quiet -no-progress -dest "$STAGE/root" "$BUNDLE/romakase.sfs" \
  usr/lib/modules usr/lib/systemd/boot/efi etc/passwd etc/os-release >/dev/null
ln -s usr/lib "$STAGE/root/lib" # mkinitcpio reads /lib/modules
KVER="$(ls "$STAGE/root/usr/lib/modules")"
[[ -d "$STAGE/root/usr/lib/modules/$KVER" ]] || die "romakase.sfs has more than one kernel"

log "building the EFI file (kernel $KVER)"
echo "quiet loglevel=3 rd.udev.log_level=3 nowatchdog" >"$STAGE/cmdline"
ROMAKASE_INSTALLER="$STAGE/romakase-installer" \
  ROMAKASE_PICTURE="$ROOT/packages/romakase-theme/art/scenes/sushi-bar.webp" \
  mkinitcpio -n -c "$ROOT/installer/mkinitcpio.conf" -D "$ROOT/installer/initcpio" -D /usr/lib/initcpio \
  -r "$STAGE/root" -k "$KVER" --kernelimage "$BUNDLE/vmlinuz-linux" --cmdline "$STAGE/cmdline" \
  --osrelease "$STAGE/root/etc/os-release" --uefistub "$STUB" -U "$STAGE/BOOTX64.EFI" >"$STAGE/mkinitcpio.log" ||
  { cat "$STAGE/mkinitcpio.log" >&2; die "mkinitcpio failed"; }
[[ -s "$STAGE/BOOTX64.EFI" ]] || die "mkinitcpio wrote no EFI file"

efi_mib=$(($(stat -c %s "$STAGE/BOOTX64.EFI") / 1048576))
mkfs.fat -F 32 -n ROMAKASE_EF -C "$STAGE/efi.img" $(((efi_mib + 36) * 1024)) >/dev/null
mmd -i "$STAGE/efi.img" ::/EFI ::/EFI/BOOT
mcopy -i "$STAGE/efi.img" "$STAGE/BOOTX64.EFI" ::/EFI/BOOT/BOOTX64.EFI

# --- The system to install ---------------------------------------------------------

log "adding the system"
PAYLOAD="$STAGE/iso/romakase"
stage_esp "$PAYLOAD/esp" "$STAGE/root/usr/lib/systemd/boot/efi/systemd-bootx64.efi"
for f in vmlinuz-linux initramfs-romakase.img romakase-release romakase.sfs; do
  ln "$BUNDLE/$f" "$PAYLOAD/esp/$f" 2>/dev/null || cp "$BUNDLE/$f" "$PAYLOAD/esp/$f"
done

owner="$(share_owner "$STAGE/root/etc/passwd")"
[[ -n "$owner" ]] || die "user romakase missing from romakase.sfs"
stage_share "$STAGE/share" "$owner"
tar -C "$STAGE/share" --numeric-owner -cf "$PAYLOAD/share.tar" .
echo "$owner" >"$PAYLOAD/share-owner"

# SHARE has no size, so sfdisk extends it to the end of the drive.
cat >"$PAYLOAD/layout.sfdisk" <<EOF_LAYOUT
label: gpt
start=${ESP_START_MIB}MiB, size=${ESP_MIB}MiB, type=uefi, name="ROMAKASE"
type=linux, name="SHARE"
EOF_LAYOUT

# The installer reads each file of this list before it erases a drive.
(cd "$PAYLOAD" && find esp -type f -print0 | sort -z | xargs -0 xxh128sum) >"$PAYLOAD/files"

# --- ISO ---------------------------------------------------------------------------

log "writing $(basename "$ISO")"
xorriso -report_about WARNING -as mkisofs -o "$ISO.part" -V ROMAKASE_INSTALL -iso-level 3 -rational-rock \
  -partition_offset 16 \
  -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B "$STAGE/efi.img" -appended_part_as_gpt \
  -e --interval:appended_partition_2:all:: -no-emul-boot \
  "$STAGE/iso"
mv "$ISO.part" "$ISO"
(cd "$OUT" && sha256sum "$(basename "$ISO")" >"$(basename "$ISO").sha256")
chmod 0644 "$ISO" "$ISO.sha256"
log "done: $(du -h --apparent-size "$ISO" | cut -f1) $ISO (EFI file: $efi_mib MiB)"
