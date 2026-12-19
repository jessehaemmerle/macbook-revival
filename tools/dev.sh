#!/usr/bin/env bash
# Run a command inside the Revival OS dev container (Arch Linux), repo mounted at /src.
#   tools/dev.sh make test
# Honors HTTPS_PROXY and an extra CA bundle in REVIVAL_EXTRA_CA (for proxied networks).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
IMAGE=${REVIVAL_IMAGE:-revival-dev}
if ! docker image inspect "$IMAGE" >/dev/null 2>&1 || [[ ${REVIVAL_REBUILD:-0} == 1 ]]; then
  ctx=$(mktemp -d)
  ca=none
  if [[ -n ${REVIVAL_EXTRA_CA:-} ]]; then cp "$REVIVAL_EXTRA_CA" "$ctx/extra.crt"; ca=extra.crt; fi
  docker build --network host --build-arg EXTRA_CA=$ca \
    --build-arg https_proxy="${HTTPS_PROXY:-}" --build-arg http_proxy="${HTTPS_PROXY:-}" \
    -t "$IMAGE" -f "$ROOT/tools/devenv/Dockerfile" "$ctx"
  rm -rf "$ctx"
fi
tty=(); [[ -t 0 ]] && tty=(-it)
mkdir -p "$ROOT/out/pacman-cache"   # keeps downloaded packages between runs
exec docker run --rm "${tty[@]}" --network host --privileged \
  -e https_proxy="${HTTPS_PROXY:-}" -e http_proxy="${HTTPS_PROXY:-}" -e HTTPS_PROXY="${HTTPS_PROXY:-}" \
  -v "$ROOT/out/pacman-cache:/var/cache/pacman/pkg" -v "$ROOT:/src" -w /src "$IMAGE" "$@"
