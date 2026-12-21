#!/usr/bin/env bash
#
# Build the Romakase root filesystem in $ROMAKASE_WORK/rootfs:
# pacstrap from the pinned snapshot + local [romakase] repo, copy
# overlay-rootfs/, configure the user and services, build the initramfs.
#
# Usage: sudo ./scripts/build-rootfs.sh
#
# Environment:
#   ROMAKASE_WORK     scratch directory (default: <repo>/work)
#   ROMAKASE_VERSION  version string (default: date + git revision)
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${ROMAKASE_WORK:-$ROOT/work}"
ROOTFS="$WORK/rootfs"
PACMAN_CONF="$WORK/pacman.conf"
REPO_DB="$ROOT/out/repo/romakase.db.tar.zst"

log() { printf '\033[1;35m==> build-rootfs:\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m==> build-rootfs:\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "must run as root (pacstrap, chroot)"
for cmd in pacstrap arch-chroot systemctl; do
  command -v "$cmd" >/dev/null || die "$cmd not found (install arch-install-scripts)"
done
[[ -f "$REPO_DB" ]] || die "local repo missing; run ./scripts/build-repo.sh first"

unmount_rootfs() {
  local m
  # Deepest mount points first.
  while read -r m; do
    umount -l "$m" 2>/dev/null || true
  done < <(findmnt -rn -o TARGET | grep -E "^${ROOTFS}(/|$)" | sort -r)
}
trap unmount_rootfs EXIT

SNAPSHOT="$(sed -nE 's|^Server = https://archive.archlinux.org/repos/([0-9/]{10})/.*|\1|p' "$ROOT/config/pacman.conf" | head -n1)"
GIT_REV="$(git -C "$ROOT" -c safe.directory='*' describe --always --dirty 2>/dev/null || echo unknown)"
VERSION="${ROMAKASE_VERSION:-${SNAPSHOT//\//.}-$GIT_REV}"
mapfile -t PACKAGES < <(sed -e 's/#.*//' "$ROOT/config/packages.list" | tr -s ' \t' '\n' | sed '/^$/d')

# --- Fresh rootfs -------------------------------------------------------------

unmount_rootfs
if [[ -d "$ROOTFS" ]]; then
  log "removing previous rootfs"
  rm -rf --one-file-system "$ROOTFS"
fi
mkdir -p "$ROOTFS"

sed "s|/ABS_PATH_TO_REPO|$ROOT|" "$ROOT/config/pacman.conf" >"$PACMAN_CONF"

# A single "default" preset, so the kernel install hook never builds a
# fallback image and the output is named initramfs-romakase.img.
install -Dm644 "$ROOT/overlay-rootfs/etc/mkinitcpio.d/linux.preset" "$ROOTFS/etc/mkinitcpio.d/linux.preset"

log "pacstrap (${#PACKAGES[@]} packages, snapshot $SNAPSHOT)"
# -c host package cache, -G don't copy host keyring, -M don't copy host mirrorlist.
pacstrap -C "$PACMAN_CONF" -c -G -M "$ROOTFS" "${PACKAGES[@]}"

# --- Static files -------------------------------------------------------------

log "copying overlay-rootfs/"
# Root-owned, and don't clobber the mode/owner of directories that already
# exist in the rootfs (e.g. /etc/polkit-1/rules.d).
tar -C "$ROOT/overlay-rootfs" --owner=0 --group=0 --exclude=.keep -cf - . |
  tar -C "$ROOTFS" --no-overwrite-dir -xpf -
chmod 0750 "$ROOTFS/etc/sudoers.d"
chmod 0440 "$ROOTFS/etc/sudoers.d/romakase"
find "$ROOTFS/usr/local/bin" -maxdepth 1 -type f -exec chmod 0755 {} +

# Ad-hoc pacman on a device (into the RAM overlay) resolves from the same
# snapshot the image was built from.
echo "Server = https://archive.archlinux.org/repos/$SNAPSHOT/\$repo/os/\$arch" >"$ROOTFS/etc/pacman.d/mirrorlist"

ln -sf /usr/share/zoneinfo/UTC "$ROOTFS/etc/localtime"
sed -i 's/^#\(en_US.UTF-8 UTF-8\)/\1/' "$ROOTFS/etc/locale.gen"

rm -f "$ROOTFS/etc/os-release"
cat >"$ROOTFS/etc/os-release" <<EOF
NAME="Romakase"
PRETTY_NAME="Romakase $VERSION"
ID=romakase
ID_LIKE=arch
VERSION_ID="$VERSION"
BUILD_ID="$VERSION"
ANSI_COLOR="38;2;255;106;77"
LOGO=romakase
HOME_URL="https://github.com/romakase/romakase"
EOF
cat >"$ROOTFS/etc/romakase-release" <<EOF
ROMAKASE_VERSION=$VERSION
ROMAKASE_SNAPSHOT=$SNAPSHOT
ROMAKASE_GIT=$GIT_REV
ROMAKASE_BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

# --- Configure inside the chroot ----------------------------------------------

log "configuring system"
mount --bind "$ROOTFS" "$ROOTFS" # arch-chroot wants a mount point
arch-chroot "$ROOTFS" /bin/bash -euo pipefail <<'EOF'
locale-gen >/dev/null

if ! id romakase >/dev/null 2>&1; then
  useradd -M -d /home/romakase -s /bin/bash -U -G wheel,video,input,audio,render romakase
fi
echo 'romakase:romakase' | chpasswd
[[ -f /home/romakase/.bashrc ]] || cp /etc/skel/.bashrc /home/romakase/.bashrc
chown -hR romakase:romakase /home/romakase
chmod 0755 /home/romakase

# Bind-mount targets for state kept on SHARE (see /etc/fstab).
install -d -m 0700 /etc/NetworkManager/system-connections /var/lib/bluetooth /etc/ssh/host_keys
install -d -m 0755 /userdata

# Pre-generate systems.list so romakase-userdata-init creates every ROM folder
# on boot without parsing defaults.yml at runtime.
awk '/^systems:/{s=1;next} s && /^[^ ]/{s=0} s && /^  [A-Za-z0-9_-]+:/{sub(/^  /,"");sub(/:.*/,"");print}' \
  /usr/share/romakase/defaults.yml >/usr/share/romakase/systems.list

# Reuse JetBrains Mono for RetroArch Ozone pause menu (saves 5 MiB of Noto Sans).
if [[ -d /usr/share/retroarch/assets/ozone ]]; then
  ln -sf /usr/share/fonts/TTF/JetBrainsMono-Regular.ttf /usr/share/retroarch/assets/ozone/regular.ttf
  ln -sf /usr/share/fonts/TTF/JetBrainsMono-Bold.ttf /usr/share/retroarch/assets/ozone/bold.ttf
fi

# Grant CAP_SYS_NICE to gamescope for real-time compositor/compute scheduling.
if [[ -x /usr/bin/gamescope ]]; then
  setcap cap_sys_nice=eip /usr/bin/gamescope
fi

# Unpack individually zstd-compressed kernel modules or firmware so initramfs
# and SquashFS compress them once in shared solid blocks instead of double-compressing.
unpack_tree() {
  local base="$1" suffix="$2"
  [[ -d "$base" ]] || return 0
  find "$base" -type f -name "*$suffix" -print0 | xargs -0 -r -n 256 zstd -d -q -f --rm -T0
  while IFS= read -r -d '' ln; do
    local target new_target new_link
    target="$(readlink "$ln")"
    new_target="${target%.zst}"
    new_link="${ln%.zst}"
    rm -f "$ln" "$new_link"
    ln -s "$new_target" "$new_link"
  done < <(find "$base" -type l -name "*$suffix" -print0)
}

# Prune enterprise SAN/RAID/FibreChannel/legacy storage drivers BEFORE mkinitcpio
# so neither initramfs-romakase.img nor romakase.sfs carries them. Consumer PC
# storage (ahci, nvme, usb-storage, uas, sd_mod, sr_mod, mmc/sdhci, virtio,
# vmw_pvscsi, hv_storvsc) and pata_sis/pcmcia (depended on by sata_sis/hid/mmc)
# are kept intact.
for d in /usr/lib/modules/*/; do
  rm -rf \
    "$d/kernel/drivers/firewire" \
    "$d/kernel/drivers/memstick" \
    "$d/kernel/drivers/nvdimm" \
    "$d/kernel/drivers/ufs" \
    "$d/kernel/drivers/message" \
    "$d/kernel/drivers/nvme/target" \
    "$d/kernel/drivers/nvme/host"/nvme-{rdma,fc,tcp,fcloop}.ko* \
    "$d/kernel/drivers/block"/{rbd.ko*,drbd,rnbd} \
    "$d/kernel/drivers/scsi"/{qla2xxx,qla4xxx,qedf,qedi,bfa,lpfc,fcoe,bnx2fc,bnx2i,cxgbi,be2iscsi,csiostor,aic7xxx,aic94xx,esas2r,hpsa,isci,megaraid,mpt3sas,myrb,myrs,pm8001,pmcraid,smartpqi,aacraid,arcmsr,3w-*,elx,fnic,ibmvscsi,ipr,ips,mvsas,pcmcia,qlogicfas*,snic,sym53c8xx_2}
  find "$d/kernel/drivers/ata" -maxdepth 1 -name 'pata_*.ko*' ! -name 'pata_sis.ko*' -delete 2>/dev/null || true
done

# Unpack kernel modules BEFORE mkinitcpio so initramfs-romakase.img gets solid
# zstd -19 compression across all bundled .ko files (cuts initramfs ~20%).
unpack_tree /usr/lib/modules .ko.zst
for d in /usr/lib/modules/*/; do
  depmod -a "$(basename "$d")"
done

mkinitcpio -P
rm -f /boot/initramfs-linux.img /boot/initramfs-linux-fallback.img

# Unpack firmware blobs so SquashFS solid-compresses them once.
unpack_tree /usr/lib/firmware .zst

# Prune old-kernel iwlwifi microcode revisions not declared by our kernel's
# iwlwifi.ko (keeps every firmware filename from modinfo + all .pnvm files).
iwl_ko="$(find /usr/lib/modules -path '*/net/wireless/intel/iwlwifi/iwlwifi.ko' -print -quit)"
if [[ -d /usr/lib/firmware/intel/iwlwifi && -n "$iwl_ko" ]]; then
  declare -A iwl_want=()
  while IFS= read -r fw; do
    [[ -n "$fw" ]] && iwl_want["$(basename "$fw")"]=1
  done < <(modinfo -F firmware "$iwl_ko")
  for p in /usr/lib/firmware/intel/iwlwifi/*.ucode; do
    [[ -f "$p" ]] || continue
    [[ -n "${iwl_want[$(basename "$p")]:-}" ]] || rm -f "$p"
  done
fi

# Drop kernel modules unused on a consumer x86_64 retro console (DVB TV tuners,
# datacenter InfiniBand/ISDN/ATM/FPGA/100GbE/DSA/SAN-target, AI accelerators,
# industrial IIO sensors, exotic wireless/protocols, cluster filesystems,
# duplicate vmlinuz).
for d in /usr/lib/modules/*/; do
  rm -rf \
    "$d/vmlinuz" \
    "$d/kernel/drivers/accel" \
    "$d/kernel/drivers/media" \
    "$d/kernel/drivers/infiniband" \
    "$d/kernel/drivers/iio" \
    "$d/kernel/drivers/isdn" \
    "$d/kernel/drivers/atm" \
    "$d/kernel/drivers/comedi" \
    "$d/kernel/drivers/staging" \
    "$d/kernel/drivers/fpga" \
    "$d/kernel/drivers/target" \
    "$d/kernel/sound/firewire" \
    "$d/kernel/drivers/gpu/drm"/{nouveau,tiny,panel,solomon,sitronix,mgag200,ast,gma500,gud,hisilicon,hyperv,udl,vkms,xen} \
    "$d/kernel/drivers/net"/{wwan,can,arcnet,fddi,hamradio,hippi,plip,ppp,slip,wan,dsa} \
    "$d/kernel/drivers/net/wireless"/{intersil,atmel,admtek,cisco,microchip,morsemicro,nxp,purelifi,quantenna,rsi,silabs,st,ti,virtual,zydas} \
    "$d/kernel/drivers/net/ethernet"/{mellanox,chelsio,qlogic,netronome,pensando,cavium,sfc,cisco,emulex,huawei,myricom,neterion,oki-semi,packetengines,rocker,stmicro,sun,tehuti,ti,wangxun,xilinx,meta,google,amazon,alibaba,fungible,litex,ni,renesas,socionext,synopsys,xscale,cadence,cortina,dec,fealnx,fujitsu,hisilicon,ibm,microsemi,natsemi,pasemi,rdc,seeq,sgi,silan,smsc,toshiba,tundra,vertexcom,wiznet} \
    "$d/kernel/net"/{tipc,sctp,rxrpc,batman-adv,ceph,dccp,l2tp,mpls,nfc,openvswitch,rds,rose,9p} \
    "$d/kernel/fs"/{btrfs,xfs,ceph,gfs2,ocfs2,bcachefs,jfs,nilfs2,orangefs,nfsd,afs,ubifs,zonefs,omfs,romfs,ufs,f2fs} \
    "$d/kernel/fs/smb/server"
  depmod -a "$(basename "$d")"
done

# Remove dangling symlinks left by NoExtract firmware exclusions.
find /usr/lib/firmware -xtype l -delete

# binutils is only needed by mkinitcpio at build time, not at runtime.
rm -f /usr/bin/{as,ld,ld.bfd,objdump,objcopy,readelf,nm,ar,ranlib,strip,gprof,addr2line,c++filt,elfedit,size,strings} \
  /usr/lib/libbfd-*.so /usr/lib/libopcodes-*.so /usr/lib/libctf*.so* /usr/lib/libsframe*.so*
EOF
umount "$ROOTFS"

log "enabling services"
systemctl --root="$ROOTFS" set-default multi-user.target
systemctl --root="$ROOTFS" enable \
  NetworkManager.service bluetooth.service systemd-timesyncd.service \
  romakase-firstboot-grow.service romakase-userdata-init.service romakase-system-setup.service
# The root is reset every boot, so "first boot" would be every boot.
# sshd/smb are started by romakase-system-setup when enabled in romakase.conf;
# host keys are generated on SHARE by the sshd.service drop-in.
# Never stall offline boots waiting for a network link or volatile journal flush.
systemctl --root="$ROOTFS" mask \
  systemd-firstboot.service sshdgenkeys.service NetworkManager-wait-online.service \
  systemd-journal-flush.service systemd-update-utmp.service
systemctl --root="$ROOTFS" --global enable pipewire.socket pipewire-pulse.socket wireplumber.service

# Empty machine-id: systemd generates a transient one each boot.
: >"$ROOTFS/etc/machine-id"

# --- Trim ---------------------------------------------------------------------

log "trimming"
rm -rf "$ROOTFS"/var/cache/pacman/pkg/* "$ROOTFS"/var/lib/pacman/sync/* \
  "$ROOTFS"/var/log/* "$ROOTFS"/tmp/* "$ROOTFS"/root/.cache \
  "$ROOTFS"/usr/share/i18n/* "$ROOTFS"/usr/lib/initcpio \
  "$ROOTFS"/usr/lib/udev/hwdb.d \
  "$ROOTFS"/usr/lib/firmware/intel-ucode "$ROOTFS"/usr/lib/firmware/amd-ucode
find "$ROOTFS/usr/lib" -name '*.a' -delete
find "$ROOTFS/usr/lib"/python3.* -type d -name '__pycache__' -exec rm -rf {} + 2>/dev/null || true

# pacman hooks already ran ldconfig and the journal catalog update. Mark /etc
# and /var as current for this /usr (systemd-update-done's format) so they
# don't rerun on every boot of the read-only image or land in saved overlays.
usr_ns="$(stat -c %.9Y "$ROOTFS/usr")"
usr_ns="${usr_ns/./}"
for d in etc var; do
  printf '# Written by build-rootfs.sh in the format of systemd-update-done.\nTIMESTAMP_NSEC=%s\n' \
    "$usr_ns" >"$ROOTFS/$d/.updated"
  touch -r "$ROOTFS/usr" "$ROOTFS/$d/.updated"
done

for f in vmlinuz-linux initramfs-romakase.img; do
  [[ -f "$ROOTFS/boot/$f" ]] || die "missing /boot/$f in rootfs"
done
leftover="$(find "$ROOTFS/boot" -maxdepth 1 -name 'initramfs-*.img' ! -name initramfs-romakase.img)"
[[ -z "$leftover" ]] || die "unexpected initramfs images: $leftover"

log "rootfs ready: $ROOTFS ($VERSION, $(du -sh --exclude=boot "$ROOTFS" | cut -f1))"
