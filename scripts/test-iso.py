#!/usr/bin/env python3
"""Install RomakaseOS from the ISO file to a drive with Linux in QEMU, then start it.

The test holds Enter as a player does, waits for the restart, checks the
partitions, and starts the new drive without the installer. The system is up when
Web Drop answers.

--twice installs a second time, over the first RomakaseOS.
--fault iso changes one byte of the system. The installer must not touch the drive.
--fault drive makes each write fail. The installer must show the error and let the
player try again.

Usage: scripts/test-iso.py [--medium usb|cdrom] [--drive nvme|sata|virtio|emmc]
                           [--twice] [--fault iso|drive] [--size 1920x1080]
                           [--shots <folder>] [iso]

Needs qemu-system-x86_64, OVMF, sfdisk, mkfs.ext4 and /dev/kvm.
"""

import argparse
import json
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The firmware of Arch Linux, then of Debian and Ubuntu.
OVMF = next((pair for pair in [
    ("/usr/share/edk2/x64/OVMF_CODE.4m.fd", "/usr/share/edk2/x64/OVMF_VARS.4m.fd"),
    ("/usr/share/OVMF/OVMF_CODE_4M.fd", "/usr/share/OVMF/OVMF_VARS_4M.fd"),
] if os.path.exists(pair[0])), None)

parser = argparse.ArgumentParser(usage=__doc__.split("Usage: ")[1].split("\n\n")[0])
parser.add_argument("iso", nargs="?", default=os.path.join(ROOT, "out", "romakase-installer-x86_64.iso"))
parser.add_argument("--medium", choices=["usb", "cdrom"], default="usb")
parser.add_argument("--drive", choices=["nvme", "sata", "virtio", "emmc"], default="nvme")
parser.add_argument("--twice", action="store_true")
parser.add_argument("--fault", choices=["iso", "drive"])
parser.add_argument("--size", default="1920x1080")
parser.add_argument("--shots")
args = parser.parse_args()

if not OVMF:
    sys.exit("test-iso: no OVMF firmware. Install edk2-ovmf (Arch Linux) or ovmf (Debian, Ubuntu).")

work = tempfile.mkdtemp(prefix="romakase-iso-", dir=os.environ.get("TMPDIR"))
disk = os.path.join(work, "disk.img")
started = time.monotonic()


def log(text):
    print("%6.1fs  %s" % (time.monotonic() - started, text), flush=True)


class Machine:
    def __init__(self, name, video, extra):
        self.log = os.path.join(work, name + ".log")
        qmp = os.path.join(work, name + ".sock")
        width, height = args.size.split("x")
        self.process = subprocess.Popen([
            "qemu-system-x86_64", "-machine", "q35", "-m", "2G", "-smp", "1", "-enable-kvm", "-cpu", "host",
            "-drive", "if=pflash,format=raw,readonly=on,file=" + OVMF[0],
            "-drive", "if=pflash,format=raw,file=%s/vars.fd" % work,
            "-device", "%s,xres=%s,yres=%s" % (video, width, height), "-display", "none",
            "-serial", "file:" + self.log, "-qmp", "unix:%s,server=on,wait=off" % qmp,
            "-smbios", "type=11,value=io.systemd.stub.kernel-cmdline-extra=romakase.log=/dev/ttyS0",
            "-device", "qemu-xhci", "-no-reboot", *extra])
        for _ in range(100):
            try:
                self.socket = socket.socket(socket.AF_UNIX)
                self.socket.connect(qmp)
                break
            except OSError:
                time.sleep(0.05)
        self.stream = self.socket.makefile("rw")
        self.stream.readline()
        self.command("qmp_capabilities")

    @staticmethod
    def boot(name, video, extra):
        """Start a machine. On a busy computer, OVMF can stall before it reads a drive."""
        for _ in range(5):
            machine = Machine(name, video, extra)
            end = time.monotonic() + 45
            while time.monotonic() < end:
                if machine.said("BdsDxe: loading"):
                    return machine
                time.sleep(0.05)
            log("the firmware stalled, starting the machine again")
            machine.stop()
        raise SystemExit("FAIL: the firmware does not start")

    def command(self, name, **arguments):
        self.stream.write(json.dumps({"execute": name, "arguments": arguments}) + "\n")
        self.stream.flush()
        while True:
            answer = json.loads(self.stream.readline())
            if "return" in answer or "error" in answer:
                return answer

    def key(self, code, down):
        self.command("input-send-event", events=[{"type": "key", "data": {
            "down": down, "key": {"type": "qcode", "data": code}}}])

    def press(self, code, seconds=0.05):
        self.key(code, True)
        time.sleep(seconds)
        self.key(code, False)

    def shot(self, name):
        path = os.path.join(args.shots or work, name + ".png")
        self.command("screendump", filename=path, format="png")
        return path

    def said(self, text, times=1):
        with open(self.log, errors="replace") as f:
            return f.read().count(text) >= times

    def stop(self):
        self.process.kill()
        self.process.wait()


def wait(what, seconds, check):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if check():
            log(what)
            return
        time.sleep(0.05)
    raise SystemExit("FAIL: no " + what)


def damage(path):
    """Copy the ISO file and change one byte in the middle of the system."""
    copy = os.path.join(work, "damaged.iso")
    subprocess.check_call(["cp", "--reflink=auto", path, copy])
    with open(copy, "r+b") as f:
        f.seek(os.path.getsize(copy) // 2)
        byte = f.read(1)[0]
        f.seek(-1, 1)
        f.write(bytes([byte ^ 1]))
    return copy


def expect_failure(message):
    wait("the installer shows the error", 60, lambda: machine.said("screen failed"))
    assert machine.said(message), "the error does not say: " + message
    time.sleep(0.5)
    machine.shot("fault-" + args.fault)
    assert drive_start() == before, "the installer changed the drive"
    log("the drive is not changed")


def drive_start():
    with open(disk, "rb") as f:
        return f.read(4 << 20)


def make_linux_drive():
    with open(disk, "wb") as f:
        f.truncate(32 << 30)
    subprocess.run(["sfdisk", "--quiet", disk], input="label: gpt\nsize=1GiB\ntype=linux\n", text=True, check=True)
    subprocess.check_call(["mkfs.ext4", "-q", "-F", "-E", "offset=%d" % (1 << 20), disk, "1G"])


def drive_options(path, broken=False):
    if broken:
        with open(os.path.join(work, "blkdebug.conf"), "w") as f:
            f.write('[inject-error]\nevent = "write_aio"\nerrno = "5"\nonce = "off"\n')
        path = "blkdebug:%s:%s" % (f.name, path)
    return ["-drive", "if=none,id=disk,format=raw,cache=unsafe,file=" + path] + {
        "nvme": ["-device", "nvme,drive=disk,serial=romakase"],
        "sata": ["-device", "ide-hd,drive=disk,bus=ide.1"],
        "virtio": ["-device", "virtio-blk-pci,drive=disk"],
        "emmc": ["-device", "sdhci-pci", "-device", "emmc,drive=disk"],
    }[args.drive]


machine = None
medium = []
before = b""
BUS = {"nvme": "NVMe", "sata": "SATA", "virtio": "Virtual", "emmc": "eMMC"}


def install(content):
    """Install from the medium as a player does, until the computer restarts."""
    global machine
    machine = Machine.boot("install", "VGA,vgamem_mb=64",
                           [*medium, *drive_options(disk, args.fault == "drive"), "-nic", "none"])

    wait("the installer is on the screen", 120, lambda: machine.said("installer: display"))
    if args.fault == "iso":
        expect_failure("The installer stick is damaged")
        print("PASS (damaged ISO file)")
        raise SystemExit(0)
    wait("the drive list is on the screen", 60, lambda: machine.said("screen choose"))
    assert machine.said("GB %s, %s" % (BUS[args.drive], content)), "the list does not name " + content
    time.sleep(0.5)
    machine.shot("1-choose")
    machine.press("ret")
    wait("the question is on the screen", 15, lambda: machine.said("screen confirm"))
    machine.press("ret", 0.4)  # a short press must not start the installation
    time.sleep(1.2)
    assert not machine.said("screen install"), "a short press erased the drive"
    machine.key("ret", True)
    wait("the installation starts", 15, lambda: machine.said("screen install"))
    machine.key("ret", False)
    if args.fault == "drive":
        expect_failure("Could not write the partition table. The drive can be defective")
        machine.press("ret")
        wait("the player can try again", 20, lambda: machine.said("screen choose", 2))
        time.sleep(1)
        assert not machine.said("screen failed", 2), "the old error came back"
        print("PASS (drive with write errors)")
        raise SystemExit(0)
    begin = time.monotonic()
    time.sleep(1)
    machine.shot("2-install")
    # QEMU writes about 2 MB/s to an emulated eMMC drive.
    wait("the installation is complete", 900 if args.drive == "emmc" else 180, lambda: machine.said("screen done"))
    log("the installation took %.1f seconds" % (time.monotonic() - begin))
    with open(machine.log, errors="replace") as f:
        print("".join("         " + line for line in f if line.startswith("installer: ") and line[11].isdigit()), end="")
    time.sleep(1)
    machine.shot("3-done")
    wait("the computer restarts without a key", 40, lambda: machine.process.poll() is not None)


try:
    shutil.copy(OVMF[1], work + "/vars.fd")
    os.chmod(work + "/vars.fd", 0o600)
    make_linux_drive()
    before = drive_start()
    medium = ["-drive", "if=none,id=medium,format=raw,readonly=on,file=" + (damage(args.iso) if args.fault == "iso" else args.iso)]
    medium += ["-device", "usb-storage,drive=medium,bootindex=0"] if args.medium == "usb" else \
              ["-device", "ide-cd,drive=medium,bus=ide.0,bootindex=0"]
    install("Linux")
    if args.twice:
        install("RomakaseOS")
        # The list before the change has the old entry, and the list after it has the new one.
        assert not machine.said("* RomakaseOS", 3), "the firmware has two entries for RomakaseOS"

    layout = json.loads(subprocess.check_output(["sfdisk", "--json", disk]))["partitiontable"]
    first, second = layout["partitions"]
    assert layout["label"] == "gpt" and (first["name"], second["name"]) == ("ROMAKASE", "SHARE"), layout
    assert first["start"] == 2048 and first["size"] == 1536 * 2048, layout
    assert second["size"] * 512 > 30 << 30, "SHARE does not fill the drive"
    log("the partitions are correct")

    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        port = s.getsockname()[1]
    machine = Machine.boot("start", "virtio-vga", [*drive_options(disk),
                                                   "-nic", "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:%d-:80" % port])

    def web_drop_answers():
        try:
            urllib.request.urlopen("http://127.0.0.1:%d/" % port, timeout=1)
        except urllib.error.HTTPError:
            pass
        except OSError:
            return False
        return True

    wait("the firmware starts the new boot entry", 60, lambda: machine.said('"RomakaseOS"'))
    wait("the new system is up", 180, web_drop_answers)
    time.sleep(3)
    machine.shot("4-romakase")
    print("PASS (%s, %s, %s)" % (args.medium, args.drive, args.size))
except BaseException as error:
    if isinstance(error, SystemExit) and error.code == 0:
        raise
    if machine and machine.process.poll() is None:
        machine.shot("failed")
    if machine and os.path.exists(machine.log):
        with open(machine.log, errors="replace") as f:
            sys.stderr.write("".join(f.readlines()[-40:]))
    raise
finally:
    if machine and machine.process.poll() is None:
        machine.stop()
    shutil.rmtree(work)
