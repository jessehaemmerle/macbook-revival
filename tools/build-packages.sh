#!/usr/bin/env bash
# Build all Revival packages into the local pacman repository out/repo (run in the dev container).
#   tools/build-packages.sh [package ...]     default: all
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
REPO=$ROOT/out/repo
ALL=(quickshell revival-ui revival-shell revival-files revival-desktop revival-installer)
PKGS=("${@:-${ALL[@]}}")
mkdir -p "$REPO"

as_builder() {
    if [[ $EUID -eq 0 ]]; then
        chown -R builder "$ROOT/packages" "$ROOT/out" "$ROOT/components"
        sudo -u builder --preserve-env=PKGDEST,SRCDEST,BUILDDIR,https_proxy,http_proxy,HTTPS_PROXY "$@"
    else
        "$@"
    fi
}

# makepkg installs build dependencies with "sudo pacman": keep proxy settings (no-op without a proxy)
if [[ $EUID -eq 0 ]]; then
    echo 'Defaults env_keep += "https_proxy http_proxy HTTPS_PROXY"' > /etc/sudoers.d/proxy
fi

export PKGDEST=$REPO SRCDEST=$ROOT/out/src BUILDDIR=$ROOT/out/build
mkdir -p "$SRCDEST" "$BUILDDIR"
for p in "${PKGS[@]}"; do
    [[ -d packages/$p ]] || { echo "skip $p (no PKGBUILD)"; continue; }
    echo "==> $p"
    # remove older builds of this package so the repo only carries the newest
    find "$REPO" -maxdepth 1 -name "$p-[0-9]*.pkg.tar.zst" -delete
    if [[ $p == quickshell ]]; then
        (cd "packages/$p" && as_builder makepkg -sf --noconfirm --needed)
    else
        (cd "packages/$p" && as_builder makepkg -df --noconfirm)
    fi
done
rm -f "$REPO"/revival.db* "$REPO"/revival.files*
repo-add -q "$REPO/revival.db.tar.gz" "$REPO"/*.pkg.tar.zst
ls -la "$REPO"
