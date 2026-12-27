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

# The package cache can contain an older build of a local package with the same
# name and other content. pacman stops when the checksum differs.
for pkg in "$ROOT"/out/repo/*.pkg.tar.*; do
  cached="/var/cache/pacman/pkg/${pkg##*/}"
  if [[ -f "$cached" ]] && ! cmp -s "$pkg" "$cached"; then rm -f "$cached"; fi
done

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
HOME_URL="https://github.com/bjarneo/romakase"
EOF
cat >"$ROOTFS/etc/romakase-release" <<EOF
ROMAKASE_VERSION=$VERSION
ROMAKASE_TARGET=x86_64
ROMAKASE_ARCH=x86_64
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
usermod -p '*' romakase # no password; romakase-access sets one
[[ -f /home/romakase/.bashrc ]] || cp /etc/skel/.bashrc /home/romakase/.bashrc
chown -hR romakase:romakase /home/romakase
chmod 0755 /home/romakase

# Bind-mount targets for state kept on SHARE (see /etc/fstab).
install -d -m 0700 /etc/NetworkManager/system-connections /var/lib/bluetooth /etc/ssh/host_keys
install -d -m 0700 -o romakase -g romakase /home/romakase/.ssh
install -d -m 0755 /userdata

# Pre-generate systems.list so romakase-userdata-init creates every ROM folder
# on boot without parsing defaults.yml at runtime.
awk '/^systems:/{s=1;next} s && /^[^ ]/{s=0} s && /^  [A-Za-z0-9_-]+:/{sub(/^  /,"");sub(/:.*/,"");print}' \
  /usr/share/romakase/defaults.yml >/usr/share/romakase/systems.list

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

# Prune unused kernel modules BEFORE mkinitcpio so neither initramfs-romakase.img
# nor romakase.sfs carries datacenter, industrial, TV-tuner, or legacy drivers.
# Consumer PC storage, GPUs, Wi-Fi/BT, consumer Ethernet, USB, HID/gamepads, and
# audio (including x86 laptop codecs) stay intact.
for d in /usr/lib/modules/*/; do
  rm -rf \
    "$d/vmlinuz" \
    "$d/kernel/drivers/accel" \
    "$d/kernel/drivers/infiniband" \
    "$d/kernel/drivers/iio" \
    "$d/kernel/drivers/isdn" \
    "$d/kernel/drivers/atm" \
    "$d/kernel/drivers/comedi" \
    "$d/kernel/drivers/staging" \
    "$d/kernel/drivers/fpga" \
    "$d/kernel/drivers/target" \
    "$d/kernel/drivers/firewire" \
    "$d/kernel/drivers/memstick" \
    "$d/kernel/drivers/nvdimm" \
    "$d/kernel/drivers/ufs" \
    "$d/kernel/drivers/message" \
    "$d/kernel/drivers/md" \
    "$d/kernel/drivers/hwmon" \
    "$d/kernel/drivers/nfc" \
    "$d/kernel/drivers/edac" \
    "$d/kernel/drivers/cxl" \
    "$d/kernel/drivers/vfio" \
    "$d/kernel/drivers/vdpa" \
    "$d/kernel/drivers/vhost" \
    "$d/kernel/drivers/gnss" \
    "$d/kernel/drivers/xen" \
    "$d/kernel/drivers/char/ipmi" \
    "$d/kernel/drivers/nvme/target" \
    "$d/kernel/drivers/nvme/host"/nvme-{rdma,fc,tcp,fcloop}.ko* \
    "$d/kernel/drivers/block"/{rbd.ko*,drbd,rnbd,floppy.ko*,paride,xen-blkfront.ko*,aoe,mtip32xx,null_blk} \
    "$d/kernel/drivers/ata/pata_parport" \
    "$d/kernel/drivers/scsi"/{qla2xxx,qla4xxx,qedf,qedi,bfa,lpfc,fcoe,bnx2fc,bnx2i,cxgbi,be2iscsi,csiostor,aic7xxx,aic94xx,esas2r,hpsa,isci,megaraid,mpt3sas,mpi3mr,leapraid,libfc,libsas,myrb,myrs,pm8001,pmcraid,smartpqi,aacraid,arcmsr,3w-*,elx,fnic,ibmvscsi,ipr,ips,mvsas,mvumi,pcmcia,qlogicfas*,snic,sym53c8xx_2,BusLogic,advansys,st,scsi_debug,scsi_transport_iscsi,libiscsi,iscsi_tcp}* \
    "$d/kernel/drivers/usb"/{serial,atm,musb,cdns3,chipidea,usbip,isp1760,renesas_usbhs} \
    "$d/kernel/drivers/usb/gadget"/{function,legacy} \
    "$d/kernel/sound"/{firewire,xen} \
    "$d/kernel/drivers/gpu/drm"/{nouveau,tiny,panel,solomon,sitronix,mgag200,ast,gma500,gud,hisilicon,hyperv,udl,vkms,xen} \
    "$d/kernel/drivers/net"/{wwan,can,arcnet,fddi,hamradio,hippi,plip,ppp,slip,wan,dsa,bonding,team,vxlan,geneve,bareudp,macsec,ieee802154,netdevsim,fjes,ovpn,pse-pd,gtp,amt,ipvlan,macvlan,vrf,nlmon,eql} \
    "$d/kernel/drivers/net/wireless"/{intersil,atmel,admtek,cisco,microchip,morsemicro,nxp,purelifi,quantenna,rsi,silabs,st,ti,virtual,zydas} \
    "$d/kernel/drivers/net/ethernet"/{mellanox,chelsio,qlogic,netronome,pensando,cavium,sfc,cisco,emulex,huawei,myricom,neterion,oki-semi,packetengines,rocker,stmicro,sun,tehuti,ti,wangxun,xilinx,meta,google,amazon,alibaba,fungible,litex,ni,renesas,socionext,synopsys,xscale,cadence,cortina,dec,fealnx,fujitsu,hisilicon,ibm,microsemi,natsemi,pasemi,rdc,seeq,sgi,silan,smsc,toshiba,tundra,vertexcom,wiznet} \
    "$d/kernel/drivers/net/ethernet/intel"/{ice,i40e,ixgbe,ixgbevf,iavf,idpf,fm10k,libie,libeth,ixd} \
    "$d/kernel/drivers/net/ethernet/broadcom"/{bnx2x,bnxt,bnge,cnic.ko*,bnx2.ko*,genet,bcmsysport.ko*} \
    "$d/kernel/net"/{atm,tipc,sctp,rxrpc,batman-adv,ceph,dccp,l2tp,mpls,nfc,openvswitch,rds,rose,9p,ieee802154,mac802154,smc,dlm,caif,phonet,lapb,x25,ax25,netrom,kcm,psample,hsr,ife,nsh,qrtr,can,dsa,sunrpc,vmw_vsock} \
    "$d/kernel/fs"/{9p,btrfs,xfs,ceph,gfs2,ocfs2,bcachefs,jfs,nilfs2,orangefs,nfsd,nfs,nfs_common,lockd,dlm,afs,ubifs,zonefs,omfs,romfs,ufs,f2fs,jffs2,hfs,hfsplus,minix,befs,cramfs,efs,freevxfs,hpfs,qnx4,qnx6,sysv,affs,adfs,coda,ecryptfs,erofs,reiserfs} \
    "$d/kernel/fs/smb/server"
  # Drop TV tuners and webcams from drivers/media while keeping cec (required by
  # amdgpu/i915/xe/drm_display_helper) and mc (required by snd-usb-audio).
  if [[ -d "$d/kernel/drivers/media" ]]; then
    find "$d/kernel/drivers/media" -mindepth 1 -maxdepth 1 ! -name cec ! -name mc -exec rm -rf {} +
  fi
  find "$d/kernel/drivers/ata" -maxdepth 1 -name 'pata_*.ko*' ! -name 'pata_sis.ko*' -delete 2>/dev/null || true
done

# Unpack kernel modules BEFORE mkinitcpio so initramfs-romakase.img and SquashFS
# get solid zstd -19 compression across all .ko files instead of double-compressing.
unpack_tree /usr/lib/modules .ko.zst
for d in /usr/lib/modules/*/; do
  depmod -a "$(basename "$d")"
  # Drop DeviceTree-only ARM/mobile ASoC codecs with zero x86 ACPI/I2C/PCI/SDW aliases or reverse deps.
  declare -A codec_rdeps=()
  while IFS=: read -r lhs rhs; do
    for dep in $rhs; do
      [[ "$dep" == kernel/sound/soc/codecs/* ]] && codec_rdeps["$dep"]=1
    done
  done <"$d/modules.dep"
  for ko in "$d"/kernel/sound/soc/codecs/*.ko; do
    [[ -f "$ko" ]] || continue
    rel="${ko#"$d"}"
    [[ -n "${codec_rdeps[$rel]:-}" ]] && continue
    aliases="$(modinfo -F alias "$ko" 2>/dev/null || true)"
    if [[ -n "$aliases" ]] && [[ -z "$(printf '%s\n' "$aliases" | grep -v '^of:' || true)" ]]; then
      rm -f "$ko"
    fi
  done
  unset codec_rdeps
  depmod -a "$(basename "$d")"

  # Verify critical consumer drivers have zero missing module dependencies.
  declare -A have_mods=()
  while IFS= read -r m; do b="$(basename "$m" .ko)"; have_mods["${b//-/_}"]=1; done < <(find "$d" -name '*.ko')
  while IFS= read -r m; do b="$(basename "$m" .ko)"; have_mods["${b//-/_}"]=1; done <"$d/modules.builtin"
  for crit in amdgpu i915 xe radeon virtio-gpu snd-usb-audio snd-hda-intel ahci nvme usb-storage uas hv_storvsc iwlwifi rtw89_core r8169 e1000e; do
    cko="$(find "$d" -name "${crit}.ko" -o -name "${crit//-/_}.ko" -print -quit)"
    [[ -n "$cko" ]] || continue
    cdeps="$(modinfo -F depends "$cko" 2>/dev/null || true)"
    IFS=, read -ra cdarr <<<"$cdeps"
    for dep in "${cdarr[@]}"; do
      [[ -n "$dep" ]] || continue
      if [[ -z "${have_mods[${dep//-/_}]:-}" ]]; then
        echo "ERROR: critical module $crit missing dependency: $dep" >&2
        exit 1
      fi
    done
  done
  unset have_mods
done

mkinitcpio -P
rm -f /boot/initramfs-linux.img /boot/initramfs-linux-fallback.img

# Unpack firmware blobs so SquashFS solid-compresses them once.
unpack_tree /usr/lib/firmware .zst

# Prune old-kernel firmware revisions not declared by any remaining kernel module
# in iwlwifi (keeping .pnvm), rtw89 (keeping board_*.bin), i915, and xe.
declare -A fw_want=()
while IFS= read -r fw; do
  [[ -n "$fw" ]] || continue
  fw_want["$fw"]=1
  full="/usr/lib/firmware/$fw"
  if [[ -L "$full" ]]; then
    real="$(readlink -f "$full" 2>/dev/null || true)"
    [[ "$real" == /usr/lib/firmware/* ]] && fw_want["${real#/usr/lib/firmware/}"]=1
  fi
done < <(find /usr/lib/modules -name '*.ko' -exec modinfo -F firmware {} + 2>/dev/null | sort -u)

for p in /usr/lib/firmware/intel/iwlwifi/*.ucode \
         /usr/lib/firmware/rtw89/*.bin \
         /usr/lib/firmware/i915/*.bin \
         /usr/lib/firmware/xe/*.bin; do
  [[ -f "$p" && ! -L "$p" ]] || continue
  rel="${p#/usr/lib/firmware/}"
  [[ "$rel" == rtw89/board_*.bin ]] && continue
  [[ -n "${fw_want[$rel]:-}" ]] || rm -f "$p"
done

# Remove dangling symlinks left by NoExtract or modinfo firmware pruning.
find /usr/lib/firmware -xtype l -delete

# binutils is only needed by mkinitcpio at build time, not at runtime.
rm -f /usr/bin/{as,ld,ld.bfd,objdump,objcopy,readelf,nm,ar,ranlib,strip,gprof,addr2line,c++filt,elfedit,size,strings} \
  /usr/lib/libbfd-*.so /usr/lib/libopcodes-*.so /usr/lib/libctf*.so* /usr/lib/libsframe*.so*

# Verify core runtime binaries have no missing shared library dependencies.
for bin in /usr/bin/romakase-ui /usr/bin/cage /usr/bin/gamescope /usr/bin/love /usr/bin/pipewire /usr/bin/NetworkManager /usr/bin/sshd /usr/share/romakase/games/*.b2d; do
  [[ -x "$bin" ]] || continue
  if ldd "$bin" 2>&1 | grep -q "not found"; then
    echo "ERROR: missing shared library in $bin:" >&2
    ldd "$bin" | grep "not found" >&2
    exit 1
  fi
done
EOF
umount "$ROOTFS"

log "enabling services"
ln -sf ../run/systemd/resolve/stub-resolv.conf "$ROOTFS/etc/resolv.conf"
systemctl --root="$ROOTFS" set-default multi-user.target
systemctl --root="$ROOTFS" enable \
  NetworkManager.service systemd-resolved.service bluetooth.service systemd-timesyncd.service \
  romakase-firstboot-grow.service romakase-userdata-init.service romakase-system-setup.service
# The root is reset every boot, so "first boot" would be every boot.
# sshd/webdrop are started by romakase-system-setup when enabled in romakase.conf;
# host keys are generated on SHARE by the sshd.service drop-in.
# Mask unused boot-time services and timers so offline appliance boots never stall.
systemctl --root="$ROOTFS" mask \
  systemd-firstboot.service sshdgenkeys.service NetworkManager-wait-online.service \
  systemd-journal-flush.service systemd-update-utmp.service \
  systemd-binfmt.service proc-sys-fs-binfmt_misc.automount \
  systemd-hibernate-clear.service systemd-repart.service \
  systemd-boot-random-seed.service systemd-random-seed.service \
  systemd-hwdb-update.service ldconfig.service \
  systemd-journal-catalog-update.service systemd-sysusers.service \
  systemd-update-done.service systemd-machine-id-commit.service \
  systemd-pcrphase.service systemd-pcrphase-sysinit.service \
  systemd-pcrmachine.service systemd-pcrproduct.service \
  systemd-pcrosseparator.service systemd-pcrnvdone.service \
  systemd-tpm2-setup.service systemd-tpm2-setup-early.service \
  mkinitcpio-generate-shutdown-ramfs.service \
  remote-fs.target archlinux-keyring-wkd-sync.timer shadow.timer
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
