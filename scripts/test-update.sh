#!/usr/bin/env bash
#
# Test romakase-update in a container: valid updates, attacks and failures.
# The test uses its own key, a small FAT32 image and a local web server.
#
# Usage: ./scripts/test-update.sh
#
# Environment:
#   ENGINE   docker | podman (default: docker if available)
#
set -euo pipefail

if [[ "${1:-}" != --in-container ]]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  ENGINE="${ENGINE:-$(command -v docker >/dev/null && echo docker || echo podman)}"
  exec "$ENGINE" run --rm --privileged \
    -v "$ROOT:/src:ro" -v romakase-pacman-cache:/var/cache/pacman/pkg \
    "${ROMAKASE_BUILDER_IMAGE:-docker.io/library/archlinux:base-devel}" \
    bash /src/scripts/test-update.sh --in-container
fi

pacman -Sy --noconfirm --needed openssh dosfstools python >/dev/null 2>&1

BOOT=/run/romakase/boot
fails=0
ok() { printf 'PASS  %s\n' "$1"; }
bad() { printf 'FAIL  %s\n' "$1"; sed 's/^/      /' /tmp/out; fails=$((fails + 1)); }
# Run a command as the launcher user. Compare the result and a text in the output.
expect() { # name, pass | fail, text, command...
  local name="$1" want="$2" text="$3" got=pass
  shift 3
  runuser -u romakase -- "$@" >/tmp/out 2>&1 || got=fail
  if [[ "$got" == "$want" ]] && grep -qF -- "$text" /tmp/out; then ok "$name"; else bad "$name"; fi
}
same() { if [[ "$(cat "$2" 2>/dev/null)" == "$3" ]]; then ok "$1"; else echo "$2: $(head -c 80 "$2" 2>&1)" >/tmp/out; bad "$1"; fi; }

# --- A small device ---------------------------------------------------------

useradd -m -G wheel romakase
install -d -o romakase -g romakase /userdata /userdata/system
install -Dm755 -t /usr/local/bin /src/overlay-rootfs/usr/local/bin/romakase-update
install -Dm440 /src/overlay-rootfs/etc/sudoers.d/romakase /etc/sudoers.d/romakase
visudo -cq || { echo "FAIL  sudoers"; exit 1; }

mkdir -p "$BOOT" /keys
ssh-keygen -q -t ed25519 -N '' -C test -f /keys/good
ssh-keygen -q -t ed25519 -N '' -C test -f /keys/other
signers() { printf 'romakase-update namespaces="romakase-update" %s\n' "$(cut -d' ' -f1,2 "$1.pub")"; }
mkdir -p /usr/share/romakase
signers /keys/good >/usr/share/romakase/update-signers
signers /keys/other >/keys/other-signers

release() { # version, target, date
  printf 'ROMAKASE_VERSION=%s\nROMAKASE_TARGET=%s\nROMAKASE_BUILD_DATE=%s\n' "$1" "$2" "$3"
}
reset_device() {
  mountpoint -q "$BOOT" && umount "$BOOT"
  truncate -s 0 /boot.img
  truncate -s 48M /boot.img
  mkfs.fat -F 32 -n ROMAKASE /boot.img >/dev/null 2>&1
  mount -o loop,rw /boot.img "$BOOT"
  mkdir -p "$BOOT/loader/entries"
  echo 'options quiet' >"$BOOT/loader/entries/romakase.conf"
  for f in vmlinuz-linux initramfs-romakase.img romakase.sfs; do echo "old $f" >"$BOOT/$f"; done
  release v1.0.0 x86_64 2026-01-01T00:00:00Z | tee "$BOOT/romakase-release" >/etc/romakase-release
  mount -o remount,ro "$BOOT"
  rm -rf /userdata/system/.update
}
bundle() { # folder, version, target, date
  local kernel=vmlinuz-linux
  [[ "$3" == h700 ]] && kernel=Image
  mkdir -p "$1"
  echo "new kernel $2" >"$1/$kernel"
  echo "new initramfs $2" >"$1/initramfs-romakase.img"
  head -c 6000000 /dev/urandom >"$1/romakase.sfs"
  release "$2" "$3" "$4" >"$1/romakase-release"
  (cd "$1" && sha256sum "$kernel" initramfs-romakase.img romakase.sfs >SHA256SUMS)
  chmod -R a+rX "$1"
}
sign() { ROMAKASE_SIGNERS=/usr/share/romakase/update-signers ROMAKASE_SIGNING_KEY=/keys/good /src/scripts/sign-update.sh "$@" >/dev/null; }

mkdir /srv/www
bundle /srv/www/new v2.0.0 x86_64 2026-06-01T00:00:00Z && sign /srv/www/new
bundle /srv/www/old v0.9.0 x86_64 2025-06-01T00:00:00Z && sign /srv/www/old
bundle /srv/www/plain v2.1.0 x86_64 2026-06-02T00:00:00Z
bundle /srv/www/handheld v2.0.0 h700 2026-06-01T00:00:00Z && sign /srv/www/handheld
cp -r /srv/www/new /srv/www/changed-file && printf x | dd of=/srv/www/changed-file/romakase.sfs seek=3000000 bs=1 conv=notrunc status=none
cp -r /srv/www/new /srv/www/swapped && printf 'bad kernel v2.0.0\n' >/srv/www/swapped/vmlinuz-linux
cp -r /srv/www/new /srv/www/changed-manifest &&
  sed -i 's/^version .*/version v9.9.9/' /srv/www/changed-manifest/romakase-update-x86_64.manifest
cp -r /srv/www/plain /srv/www/other-key &&
  ROMAKASE_SIGNERS=/keys/other-signers ROMAKASE_SIGNING_KEY=/keys/other /src/scripts/sign-update.sh /srv/www/other-key >/dev/null
# The right key, but a signature for another purpose.
cp -r /srv/www/plain /srv/www/namespace && sign /srv/www/namespace &&
  rm /srv/www/namespace/*.sig && ssh-keygen -q -Y sign -f /keys/good -n file /srv/www/namespace/romakase-update-x86_64.manifest
mkdir /srv/www/release && cp /srv/www/new/* /srv/www/release/ && sign /srv/www/release pc- &&
  for f in vmlinuz-linux initramfs-romakase.img romakase.sfs romakase-release; do mv "/srv/www/release/$f" "/srv/www/release/pc-$f"; done
chmod -R a+rX /srv/www

# A web server that can continue a file. /cut/ stops the first request in the middle.
cat >/tmp/server.py <<'PY'
import http.server, os, re
cut = set()
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        path = self.path
        broken = path.startswith("/cut/")
        if broken: path = path.replace("/cut/", "/new/", 1)
        if not re.fullmatch(r"/[A-Za-z0-9._/-]+", path) or not os.path.isfile("/srv/www" + path):
            self.send_error(404); return
        data = open("/srv/www" + path, "rb").read()
        start = 0
        m = re.match(r"bytes=(\d+)-", self.headers.get("Range", ""))
        if m:
            start = int(m.group(1)); self.send_response(206)
            self.send_header("Content-Range", f"bytes {start}-{len(data)-1}/{len(data)}")
        else:
            self.send_response(200)
        body = data[start:]
        self.send_header("Content-Length", str(len(body))); self.end_headers()
        if broken and path.endswith(".sfs") and path not in cut:
            cut.add(path); self.wfile.write(body[:2000000]); self.wfile.flush(); self.connection.close(); return
        self.wfile.write(body)
http.server.ThreadingHTTPServer(("127.0.0.1", 8000), H).serve_forever()
PY
python -I /tmp/server.py 2>/dev/null &
server=$!
trap 'kill $server; umount "$BOOT"' EXIT
sleep 1
W=http://127.0.0.1:8000

# --- Valid updates ----------------------------------------------------------

reset_device
expect "check finds a newer release" pass "v2.0.0 is available" romakase-update --check "$W/new"
expect "check prints lines for the launcher" pass "state available" romakase-update --check "$W/new" --porcelain
expect "check does not offer an older release" pass "v1.0.0 is the newest" romakase-update --check "$W/old"
expect "check needs no root" pass "v2.0.0 is available" setpriv --no-new-privs romakase-update --check "$W/new"

expect "install from a web server" pass "v2.0.0 is installed" romakase-update "$W/new"
same "the new kernel is current" "$BOOT/vmlinuz-linux" "new kernel v2.0.0"
same "the old kernel is .prev" "$BOOT/vmlinuz-linux.prev" "old vmlinuz-linux"
if grep -q 'linux   /vmlinuz-linux.prev' "$BOOT/loader/entries/romakase-recovery.conf"; then ok "Recovery starts the .prev set"; else bad "Recovery starts the .prev set"; fi
if findmnt -no OPTIONS "$BOOT" | grep -q '^ro'; then ok "ROMAKASE is read-only again"; else bad "ROMAKASE is read-only again"; fi
if [[ ! -e /userdata/system/.update ]]; then ok "the download folder is gone"; else bad "the download folder is gone"; fi
expect "check asks for a restart" pass "Restart to use it" romakase-update --check "$W/new"
expect "the same version does not install twice" fail "already installed" romakase-update "$W/new"
expect "roll back" pass "rolled back" romakase-update --rollback
same "the old kernel is current again" "$BOOT/vmlinuz-linux" "old vmlinuz-linux"

reset_device
expect "install from a folder" pass "v2.0.0 is installed" romakase-update /srv/www/new
reset_device
expect "install with a file prefix" pass "v2.0.0 is installed" romakase-update "$W/release"
reset_device
echo "system.update.url=$W/new" >/userdata/system/romakase.conf
expect "install from the address in romakase.conf" pass "done v2.0.0" sudo -n romakase-update --install --porcelain
rm /userdata/system/romakase.conf
reset_device
expect "continue a download after a broken connection" pass "v2.0.0 is installed" romakase-update "$W/cut"

# --- Attacks and failures ---------------------------------------------------

reset_device
expect "refuse a changed file" fail "is damaged" romakase-update /srv/www/changed-file
expect "refuse a changed file from the web" fail "is damaged" romakase-update "$W/swapped"
expect "refuse a changed manifest" fail "signature of the update is not valid" romakase-update "$W/changed-manifest"
expect "refuse an unknown key" fail "signature of the update is not valid" romakase-update "$W/other-key"
expect "refuse a signature for another purpose" fail "signature of the update is not valid" romakase-update "$W/namespace"
expect "refuse an update without a signature" fail "could not read" romakase-update "$W/plain"
expect "refuse an older release" fail "older than the installed" romakase-update "$W/old"
expect "refuse an update for a handheld" fail "could not read" romakase-update "$W/handheld"
expect "--unsigned needs the password" fail "password is required" sudo -n romakase-update --unsigned "$W/plain"
expect "--allow-older needs the password" fail "password is required" sudo -n romakase-update --allow-older "$W/old"
expect "an option after the address needs the password" fail "password is required" sudo -n romakase-update "$W/plain" --unsigned
expect "text after the address needs the password" fail "password is required" sudo -n romakase-update "$W/new --unsigned"
same "the kernel did not change" "$BOOT/vmlinuz-linux" "old vmlinuz-linux"

# A program of the launcher user replaces the download folder and the files.
echo secret >/root/secret && chmod 600 /root/secret
runuser -u romakase -- bash -c 'mkdir -p /userdata/system/.update; echo 2026-06-01T00:00:00Z >/userdata/system/.update/.release
  ln -s /etc/shadow /userdata/system/.update/romakase.sfs; ln -s /root/secret /userdata/system/.update/vmlinuz-linux'
before="$(sha256sum </etc/shadow)"
expect "links in the download folder do not stop the update" pass "v2.0.0 is installed" romakase-update "$W/new"
if [[ "$(sha256sum </etc/shadow)" == "$before" ]]; then ok "/etc/shadow did not change"; else bad "/etc/shadow did not change"; fi
if grep -rqs secret "$BOOT"; then bad "no root file on ROMAKASE"; else ok "no root file on ROMAKASE"; fi

# --- Options for own builds -------------------------------------------------

reset_device
if romakase-update --unsigned "$W/plain" >/tmp/out 2>&1; then ok "root can install an unsigned build"; else bad "root can install an unsigned build"; fi
same "the unsigned kernel is current" "$BOOT/vmlinuz-linux" "new kernel v2.1.0"
if romakase-update --allow-older /srv/www/old >/tmp/out 2>&1; then ok "root can install an older release"; else bad "root can install an older release"; fi

echo "failures: $fails"
exit "$((fails > 0))"
