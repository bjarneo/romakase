#!/usr/bin/env bash
#
# Test romakase-card, which mounts the second microSD card of a handheld. The
# test uses files as cards.
#
# Usage: ./scripts/test-card.sh
#
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/test-lib.sh"

pacman -Sy --noconfirm --needed dosfstools exfatprogs e2fsprogs >/dev/null 2>&1

CARD=/mnt/card
useradd -m romakase
mkdir -p /run/romakase/boot /userdata
# Docker does not add the devices of new partitions to /dev.
mount -t devtmpfs devtmpfs /dev
touch /tmp/out

disks=()
cleanup() {
  umount "$CARD" /run/romakase/boot /userdata 2>/dev/null || true
  for disk in "${disks[@]}"; do losetup -d "/dev/$disk" 2>/dev/null || true; done
}
trap cleanup EXIT

# Makes a card and puts its name in `disk`. Each argument is the size of a partition.
new_card() {
  local file size
  file="$(mktemp /card.XXXX)"
  truncate -s 200M "$file"
  if (($#)); then
    { echo "label: dos"; for size in "$@"; do echo ",$size"; done; } | sfdisk -q "$file"
  fi
  disk="$(basename "$(losetup -f -P --show "$file")")"
  disks+=("$disk")
}
card() { # name, pass | fail, text, mount | unmount
  check "$1" "$2" "$3" bash /src/overlay-h700/usr/local/bin/romakase-card "$4" "$disk"
}
holds() { # name, command...
  local name="$1"
  shift
  if "$@" >/tmp/out 2>&1; then ok "$name"; else bad "$name"; fi
}
absent() { ! mountpoint -q "$CARD"; }
player() { runuser -u romakase -- "$@"; }

new_card 60M
mkfs.fat -F 32 -n ROMAKASE "/dev/${disk}p1" >/dev/null
mount "/dev/${disk}p1" /run/romakase/boot
card "the system card is not a card for games" pass "" mount
holds "the system card does not mount" absent

new_card 100M 60M
mkfs.fat -F 32 "/dev/${disk}p1" >/dev/null
mkfs.fat -F 32 "/dev/${disk}p2" >/dev/null
mount "/dev/${disk}p2" "$CARD" --mkdir && mkdir -p "$CARD/roms/snes" && echo game >"$CARD/roms/snes/a.sfc" && umount "$CARD"
card "mount the partition with the folder roms" pass "/dev/${disk}p2 (vfat) is at $CARD" mount
same "the card has the game" "$CARD/roms/snes/a.sfc" game
holds "the player can write to the card" player touch "$CARD/roms/snes/b.sfc"
holds "programs of the card do not get more rights" findmnt -no OPTIONS -O nosuid,nodev "$CARD"
first="$disk"
new_card 60M
mkfs.fat -F 32 "/dev/${disk}p1" >/dev/null
card "a third card stays unused" pass "another card is in use" mount
card "the end of the third card keeps the second card" pass "" unmount
holds "the second card is still there" test -f "$CARD/roms/snes/a.sfc"
disk="$first"
card "unmount the card" pass "" unmount
holds "the card is gone" absent

new_card 40M 120M
mkfs.fat -F 32 "/dev/${disk}p1" >/dev/null
mkfs.ext4 -q "/dev/${disk}p2"
card "a card without games uses its largest partition" pass "/dev/${disk}p2 (ext4) is at $CARD" mount
holds "the player can write to the new folder" player mkdir "$CARD/roms/snes"
card "unmount the ext4 card" pass "" unmount

new_card
mkfs.fat -F 32 -I "/dev/$disk" >/dev/null
card "a card without partitions" pass "/dev/$disk (vfat) is at $CARD" mount
card "unmount the card without partitions" pass "" unmount
holds "the card without partitions is gone" absent

new_card 100M
card "a card without a filesystem changes nothing" pass "has no filesystem for games" mount
holds "the empty card does not mount" absent

if grep -qw exfat /proc/filesystems || modprobe exfat 2>/dev/null; then
  new_card 100M
  mkfs.exfat "/dev/${disk}p1" >/dev/null
  card "a new exFAT card" pass "(exfat) is at $CARD" mount
  holds "the player can write to the exFAT card" player mkdir "$CARD/roms/psx"
  losetup -d "/dev/$disk"
  card "a card that the player removed" pass "" unmount
  holds "the removed card is gone" absent

  new_card 100M
  mkfs.exfat "/dev/${disk}p1" >/dev/null
  blockdev --setro "/dev/${disk}p1"
  mkdir -p "$CARD"
  card "a card with a write lock" pass "(exfat) is at $CARD" mount
  holds "the card with a write lock is read-only" findmnt -no OPTIONS -O ro "$CARD"
  card "unmount the card with a write lock" pass "" unmount
else
  echo "SKIP  this kernel has no exFAT"
fi

check "a wrong name is not a path" fail "Usage" bash /src/overlay-h700/usr/local/bin/romakase-card mount ../sda

finish
