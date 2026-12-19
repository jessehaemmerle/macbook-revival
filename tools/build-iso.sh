#!/usr/bin/env bash
# Build the Revival OS ISO into out/ (run as root in the dev container or CI; needs out/repo).
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
[[ -f out/repo/revival.db.tar.gz ]] || { echo "out/repo fehlt – zuerst tools/build-packages.sh" >&2; exit 1; }
work=$(mktemp -d /tmp/revival-iso.XXXX)
cp -a iso "$work/profile"
sed -i "s|@REPO@|$ROOT/out/repo|" "$work/profile/pacman.conf"
mkarchiso -v -r -w "$work/work" -o "$ROOT/out" "$work/profile"
rm -rf "$work"
ls -la out/*.iso
