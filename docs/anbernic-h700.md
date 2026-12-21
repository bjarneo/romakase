# Anbernic Allwinner H700

Romakase includes an ARM64 (`aarch64`) build pipeline for Anbernic handhelds that use the Allwinner H700 SoC.

## Supported models

Each model uses a specific device tree blob in `config/h700/boards.tsv`.

| Board ID | Model | Screen | DTB file |
|---|---|---|---|
| `rg35xx-plus` | Anbernic RG35XX Plus | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-plus.dtb` |
| `rg35xx-plus-rev6` | Anbernic RG35XX Plus rev6 panel | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-plus-rev6-panel.dtb` |
| `rg35xx-h` | Anbernic RG35XX H | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-h.dtb` |
| `rg35xx-h-rev6` | Anbernic RG35XX H rev6 panel | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-h-rev6-panel.dtb` |
| `rg35xx-sp` | Anbernic RG35XX SP | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-sp.dtb` |
| `rg35xx-sp-v2` | Anbernic RG35XX SP v2 panel | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-sp-v2-panel.dtb` |
| `rg35xx-2024` | Anbernic RG35XX 2024 | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-2024.dtb` |
| `rg35xx-2024-rev6` | Anbernic RG35XX 2024 rev6 panel | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-2024-rev6-panel.dtb` |
| `rg35xx-pro` | Anbernic RG35XX Pro | 4:3, 640x480 | `sun50i-h700-anbernic-rg35xx-pro.dtb` |
| `rg40xx-h` | Anbernic RG40XX H | 4:3, 640x480 | `sun50i-h700-anbernic-rg40xx-h.dtb` |
| `rg40xx-v` | Anbernic RG40XX V | 4:3, 640x480 | `sun50i-h700-anbernic-rg40xx-v.dtb` |
| `rg28xx` | Anbernic RG28XX | 4:3, 640x480 | `sun50i-h700-anbernic-rg28xx.dtb` |
| `rg34xx` | Anbernic RG34XX | 3:2, 720x480 | `sun50i-h700-anbernic-rg34xx.dtb` |
| `rg34xx-sp` | Anbernic RG34XX SP | 3:2, 720x480 | `sun50i-h700-anbernic-rg34xx-sp.dtb` |
| `rgcubexx` | Anbernic RG CubeXX | 1:1, 720x720 | `sun50i-h700-anbernic-rgcubexx.dtb` |

## Build the SD card image

You need Docker or Podman with `linux/arm64` emulation enabled on x86_64 hosts, or a native `aarch64` Linux host.

1. Run the build script with your board ID:

```sh
H700_BOARD=rg35xx-h ./scripts/build-h700.sh
```

2. To use a custom patched H700 kernel such as a ROCKNIX mainline-track kernel with DE33 panel and rev6/v2 DTB support, pass `H700_KERNEL_DIR`:

```sh
H700_BOARD=rg40xx-h H700_KERNEL_DIR=/path/to/h700-kernel ./scripts/build-h700.sh
```

`H700_KERNEL_DIR` expects `Image`, `dtbs/*.dtb`, `lib/modules/<kver>/`, and optional `lib/firmware/`. When `lib/firmware/panels/*.panel` or `lib/firmware/rtw88/rtw8821c_fw.bin` are present, `scripts/build-h700.sh` bundles them into `initramfs-romakase.img` so built-in display and Wi-Fi drivers load firmware on first probe.

3. To reuse an existing `u-boot-sunxi-with-spl.bin`, pass `UBOOT_BIN`:

```sh
UBOOT_BIN=/path/to/u-boot-sunxi-with-spl.bin ./scripts/build-h700.sh
```

The build writes these outputs:

- `out/h700/u-boot-sunxi-with-spl.bin`
- `out/h700/romakase-h700.sfs`
- `out/h700/romakase-h700.img`
- `out/h700/romakase-h700.img.zst`
- `out/h700/update/`

## Flash and select your board DTB

1. Decompress and write the image to your TF1 microSD card:

```sh
zstd -d out/h700/romakase-h700.img.zst
sudo dd if=out/h700/romakase-h700.img of=/dev/sdX bs=4M conv=fsync status=progress
```

2. To change the active board DTB before or after flashing, run `scripts/select-h700-board.sh`:

```sh
./scripts/select-h700-board.sh --list
./scripts/select-h700-board.sh rg35xx-h /run/media/$USER/ROMAKASE
```

You can also patch `dtb.img` directly inside the `.img` file without mounting it:

```sh
./scripts/select-h700-board.sh rg35xx-sp out/h700/romakase-h700.img
```

If the screen displays garbage on an RG35XX model, power off the unit by holding Power for 10 seconds, switch to the `rev6` or `v2` panel DTB, and boot again.

## Disk layout

Allwinner BROM loads U-Boot SPL from offset 8 KiB on the microSD card. GPT partition entries occupy that region, so the H700 image uses an MBR partition table instead of GPT.

| Region | Label | Size | Format | Contents |
|---|---|---|---|---|
| 0 to 4 MiB | unpartitioned | 4 MiB | raw | MBR at LBA 0 and `u-boot-sunxi-with-spl.bin` at 8 KiB |
| Partition 1 | `ROMAKASE` | 2048 MiB | FAT32 | `extlinux/extlinux.conf`, `Image`, `initramfs-romakase.img`, `dtb.img`, `dtbs/`, `romakase.sfs` |
| Partition 2 | `SHARE` | 512 MiB, grows on first boot | ext4 | `/userdata` |

## Performance defaults

`overlay-h700/etc/profile.d/romakase-h700.sh` sets `ROMAKASE_HANDHELD=1` and `ROMAKASE_RA_VIDEO_DRIVER=gl`. These defaults prevent frame drops and audio crackles on the 2-core Mali-G31 GPU and quad-core Cortex-A53 CPU.

| Setting | H700 default | Reason |
|---|---|---|
| `video_driver` | `gl` | Arch Linux ARM builds RetroArch with OpenGL ES `gl` instead of `glcore`. |
| `shader` | `sharp` | Multi-tap CRT shaders overload Mali-G31 on 16-bit systems such as SNES. |
| `video_hard_sync` | `false` | `glFinish` every frame stalls the Panfrost tile-based GPU pipeline. |
| `video_threaded` | `true` | Offloads frame presentation to another Cortex-A53 core. |
| `audio_latency` | `64` | Prevents audio crackles under Wayland when frame times vary. |
| CPU governor | `performance` | `romakase-h700-hwinit` locks CPU clocks high to avoid frame-pacing stutter. |
| `MESA_EXTENSION_OVERRIDE` | disables `*_copy_image` | Avoids slow synchronous CPU untiling fallbacks on Mali-G31 Panfrost. |

When `video_driver` is `gl`, `romakase-configgen` loads GLSL shader presets from `/usr/share/libretro/shaders` instead of Slang presets. The H700 image ships `crt/crt-easymode.glslp` and `handheld/lcd3x.glslp` from `libretro-shaders-glsl`.

User settings in the `START` menu or `/userdata/system/romakase.conf` override the handheld defaults. To enable a shader on one system or change threaded video, edit `/userdata/system/romakase.conf`:

```ini
gba.shader=lcd
snes.retroarch.video_threaded=false
```

## Controls on H700

Anbernic H700 handhelds use Nintendo face labels: East is `A`, South is `B`, North is `X`, and West is `Y`.

- `overlay-h700/etc/profile.d/romakase-h700.sh` exports `SDL_GAMECONTROLLERCONFIG` for `H700 Gamepad` using standard positional SDL mapping so in-game buttons match the printed labels on Nintendo and Sega systems.
- `ROMAKASE_SWAP_AB=1` swaps the face buttons inside `romakase-ui` only, so physical `A` confirms, `B` goes back, `X` opens live game search, and `Y` toggles favorites.
- In game search, type with the on-screen keyboard, press `X` to delete, `Y` or `Up` from the top key row to jump to results, `SELECT` to switch between one system and all systems, and `A` on a result to launch the game.
- Both `START` and the dedicated `M` menu button open and close the settings overlay in `romakase-ui`.
- In RetroArch cores, hold `SELECT` and press `START` to quit, `B` for the RetroArch menu, `R1` to save state, and `L1` to load state.
- In `chicken.love`, press `START` or `L1` to pause, and hold `SELECT + START` or `M + START` to quit back to `romakase-ui`.

## Hardware notes

- **Display and compositor:** The Mali-G31 MP2 GPU uses Mesa Panfrost with OpenGL ES 3.1. Romakase runs `romakase-ui` natively on OpenGL ES 3.0 under `cage` and configures RetroArch to use the `gl` OpenGL ES driver.
- **Gamepad driver:** `overlay-h700/etc/modules-load.d/romakase-h700.conf` loads `rocknix-singleadc-joypad` at boot when present in the custom kernel.
- **Audio:** `romakase-h700-hwinit.service` unmutes the Allwinner H616 `sun4i-codec` mixer at boot, setting `DAC` and `Line Out` to 100% and turning `Speaker` on.
- **Volume keys:** `romakase-h700-keys.service` maps hardware Volume Up and Volume Down buttons to PipeWire volume.
- **Wi-Fi:** `romakase-h700-hwinit.service` rebinds unbound RTL8821CS SDIO devices to `rtw88_8821cs` when the initial probe fails on boot.
- **Kernel panels:** Stock Arch Linux ARM `linux-aarch64` includes upstream H700 DTBs for RG35XX models. Full LCD panel output on models or panel revisions that need out-of-tree Allwinner DE33 or MIPI DPI patches requires passing a patched H700 kernel through `H700_KERNEL_DIR`.
- **Updates:** `romakase-update` detects `extlinux/extlinux.conf` and updates `Image`, `initramfs-romakase.img`, and `romakase.sfs` as one set.
