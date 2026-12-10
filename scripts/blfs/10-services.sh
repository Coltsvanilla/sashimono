#!/bin/bash
# 段階3: 起動時に動かすサービスを設定する(段階2で、起動した LFS の上で手作業していた部分)。
# 起動した LFS でも、chroot の中でも実行できる: bash 10-services.sh
#   - ネットワークの管理を、systemd-networkd から NetworkManager に切り替える
#       (06-3-switch-network.sh は、動いているネットワークをその場で切り替えるためのもの。
#        まだ起動していない chroot の中では、単位を有効/無効にするだけでよい)
#   - sshd と LightDM を有効にする
source "$(dirname "$(readlink -f "$0")")/lib.sh"

[ -x /usr/sbin/NetworkManager ] || { echo "Run 06-1-network.sh first"; exit 1; }
[ -x /usr/bin/lightdm ]         || { echo "Run 05-lightdm.sh first"; exit 1; }
[ -x /usr/sbin/sshd ]           || { echo "Run 01-2-openssh.sh first"; exit 1; }

# 有効な単位が無いと systemctl が 1 を返す(すでに切り替えた後に、もう一度実行したとき)
OLD=$(systemctl list-unit-files 'systemd-networkd*' --state=enabled --no-legend | awk '{print $1}') || true
[ -z "$OLD" ] || systemctl disable $OLD
systemctl enable NetworkManager.service
systemctl disable NetworkManager-wait-online.service || true

systemctl enable sshd.service
systemctl enable lightdm.service

echo "=== ALL OK: services (NetworkManager, sshd, LightDM) ==="
