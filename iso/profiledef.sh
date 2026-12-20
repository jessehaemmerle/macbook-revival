#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="revival-os"
iso_label="REVIVAL_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Revival OS <https://github.com/jessehaemmerle/macbook-revival>"
iso_application="Revival OS – Live- und Installationsmedium für MacBooks mit T2-Chip"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="revival"
buildmodes=('iso')
bootmodes=('uefi.grub')            # T2 Macs boot UEFI only
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--long' '-19')
file_permissions=(
  ["/usr/local/bin/revival-live-setup"]="0:0:755"
)
