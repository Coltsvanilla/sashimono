#!/bin/bash
# 段階4の5: インストーラー(sashimono-install)を /usr/sbin に入れる。起動した LFS でも、chroot の中でも実行できる。
# 本体は config/installer/sashimono-install(使い方は、ファイルの先頭と docs/stage4-iso.md)。
# 動かすには、14-uefi-tools.sh の部品(GRUB の UEFI 版、dosfstools、rsync)が要る。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/installer/sashimono-install" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/installer not found ==="; exit 1; }

for c in sfdisk wipefs lsblk mkfs.ext4 mkswap mkfs.vfat rsync grub-install efibootmgr; do
  command -v $c > /dev/null || { echo "=== NG: $c is missing (run 14-uefi-tools.sh first) ==="; exit 1; }
done
[ -e /usr/lib/grub/x86_64-efi/linux.mod ] || { echo "=== NG: GRUB for UEFI is missing (run 14-uefi-tools.sh first) ==="; exit 1; }

bash -n "$CONF/installer/sashimono-install" || { echo "=== NG: syntax error in sashimono-install ==="; exit 1; }
install -m755 "$CONF/installer/sashimono-install" /usr/sbin/sashimono-install
echo "=== ALL OK: installer (/usr/sbin/sashimono-install) ==="
