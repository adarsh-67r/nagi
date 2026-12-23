#!/usr/bin/env bash
# archiso settings for the nagi live ISO (read by mkarchiso).
# shellcheck disable=SC2034

iso_name="nagi"
iso_label="NAGI_$(date +%Y%m)"
iso_publisher="nagi <https://github.com/nagi-hq/nagi>"
iso_application="nagi live"
iso_version="$(date +%Y.%m.%d)"
install_dir="nagi"
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' "${ZSTD_LEVEL:-19}" '-b' '1M')
# archiso keeps changes in 256 MB of RAM by default, too little for a desktop.
kernel_params_x86_64="quiet loglevel=3 cow_spacesize=50%"
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/sudoers.d/live"]="0:0:440"
)
