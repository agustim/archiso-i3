#!/usr/bin/bash
iso_name="arch-gnome"
iso_label="ARCH_GNOME"
iso_publisher="Arch Linux Live"
iso_application="Arch Linux Live ISO with GNOME"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
quiet="n"
work_dir="workdir"
out_dir="out"
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
#airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '64M')
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15')

file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/usr/local/bin/add-user-carme.sh"]="0:0:755"
  ["/usr/local/bin/enable-systemd.sh"]="0:0:755"
  ["/usr/local/bin/gnome-profile-export.sh"]="0:0:755"
  ["/usr/local/bin/gnome-profile-apply.sh"]="0:0:755"
)
