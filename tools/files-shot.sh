#!/usr/bin/env bash
# Screenshot of Dateien with a populated demo home. Usage: tools/files-shot.sh OUT.png [view] [subdir]
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1; sub=${3:-}   # $2 (view) is read from REVIVAL_FILES_VIEW
HOME=$(mktemp -d); export HOME
mkdir -p "$HOME"/{Schreibtisch,Dokumente/Projekte,Downloads,Bilder,Musik,Videos}
printf '# Einkaufsliste\n- Milch\n- Brot\n- Äpfel\n' > "$HOME/Dokumente/Notizen.md"
for f in "Firmenbericht 2026.odt" "Budget.ods" "Präsentation.odp" "Lebenslauf.pdf"; do head -c 24000 /dev/urandom > "$HOME/Dokumente/$f"; done
python - "$HOME/Bilder" <<'PY'
import sys
from PIL import Image, ImageDraw
for i, (a, b) in enumerate([((91,140,255),(178,91,255)), ((255,140,90),(255,90,160)), ((60,200,140),(40,120,220))]):
    im = Image.new("RGB", (480, 320)); d = ImageDraw.Draw(im)
    for x in range(480):
        t = x / 479; d.line([(x, 0), (x, 320)], fill=tuple(int(a[k] + (b[k]-a[k])*t) for k in range(3)))
    im.save(f"{sys.argv[1]}/Urlaub {i+1}.jpg", quality=85)
PY
echo '{"darkMode": '"${DARK:-true}"'}' > /dev/null
export QML_IMPORT_PATH=$PWD/components/revival-ui PYTHONPATH=$PWD/components/revival-files
SHOT_SIZE=1280x800 SHOT_WAIT=${SHOT_WAIT:-5} tools/shot.sh "$out" -- python -m revival_files "$HOME/$sub"
