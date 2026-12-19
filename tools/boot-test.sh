#!/usr/bin/env bash
# Boot the ISO in QEMU (UEFI), wait for the live desktop and save screenshots + serial log.
#   tools/boot-test.sh out/revival-os-*.iso shots/boot     (BOOT_WAIT seconds, default 240 with KVM)
set -euo pipefail
iso=$1; prefix=${2:-shots/boot}
mkdir -p "$(dirname "$prefix")"
code=""; vars=""
for c in /usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd; do [[ -f $c ]] && { code=$c; break; }; done
for v in /usr/share/edk2/x64/OVMF_VARS.4m.fd /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/OVMF/OVMF_VARS.fd; do [[ -f $v ]] && { vars=$v; break; }; done
[[ -n $code && -n $vars ]] || { echo "OVMF not found" >&2; exit 1; }
cp "$vars" /tmp/revival-vars.fd
accel=(-accel tcg); wait=${BOOT_WAIT:-900}
if [[ -w /dev/kvm ]]; then accel=(-enable-kvm -cpu host); wait=${BOOT_WAIT:-240}; fi
mon=/tmp/revival-qemu.mon; rm -f "$mon"
qemu-system-x86_64 "${accel[@]}" -m 4096 -smp 4 -machine q35 \
    -drive if=pflash,format=raw,readonly=on,file="$code" -drive if=pflash,format=raw,file=/tmp/revival-vars.fd \
    -cdrom "$iso" -boot d -vga std -display none -serial file:"$prefix-serial.log" \
    -device virtio-net,netdev=n -netdev user,id=n -device intel-hda -device hda-duplex \
    -monitor unix:"$mon",server,nowait &
qemu=$!
sleep 3
kill -0 $qemu 2>/dev/null || { echo "QEMU did not start" >&2; exit 1; }
trap 'kill $qemu 2>/dev/null || true' EXIT
shot() { python3 - "$mon" "$1" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.recv(4096)
s.sendall(f"screendump {sys.argv[2]}\n".encode()); time.sleep(2); s.close()
PY
}
step=$(( wait / 4 ))
for i in 1 2 3 4; do
    sleep "$step"
    kill -0 $qemu 2>/dev/null || { echo "QEMU exited early" >&2; break; }
    shot "$prefix-$i.ppm" || true
    echo "screenshot $i after $(( i * step ))s"
done
for f in "$prefix"-*.ppm; do
    python3 -c "from PIL import Image; import sys; Image.open(sys.argv[1]).save(sys.argv[1][:-4] + '.png')" "$f" 2>/dev/null \
        || convert "$f" "${f%.ppm}.png" 2>/dev/null || true
done
ls -la "$prefix"*
