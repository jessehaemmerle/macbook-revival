#!/usr/bin/env bash
# Validates the desktop configuration (run inside the dev container as root).
set -euo pipefail
cd "$(dirname "$0")/.."
id t >/dev/null 2>&1 || useradd -m t
for f in components/revival-desktop/hypr/hyprland.lua components/revival-desktop/greetd/greeter-hyprland.lua; do
    cp "$f" /home/t/check.lua; chown t /home/t/check.lua
    out=$(sudo -u t XDG_RUNTIME_DIR=/tmp Hyprland --verify-config -c /home/t/check.lua 2>&1 | sed -n '/Config parsing result/,$p')
    echo "$f: $(echo "$out" | tail -n +3)"
    grep -q "config ok" <<<"$out" || exit 1
done
python - <<'PY'
import json, xml.dom.minidom as m
for f in ["components/revival-desktop/firefox/policies.json", "components/revival-desktop/defaults/settings.json"]:
    json.load(open(f)); print(f, "ok")
for f in ["components/revival-desktop/libreoffice/revival.xcd", "components/revival-desktop/fontconfig/50-revival.conf"]:
    m.parse(f); print(f, "ok")
PY
foot --check-config -c components/revival-desktop/skel/.config/foot/foot.ini && echo "foot.ini ok"
shellcheck components/revival-desktop/bin/* tools/*.sh && echo "shellcheck ok"
