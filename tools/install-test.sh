#!/usr/bin/env bash
# End-to-end installer test in QEMU (run as root in the dev container):
#  1. a 40 GB virtual disk laid out like a Mac: EFI + "APFS" (macOS stand-in) + FAT partition for Revival
#  2. boot the ISO, open a terminal with ⌘⌥T, run revival-install unattended (script on a 2nd disk)
#  3. boot the installed system from disk, screenshot the login screen, log in, screenshot the desktop
#  4. check that the APFS partition and the ESP's other files are untouched
# usage: tools/install-test.sh out/revival-os-*.iso shots/install
set -euo pipefail
command -v mcopy >/dev/null || pacman -S --noconfirm --needed mtools >/dev/null   # FAT access without mounting
iso=$1; prefix=${2:-shots/install}
work=$(mktemp -d /tmp/revival-it.XXXX)
mkdir -p "$(dirname "$prefix")"
code=/usr/share/edk2/x64/OVMF_CODE.4m.fd; cp /usr/share/edk2/x64/OVMF_VARS.4m.fd "$work/vars.fd"
accel=(-accel tcg); scale=3
[[ -w /dev/kvm ]] && { accel=(-enable-kvm -cpu host); scale=1; }

# --- target disk
disk=$work/disk.raw
truncate -s 40G "$disk"
sfdisk -q "$disk" <<'PARTS'
label: gpt
size=300MiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name="EFI System Partition"
size=4GiB,  type=7C3457EF-0000-11AA-AA11-00306543ECAC, name="Macintosh HD"
type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="REVIVAL"
PARTS
# Containers get no /dev/loopNpM nodes, so map each partition with its own offset loop device.
part() {   # part DISK N → loop device for partition N
    losetup -f --show -o "$(offset "$1" "$2")" --sizelimit "$(sfdisk -J "$1" | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][int(sys.argv[1])-1]["size"]*512)' "$2")" "$1"
}
offset() { sfdisk -J "$1" | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][int(sys.argv[1])-1]["start"]*512)' "$2"; }
p1=$(part "$disk" 1); p2=$(part "$disk" 2); p3=$(part "$disk" 3)
mkfs.fat -F32 -n EFI "$p1" >/dev/null
mkfs.fat -F32 -n REVIVAL "$p3" >/dev/null
dd if=/dev/urandom of="$p2" bs=1M count=8 status=none        # recognisable macOS stand-in
apfs_sum=$(head -c 8M "$p2" | sha256sum)
losetup -d "$p1" "$p2" "$p3"
esp="$disk@@$(offset "$disk" 1)"
echo mac > "$work/keep.txt"
mmd -i "$esp" ::EFI ::EFI/APPLE; mcopy -i "$esp" "$work/keep.txt" ::EFI/APPLE/keep.txt

# --- script disk (FAT) with the unattended install command
data=$work/data.img
truncate -s 64M "$data"; mkfs.fat -n TESTDATA "$data" >/dev/null
cat > "$work/t" <<'SCRIPT'
#!/bin/bash
REVIVAL_TARGET=/dev/vda3 REVIVAL_FULLNAME="Test Nutzer" REVIVAL_USER=test REVIVAL_PASSWORD=test \
REVIVAL_HOSTNAME=revival-vm REVIVAL_TIMEZONE=Europe/Vienna REVIVAL_CONFIRM=INSTALLIEREN \
  /usr/bin/revival-install > /srv/install.log 2>&1
echo "EXIT=$?" >> /srv/install.log
sync; umount /srv; poweroff
SCRIPT
mcopy -i "$data" "$work/t" ::t

mon=$work/mon
qemu() {   # qemu NAME extra-args...
    local name=$1; shift
    qemu-system-x86_64 "${accel[@]}" -m 4096 -smp 4 -machine q35 \
        -drive if=pflash,format=raw,readonly=on,file="$code" -drive if=pflash,format=raw,file="$work/vars.fd" \
        -drive file="$disk",format=raw,if=virtio -vga std -display none \
        -device virtio-net,netdev=n -netdev user,id=n \
        -chardev "socket,id=s0,path=$work/serial-$name,server=on,wait=off,logfile=$prefix-$name-serial.log" -serial chardev:s0 \
        -monitor unix:"$mon",server,nowait "$@" > "$prefix-$name-qemu.log" 2>&1 &
    QEMU=$!; sleep 2
}
mon_cmd() {
    if ! kill -0 "$QEMU" 2>/dev/null; then
        wait "$QEMU"; echo "QEMU is gone (exit $?) before: $1" >&2; cat "$prefix"-*-qemu.log >&2; exit 1
    fi
    python3 - "$mon" "$1" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.recv(4096)
s.sendall((sys.argv[2] + "\n").encode()); time.sleep(0.25); s.close()
PY
}
shot() { kill -0 "$QEMU" 2>/dev/null || { echo "(no screenshot $1: VM already off)"; return 0; }; mon_cmd "screendump $work/s.ppm"; sleep 2; python3 -c "from PIL import Image; import sys; Image.open(sys.argv[1]).save(sys.argv[2])" "$work/s.ppm" "$prefix-$1.png"; echo "screenshot $prefix-$1.png"; }
# type text on a German (de-mac) keyboard: y/z swapped, / = shift-7, ; = shift-comma, - = slash key
type_de() {
    local s=$1 i c k
    for (( i = 0; i < ${#s}; i++ )); do
        c=${s:i:1}
        case $c in
            ' ') k="spc" ;; '/') k="shift-7" ;; ';') k="shift-comma" ;; '-') k="slash" ;; '.') k="dot" ;;
            y) k=z ;; z) k=y ;; [a-x0-9]) k=$c ;; *) echo "cannot type '$c'" >&2; return 1 ;;
        esac
        mon_cmd "sendkey $k 20"   # short hold: the slow emulated guest would otherwise auto-repeat
    done
    mon_cmd "sendkey ret"
}
# type text into GRUB (GRUB reads the keyboard itself with a US layout and no key repeat issues)
type_us() {
    local s=$1 i c k
    for (( i = 0; i < ${#s}; i++ )); do
        c=${s:i:1}
        case $c in
            ' ') k="spc" ;; '/') k="slash" ;; '=') k="equal" ;; '"') k="shift-apostrophe" ;; "'") k="apostrophe" ;;
            '.') k="dot" ;; '-') k="minus" ;; '_') k="shift-minus" ;; ';') k="semicolon" ;; [a-z0-9]) k=$c ;;
            *) echo "cannot type '$c'" >&2; return 1 ;;
        esac
        mon_cmd "sendkey $k"
    done
}
wait_exit() { local t=$1; for (( i = 0; i < t; i += 10 )); do kill -0 "$QEMU" 2>/dev/null || return 0; sleep 10; done; return 1; }

# serial console: send a line, or wait until the console output contains a text
serial() {   # serial NAME "text to send"  |  serial NAME --wait "expected" TIMEOUT
    python3 - "$work/serial-$1" "${@:2}" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.settimeout(1)
if sys.argv[2] == "--wait":
    want, end, buf = sys.argv[3].encode(), time.time() + float(sys.argv[4]), b""
    s.sendall(b"\r")
    while time.time() < end:
        try:
            buf += s.recv(65536)
        except socket.timeout:
            s.sendall(b"\r")
        if want in buf:
            sys.exit(0)
    sys.exit(1)
s.sendall(sys.argv[2].encode() + b"\r"); time.sleep(1)
PY
}

echo "== 1. live boot with a serial console; the installer is started over it"
qemu live -cdrom "$iso" -boot d -drive file="$data",format=raw,if=virtio
for (( i = 0; i < 600; i++ )); do grep -q "GNU GRUB" "$prefix-live-serial.log" 2>/dev/null && break; sleep 1; done
mon_cmd "sendkey e"                      # stop the countdown and edit "Revival OS starten"
sleep 2; for _ in 1 2 3; do mon_cmd "sendkey down"; done; mon_cmd "sendkey end"   # setparams, (empty), set gfxpayload, → linux
type_us " console=tty0 console=ttys0"   # ttyS0 (uppercase S via shift below)
mon_cmd "sendkey left"; mon_cmd "sendkey backspace"; mon_cmd "sendkey shift-s"; mon_cmd "sendkey end"
sleep 1; shot live-grub
mon_cmd "sendkey ctrl-x"
serial live --wait "login:" $(( 300 * scale )) || { shot live-no-login; echo "no serial login prompt" >&2; exit 1; }
serial live "revival-live"
serial live --wait "$ " 60 || true
shot live-desktop
serial live "sudo mount /dev/vdb /srv && sudo bash /srv/t"
sleep 30; shot live-installing
echo "== 2. waiting for the installer (VM powers off when done)"
wait_exit $(( 1500 * scale )) || { shot install-timeout; kill "$QEMU"; echo "installer timed out" >&2; exit 1; }

mcopy -n -i "$data" ::install.log "$prefix-install.log" || echo "no install.log on the data disk" > "$prefix-install.log"
tail -40 "$prefix-install.log"
grep -q "EXIT=0" "$prefix-install.log" || { echo "installer failed" >&2; exit 1; }

echo "== 3. boot the installed system"
qemu installed
sleep $(( 110 * scale )); shot installed-greeter
type_de "test"; sleep $(( 60 * scale )); shot installed-desktop
kill "$QEMU"; wait "$QEMU" 2>/dev/null || true

echo "== 4. macOS stand-in and EFI untouched?"
p2=$(part "$disk" 2)
if [[ $(head -c 8M "$p2" | sha256sum) == "$apfs_sum" ]]; then echo "APFS partition unchanged"; else echo "APFS CHANGED" >&2; exit 1; fi
losetup -d "$p2"
mdir -/ -b -i "$esp" ::EFI
if grep -q mac <<<"$(mtype -i "$esp" ::EFI/APPLE/keep.txt)"; then echo "ESP files kept"; else echo "ESP FILES LOST" >&2; exit 1; fi
rm -rf "$work"
