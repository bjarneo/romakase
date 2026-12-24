#!/usr/bin/env bash
#
# Test romakase-access in a container: the password for SSH, sudo and Web Drop.
# The test uses a real SSH server. It replaces systemctl and the Web Drop
# program with small scripts.
#
# Usage: ./scripts/test-access.sh
#
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/test-lib.sh"

pacman -Sy --noconfirm --needed openssh >/dev/null 2>&1

BOOT=/run/romakase/boot
SYSTEM=/userdata/system
STORE="$SYSTEM/access"
BIN=/usr/local/bin

# --- A small device ---------------------------------------------------------

# The same commands as in the image scripts.
useradd -m -U -G wheel romakase
usermod -p '*' romakase

install -Dm755 -t "$BIN" /src/overlay-rootfs/usr/local/bin/romakase-{access,system-setup}
install -Dm440 /src/overlay-rootfs/etc/sudoers.d/romakase /etc/sudoers.d/romakase
install -Dm644 /src/overlay-rootfs/etc/ssh/sshd_config.d/10-romakase.conf /etc/ssh/sshd_config.d/10-romakase.conf
visudo -cq || { echo "FAIL  sudoers"; exit 1; }

cat >"$BIN/systemctl" <<'SH'
#!/bin/sh
echo "$*" >>/run/systemctl.log
SH
cat >"$BIN/romakase-webdrop" <<'SH'
#!/bin/sh
[ "$(id -un) $1" = "romakase --hash-password" ] || exit 1
read -r password
echo "key-of-$password"
SH
printf '#!/bin/sh\n' >"$BIN/hostnamectl"
chmod 0755 "$BIN"/{systemctl,romakase-webdrop,hostnamectl}

mkdir -p "$BOOT" /etc/ssh/host_keys
mount -t tmpfs -o ro tmpfs "$BOOT"
on_boot_partition() { mount -o remount,rw "$BOOT"; "$@"; mount -o remount,ro "$BOOT"; }

install -d -o romakase -g romakase /userdata "$SYSTEM"
install -m 0644 -o romakase -g romakase /src/packages/romakase-configgen/romakase.conf "$SYSTEM/romakase.conf"
install -d -m 0700 -o romakase -g romakase "$SYSTEM/ssh-user" /home/romakase/.ssh
mount --bind "$SYSTEM/ssh-user" /home/romakase/.ssh

ssh-keygen -q -t ed25519 -N '' -f /etc/ssh/host_keys/ssh_host_ed25519_key
ssh-keygen -q -t rsa -N '' -f /etc/ssh/host_keys/ssh_host_rsa_key
# The test makes many wrong logins. The penalties of OpenSSH would block this address after 5 fast ones.
/usr/bin/sshd -p 2222 -o PerSourcePenalties=no

printf '#!/bin/sh\ncat /tmp/password\n' >/tmp/askpass
chmod 0755 /tmp/askpass

lines() { printf '%s\n' "$@"; }
# The launcher gives the current password and the new password on stdin.
set_password() { lines "$1" "$2" | sudo -n "$BIN/romakase-access" set; }
with_password() { # password, command: log in with SSH
  printf '%s\n' "$1" >/tmp/password
  faillock --user romakase --reset # PAM blocks the account after 3 wrong logins
  SSH_ASKPASS=/tmp/askpass SSH_ASKPASS_REQUIRE=force ssh -p 2222 -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o PubkeyAuthentication=no \
    -o NumberOfPasswordPrompts=1 romakase@localhost "$2"
}
sudo_with() { printf '%s\n' "$1" | sudo -k -S -p '' id -u; }
export -f lines set_password sudo_with
export BIN
as_launcher() { expect "$1" "$2" "$3" bash -c "$4"; }
# The root filesystem forgets the password at power off.
boot() { usermod -p '*' romakase; rm -f /run/romakase/has-password; romakase-access apply; : >/run/systemctl.log; romakase-system-setup; }

# --- No password ------------------------------------------------------------

chown root:romakase /userdata "$SYSTEM" # romakase-userdata-init does this
chmod 1775 /userdata "$SYSTEM"
boot >/dev/null
check "SSH stays off without a password and a key" pass "stop --no-block sshd.service" cat /run/systemctl.log
check "Web Drop starts" pass "start --no-block romakase-webdrop.service" cat /run/systemctl.log
check "no login with the old password" fail "Permission denied" with_password romakase id
as_launcher "sudo needs a password that does not exist" fail "" "sudo_with romakase"
check "no flag for the launcher" fail "" test -e /run/romakase/has-password

as_launcher "refuse a short password" fail "Use 8 characters or more." "set_password '' 'short 7'"
as_launcher "refuse a long password" fail "Use 63 characters or fewer." "set_password '' $(printf 'x%.0s' {1..64})"
as_launcher "refuse the old default password" fail "Everyone knows this password." "set_password '' Romakase"
as_launcher "refuse a control character" fail "Use only characters that you can see." "set_password '' $'eight\\tcharacters'"
as_launcher "refuse an empty input" fail "Use 8 characters or more." "sudo -n $BIN/romakase-access set </dev/null"
check "still no login" fail "Permission denied" with_password "short 7" id

# --- The first password -----------------------------------------------------

first='pass "word" $1 é'
: >/run/systemctl.log
as_launcher "set the first password" pass "The password is set." "set_password '' '$first'"
check "SSH starts" pass "start --no-block sshd.service" cat /run/systemctl.log
check "Web Drop starts again" pass "try-restart romakase-webdrop.service" cat /run/systemctl.log
check "log in over SSH" pass "uid=1000(romakase)" with_password "$first" id
check "no login with another password" fail "Permission denied" with_password "wrong password" id
as_launcher "sudo with another password" fail "" "sudo_with romakase"
faillock --user romakase --reset
as_launcher "sudo with the password" pass "0" "sudo_with '$first'"
same "the flag for the launcher" /run/romakase/has-password ""
same "the Web Drop key" "$STORE/webdrop" "key-of-$first"
as_launcher "Web Drop can read its key" pass "key-of" "cat $STORE/webdrop"
as_launcher "the launcher account cannot read the hash" fail "Permission denied" "cat $STORE/shadow"
same "no password in a readable place" <(grep -rlF "$first" /etc /run/romakase "$SYSTEM" 2>/dev/null) "$STORE/webdrop"

# --- Attacks from the launcher account --------------------------------------

as_launcher "cannot rename the folder" fail "Operation not permitted" "mv $STORE $SYSTEM/old"
as_launcher "cannot rename the system folder" fail "Operation not permitted" "mv $SYSTEM /userdata/old"
as_launcher "cannot write a hash" fail "Permission denied" "echo x >$STORE/shadow"
as_launcher "cannot add a file" fail "Permission denied" "touch $STORE/new"
as_launcher "cannot run apply" fail "a password is required" "sudo -n $BIN/romakase-access apply"
as_launcher "can still replace the settings" pass "" "cp $SYSTEM/romakase.conf $SYSTEM/x && mv $SYSTEM/x $SYSTEM/romakase.conf"
as_launcher "cannot change the password without the current one" fail "The current password is not correct." "set_password '' 'another password'"
as_launcher "cannot change it with a wrong one" fail "The current password is not correct." "set_password 'wrong password' 'another password'"
check "the password did not change" pass "uid=1000" with_password "$first" id

# --- Change, restart and reset ----------------------------------------------

second='second password'
for _ in 1 2 3; do runuser -u romakase -- bash -c 'sudo_with wrong' >/dev/null 2>&1 || true; done
as_launcher "wrong logins block the account" fail "" "sudo_with '$first'"
as_launcher "change the password" pass "The password is set." "set_password '$first' '$second'"
as_launcher "a new password ends the block" pass "0" "sudo_with '$second'"
check "log in with the new password" pass "uid=1000" with_password "$second" id
check "no login with the first password" fail "Permission denied" with_password "$first" id

boot >/dev/null
check "SSH starts after a restart" pass "start --no-block sshd.service" cat /run/systemctl.log
check "the password stays after a restart" pass "uid=1000" with_password "$second" id

sed -i 's/^system.ssh.enabled=.*/system.ssh.enabled=0/' "$SYSTEM/romakase.conf"
: >/run/systemctl.log
as_launcher "the launcher can apply the settings" pass "" "sudo -n $BIN/romakase-system-setup"
check "the setting turns SSH off" pass "stop --no-block sshd.service" cat /run/systemctl.log
sed -i 's/^system.ssh.enabled=.*/system.ssh.enabled=1/' "$SYSTEM/romakase.conf"

printf 'kids.enabled=1\nkids.pin=1000 salt key\nprofile.p2.name=Kim\nprofile.p2.kids.enabled=1\n' >>"$SYSTEM/romakase.conf"
boot >/dev/null
check "a normal start keeps the PIN of kids mode" pass "kids.pin" grep '^kids' "$SYSTEM/romakase.conf"
on_boot_partition touch "$BOOT/reset-password.txt"
boot >/tmp/reset
same "the reset file removes the password" /tmp/reset "romakase-access: removed the password and the PIN"
check "the reset file ends kids mode" fail "" grep '^[^#]*kids\.' "$SYSTEM/romakase.conf"
check "the reset file keeps the profiles" pass "profile.p2.name=Kim" grep '^profile' "$SYSTEM/romakase.conf"
check "the other settings stay" pass "ui.scheme=" grep '^ui.scheme' "$SYSTEM/romakase.conf"
check "the launcher account owns the settings" pass "romakase" stat -c %U "$SYSTEM/romakase.conf"
check "SSH is off again" pass "stop --no-block sshd.service" cat /run/systemctl.log
check "no login after the reset" fail "Permission denied" with_password "$second" id
check "the reset file is gone" fail "" test -e "$BOOT/reset-password.txt"
check "the Web Drop key is gone" fail "" test -e "$STORE/webdrop"
printf 'romakase:%s\n' "$second" | chpasswd # a saved overlay restores the old password
romakase-access apply
check "a saved overlay does not bring the password back" fail "Permission denied" with_password "$second" id

# --- An old SHARE partition, where the launcher account owns the folder -----

rm -rf "$STORE"
hash="$(openssl passwd -6 'attacker password')"
install -d -o romakase -g romakase "$STORE"
runuser -u romakase -- sh -c "echo '$hash' >$STORE/shadow"
boot >/dev/null
check "ignore a folder from the launcher account" fail "Permission denied" with_password "attacker password" id
rm -rf "$STORE"
install -d -o romakase -g romakase /userdata/fake
runuser -u romakase -- sh -c "echo '$hash' >/userdata/fake/shadow; ln -s /userdata/fake $STORE"
boot >/dev/null
check "ignore a link from the launcher account" fail "Permission denied" with_password "attacker password" id
check "the folder belongs to root" pass "root romakase 750 directory" stat -c '%U %G %a %F' "$STORE"

# --- An SSH key without a password ------------------------------------------

ssh-keygen -q -t ed25519 -N '' -f /tmp/key
install -m 0600 -o romakase -g romakase /tmp/key.pub "$SYSTEM/ssh-user/authorized_keys"
boot >/dev/null
check "SSH starts with a key" pass "start --no-block sshd.service" cat /run/systemctl.log
check "log in with the key" pass "uid=1000" ssh -p 2222 -i /tmp/key -o BatchMode=yes -o StrictHostKeyChecking=no \
  -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR romakase@localhost id

finish
