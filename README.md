<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="packages/romakase-theme/branding/romakase-logo.svg">
    <img alt="Romakase" src="packages/romakase-theme/branding/romakase-logo-dark-ink.svg" width="560">
  </picture>
</p>

<p align="center"><b>An immutable, console-style retro gaming OS built from Arch Linux.</b></p>

Romakase boots a UEFI x86_64 machine straight into
[ES-DE](https://es-de.org) under [gamescope](https://github.com/ValveSoftware/gamescope).
There is no desktop, no display manager and no setup wizard. It borrows
[KNULLI](https://knulli.org)'s appliance architecture: a read-only SquashFS
root, a RAM overlay on top, one persistent `SHARE` partition, and emulator
configs generated at launch. It also takes [Omarchy](https://omarchy.org)'s
*omakase* attitude: one carefully chosen set of defaults for shaders,
scaling, hotkeys and theme, all of which you can override.

## How it works

```
UEFI ─▶ systemd-boot ─▶ vmlinuz-linux + initramfs-romakase.img
                               │  romakase hook (busybox ash):
                               │   mount ROMAKASE (FAT32, ro)
                               │   romakase.sfs ──loop──▶ lower (squashfs, ro)
                               │   tmpfs ──▶ upper/work  (+ overlay.tar.zst)
                               ▼
                        / = overlay(lower, upper)
                               │
   systemd ─▶ /userdata (SHARE, ext4) + binds for NetworkManager/bluetooth/ssh
           ─▶ getty@tty1 autologin romakase ─▶ romakase-session
                                                 └▶ gamescope -f -- es-de
                                                     └▶ romakase-configgen ─▶ retroarch
```

* **Immutable root.** `/` is `romakase.sfs` (zstd SquashFS) with a tmpfs
  OverlayFS on top. Anything written outside `/userdata` disappears on
  reboot unless you persist it with `romakase-save-overlay`.
* **Paired boot artifacts.** `vmlinuz-linux`, `initramfs-romakase.img` and
  `romakase.sfs` are always built, installed and rotated as one set. The
  previous set is kept as `*.prev`, and the **Romakase (Recovery)** boot
  entry starts it.
* **Your data lives on SHARE.** ROMs, BIOS files, saves, states, scraped
  media, Wi-Fi profiles, Bluetooth pairings and SSH host keys all sit on the
  ext4 `SHARE` partition, mounted at `/userdata`. On first boot SHARE grows to
  fill the disk.
* **Configs generated at launch.** ES-DE starts every game through
  `romakase-configgen`. It merges the omakase defaults with your overrides,
  writes `/tmp/retroarch-romakase.cfg` and `exec`s RetroArch with the right
  core and shader.

### Disk layout

| Partition | Size / format | Role |
|---|---|---|
| 1 `ROMAKASE` | 4096 MiB FAT32 (ESP) | `EFI/BOOT/BOOTX64.EFI` (systemd-boot), `vmlinuz-linux`, `initramfs-romakase.img`, `romakase.sfs`, their `.prev` backups, optional `overlay.tar.zst` |
| root `/` | SquashFS (zstd) + tmpfs OverlayFS | lower layer read from `/run/romakase/boot/romakase.sfs` |
| 2 `SHARE` | 512 MiB ext4, grown on first boot | mounted at `/userdata` |

## Repository

```
config/          pacman.conf (pinned Arch Linux Archive snapshot), packages.list, defaults.yml
packages/        local PKGBUILDs built into out/repo:
                   emulationstation-de, freeimage (AUR deps), romakase-configgen, romakase-theme
overlay-rootfs/  files copied verbatim into the rootfs (initcpio hook, units, scripts, …)
scripts/         build-repo.sh, build-rootfs.sh, build-image.sh,
                 build-in-container.sh, run-qemu.sh, make-branding.py
out/             build output (git-ignored)
```

## Building

The output is `out/romakase-x86_64.img.zst`, a raw GPT disk image you can flash. Every
package comes from the Arch Linux Archive snapshot pinned in
`config/pacman.conf`, so a rebuild resolves the same package versions. To
move to a newer snapshot, change the date in all three `Server =` lines.

### Option A: inside a container (any Linux host, no host sudo)

```sh
./scripts/build-in-container.sh            # repo + rootfs + image
./scripts/build-in-container.sh image      # just one stage (repo | rootfs | image)
```

This runs the pipeline in a privileged `archlinux:base-devel` container (Docker or
Podman) whose own pacman is pinned to the same snapshot. Packages are cached
in the `romakase-pacman-cache` volume and intermediate files in
`romakase-work`. With a warm cache a full build takes about 15 minutes.

### Option B: on an Arch host

```sh
sudo pacman -S --needed arch-install-scripts squashfs-tools dosfstools mtools \
  e2fsprogs util-linux parted gptfdisk zstd qemu-desktop edk2-ovmf base-devel

./scripts/build-repo.sh          # as a normal user: makepkg + repo-add → out/repo
sudo ./scripts/build-rootfs.sh   # pacstrap, overlay-rootfs, user/services, mkinitcpio
sudo ./scripts/build-image.sh    # mksquashfs, ESP + SHARE, GPT image, zstd
```

`build-image.sh` doesn't need loop devices. It fills the FAT ESP with
`mtools`, builds SHARE with `mkfs.ext4 -d` and lays out the GPT with `sfdisk`,
so it also works inside containers. It writes:

* `out/romakase-x86_64.img` and `.img.zst`: the disk image
* `out/romakase.sfs`: the root filesystem
* `out/update/`: an update bundle (kernel, initramfs, sfs, `romakase-release`, `SHA256SUMS`)

Tunables: `SFS_LEVEL` (default 15), `IMG_LEVEL` (default 12), `NO_ZST=1`,
`FORCE=1` (rebuild every local package).

## Testing in QEMU

```sh
./scripts/run-qemu.sh                 # GUI window (virtio-vga-gl), as in the spec
./scripts/run-qemu.sh --headless      # VNC 127.0.0.1:5900, serial console on stdio
./scripts/run-qemu.sh --grow 16G      # enlarge the image to watch SHARE expand on first boot
```

If the host has no `qemu-system-x86_64`, the script runs QEMU headless in a
container. SSH is forwarded to port 2222 (`ssh -p 2222 romakase@127.0.0.1`).
The spec's command line also works:

```sh
cp /usr/share/edk2/x64/OVMF_VARS.4m.fd work/OVMF_VARS.fd
qemu-system-x86_64 -enable-kvm -m 4G -smp 4 -cpu host \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file=work/OVMF_VARS.fd \
  -drive format=raw,file=out/romakase-x86_64.img \
  -device virtio-vga-gl -display gtk,gl=on \
  -audiodev pipewire,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0
```

> **gamescope in VMs.** gamescope needs a Vulkan GPU that can scan out to
> KMS, and QEMU can't provide one. With virgl there is no Vulkan device;
> lavapipe isn't a valid device for gamescope; and Venus aborts on its
> first scan-out (`Cannot import FB to DRM`). `romakase-session` detects
> that gamescope died at startup and runs ES-DE under
> [cage](https://github.com/cage-kiosk/cage), a minimal kiosk Wayland
> compositor, for the rest of that boot. RetroArch then uses `glcore`
> instead of `vulkan`. On real Intel/AMD hardware gamescope runs as normal.
> You can force the fallback with `system.gamescope=0`.

## Flashing

```sh
zstdcat out/romakase-x86_64.img.zst | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```

On first boot SHARE grows to fill the disk (`romakase-firstboot-grow`) and
`/userdata` is populated. Copy games into `/userdata/roms/<system>/` over SMB
(`\\romakase\share`, guest access) or SSH.

**Default login:** `romakase` / `romakase`. The account has sudo, and SSH and
Samba are on by default. To change the password, run `passwd`, then
`romakase-save-overlay`.

## /userdata

```
roms/<system>/        games, one folder per system (created from defaults.yml)
bios/                 BIOS / firmware (never part of the image)
saves/ states/        battery saves and save states, per system
screenshots/ media/   screenshots, ES-DE scraped artwork and videos
themes/               extra ES-DE themes
system/romakase.conf  your settings
system/es-de/         ES-DE settings, gamelists, custom systems (~/ES-DE links here)
system/retroarch/     RetroArch config and remaps (~/.config/retroarch links here)
system/{nm-connections,bluetooth,ssh}   bound over /etc and /var/lib
```

## Configuration

`romakase-configgen` resolves every setting in three layers, and the last one
wins:

1. `global:` in `/usr/share/romakase/defaults.yml` (from [`config/defaults.yml`](config/defaults.yml))
2. `systems.<name>:` in the same file
3. `/userdata/system/romakase.conf`: first `global.<key>`, then `<system>.<key>`, then `<system>["<rom file>"].<key>`

```ini
global.shader=crt            # crt | lcd | sharp | /path/to/preset.slangp
gba.shader=sharp
snes["Chrono Trigger.sfc"].runahead=1
global.retroarch.video_frame_delay_auto=true   # any raw RetroArch option
system.gamescope=auto        # 0 = always use the cage fallback
wifi.enabled=1
wifi.ssid=MyNetwork
wifi.key=secret
```

| Shader | Preset |
|---|---|
| `crt` | `shaders_slang/crt/crt-easymode.slangp` (NES, SNES, Mega Drive, PC Engine, …) |
| `lcd` | `shaders_slang/handheld/lcd3x.slangp` (GB, GBC, GBA, Game Gear) |
| `sharp` | none (raw pixels with integer scaling; N64, PSX) |

The other keys are `scaling` (integer/fit/stretch), `aspect`, `smooth`,
`runahead`, `rewind`, `autosave`, `show_fps`, `core` and `hotkeys.*`. The
template copied to `/userdata/system/romakase.conf` documents all of them.

Shipped cores: nestopia, snes9x, mgba, genesis_plus_gx, mupen64plus_next,
mednafen_pce_fast and mednafen_psx_hw.

### Hotkeys

Hold **Select**, then press:

| | |
|---|---|
| Start | quit to ES-DE |
| A (south) | RetroArch menu |
| R1 / L1 | save / load state |
| D-pad ↑ / ↓ | state slot |
| D-pad → / ← | fast-forward / rewind |
| Y (north) | screenshot |
| X (west) | pause |

## Persistence, updates and recovery

```sh
romakase-save-overlay             # persist the current RAM overlay → ROMAKASE/overlay.tar.zst
romakase-save-overlay --discard   # drop it (next boot is pristine)

romakase-update /path/to/update   # or https://host/update/: the out/update bundle
romakase-update --status
romakase-update --rollback        # swap current and .prev sets
```

`romakase-update` verifies `SHA256SUMS`, copies the new set to ROMAKASE
as `*.new`, checks the copies again and only then rotates
`current → .prev` and `.new → current` for all three files together. A saved
overlay belongs to the old root, so it moves to `overlay.tar.zst.prev`.

The **Romakase (Recovery)** boot entry adds
`romakase.prev=1 romakase.nooverlay=1`. It boots the previous set (or the
current one if no `.prev` exists yet) and ignores the saved overlay. Choose it
in the boot menu, or over SSH run
`sudo bootctl set-oneshot romakase-recovery.conf && sudo systemctl reboot`.

## Branding

The logo and app icon are pixel art: a maki roll whose filling is a D-pad,
plus a `ROM`+`AKASE` wordmark in salmon and rice. The sources are SVG, and
`scripts/make-branding.py` regenerates the PNGs in
`packages/romakase-theme/branding/`. The `romakase-theme` package installs
them as hicolor icons and ships the `romakase-es-de` ES-DE theme. The
palette is ink `#0e0e11`, rice `#f3efe4` and salmon `#ff6a4d`.

<p align="center"><img alt="Romakase icon" src="packages/romakase-theme/branding/romakase-icon-256.png" width="128"></p>
