#!/usr/bin/env bash
# Headless screenshot of a Wayland client running under sway (no GPU needed).
#   tools/shot.sh OUT.png -- command args...
# Env: SHOT_SIZE (default 1280x800), SHOT_WAIT seconds (default 6), SHOT_PRE: shell
# snippet run after the client started (e.g. IPC calls), SHOT_STRICT=1 fails on QML warnings.
set -euo pipefail
out=$1; shift; [[ ${1:-} == -- ]] && shift
size=${SHOT_SIZE:-1280x800}
run=$(mktemp -d); chmod 700 "$run"
export XDG_RUNTIME_DIR=$run WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software LIBGL_ALWAYS_SOFTWARE=1
cat > "$run/sway.conf" <<CONF
output HEADLESS-1 resolution $size scale 1
default_border none
CONF
sway -c "$run/sway.conf" >"$run/sway.log" 2>&1 &
sway_pid=$!
for _ in $(seq 50); do ls "$run"/wayland-* >/dev/null 2>&1 && break; sleep 0.1; done
for s in "$run"/wayland-?; do WAYLAND_DISPLAY=$(basename "$s"); break; done; export WAYLAND_DISPLAY
"$@" >"$run/client.log" 2>&1 &
client=$!
sleep "${SHOT_WAIT:-6}"
if [[ -n ${SHOT_PRE:-} ]]; then bash -c "$SHOT_PRE" >>"$run/client.log" 2>&1 || true; sleep "${SHOT_PRE_WAIT:-2}"; fi
grim "$out"
kill $client 2>/dev/null || true; sleep 0.3; kill $sway_pid 2>/dev/null || true
cp "$run/client.log" "${out%.png}.log"
echo "screenshot: $out  (log: ${out%.png}.log)"
if [[ ${SHOT_STRICT:-0} == 1 ]] && grep -Ei '(WARN|ERROR).*(qml|qrc|file:)|ReferenceError|TypeError' "${out%.png}.log"; then
  echo "QML warnings found" >&2; exit 1
fi
