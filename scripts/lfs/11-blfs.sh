#!/bin/bash
# 段階2のデスクトップ環境を、順に作る。chroot の中の root で実行する(build-all.sh が入る)。
# 各スクリプト(scripts/blfs/)は、パッケージごとに完了の印(/var/lib/blfs-built)をつけるので、
# 途中で止まっても、同じコマンドで続きから進む。
#
# 環境変数
#   DISTRO_USER  作る一般ユーザーの名前(既定は user。パスワードは 12-image.sh で対話で決める)
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

B=/sources/blfs-scripts
for s in 00-user 01-tools 01-2-openssh \
         02-1-xlibs 02-2-pam 02-3-cmake 02-3-llvm 02-3-mesa 02-3-llvm-prune 02-4-xserver \
         03-fonts 04-1-base 04-2-gtk 04-3-xfce 05-lightdm \
         06-1-network 06-2-audio 07-japanese-input 08-firefox \
         10-services 11-branding 12-defaults 14-uefi-tools 15-installer 16-updater 17-gnupg 17-pacman 19-laptop 19-1-gpu-firmware 20-devtools 21-mozc 22-wifi 23-goose 24-licenses 25-strip 13-initramfs 18-register; do
  section "BLFS $s"
  bash $B/$s.sh
done

echo "=== ALL OK: desktop environment (BLFS) ==="
