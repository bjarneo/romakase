# shellcheck shell=bash
#
# The parts that the disk image and the installer ISO have in common.
# build-image.sh and build-iso.sh read this file.
# shellcheck disable=SC2034 # the other scripts use the sizes

ESP_MIB=1536
ESP_START_MIB=1

# Write the boot loader and its entries to a folder.
stage_esp() { # folder, systemd-boot binary
  local options="quiet loglevel=3 rd.udev.log_level=3 systemd.show_status=auto systemd.gpt_auto=0 nowatchdog"
  mkdir -p "$1/EFI/BOOT" "$1/EFI/systemd" "$1/loader/entries"
  cp "$2" "$1/EFI/BOOT/BOOTX64.EFI"
  cp "$2" "$1/EFI/systemd/systemd-bootx64.efi"

  cat >"$1/loader/loader.conf" <<END
default romakase.conf
timeout 0
console-mode keep
END
  cat >"$1/loader/entries/romakase.conf" <<END
title   Romakase
sort-key 10
linux   /vmlinuz-linux
initrd  /initramfs-romakase.img
options $options
END
  # Until the first update there is no .prev set: Recovery boots the current
  # set without the saved overlay (the initramfs falls back to romakase.sfs).
  # romakase-update rewrites this entry to point at the .prev artifacts.
  cat >"$1/loader/entries/romakase-recovery.conf" <<END
title   Romakase (Recovery)
sort-key 20
linux   /vmlinuz-linux
initrd  /initramfs-romakase.img
options $options romakase.prev=1 romakase.nooverlay=1
END
}

# Print the user and the group of the player, as uid:gid.
share_owner() { # passwd file
  awk -F: '$1 == "romakase" { print $3 ":" $4 }' "$1"
}

# Create the folders of an empty SHARE partition.
stage_share() { # folder, uid:gid
  local user="${2%:*}" group="${2#*:}"
  install -d -o "$user" -g "$group" "$1" \
    "$1"/{roms,bios,saves,states,screenshots,media,system} \
    "$1"/system/core-options
  # Bind-mount sources for /etc and user SSH state must exist before fstab mounts run.
  install -d -m 0700 -o 0 -g 0 "$1"/system/{nm-connections,bluetooth,ssh}
  install -d -m 0700 -o "$user" -g "$group" "$1"/system/ssh-user
}
