#!/usr/bin/env bash
# Screenshot of revival-shell under headless sway. Usage: tools/shell-shot.sh OUT.png [ipc calls...]
# Each extra argument is "target function", called after startup (e.g. "launcher toggle").
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1; shift
pre=""
for c in "$@"; do pre+="qs -p components/revival-shell ipc call $c; "; done
export QML_IMPORT_PATH=$PWD/components/revival-ui
export HOME=${SHOT_HOME:-$(mktemp -d)}
mkdir -p "$HOME"/{Dokumente,Bilder,Downloads} "$HOME/.local/share"; cp -r tests/fixtures/applications "$HOME/.local/share/"; touch "$HOME/Dokumente/Firmenbericht 2026.odt" "$HOME/Dokumente/Finanzen.ods"
SHOT_PRE="$pre" exec dbus-run-session -- tools/shot.sh "$out" -- qs -p components/revival-shell
