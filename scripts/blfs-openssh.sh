#!/bin/bash
# 起動した LFS に root で実行する。OpenSSH サーバーを入れて、SSH 用の一般ユーザーを作る。
# 使い方: bash blfs-openssh.sh ユーザー名
# 画面のメッセージは英語(Linux コンソールは日本語を表示できないため)。
# ソース(openssh、blfs-systemd-units の圧縮ファイル)を同じフォルダーに置いておく。
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/postlfs/openssh.html
set -e

SSH_USER=${1:?"usage: bash blfs-openssh.sh USERNAME"}
SSH_VER=10.5p1
UNITS=blfs-systemd-units-20251204

[ "$(id -u)" = 0 ] || { echo "Run this as root"; exit 1; }
[ -e /etc/lfs-release ] || { echo "Run this on the LFS system"; exit 1; }
cd "$(dirname "$(readlink -f "$0")")"

install -v -g sys -m700 -d /var/lib/sshd
getent group sshd >/dev/null || groupadd -g 50 sshd
getent passwd sshd >/dev/null ||
  useradd -c 'sshd PrivSep' -d /var/lib/sshd -g sshd -s /bin/false -u 50 sshd

rm -rf openssh-$SSH_VER
tar -xf openssh-$SSH_VER.tar.gz
cd openssh-$SSH_VER
./configure --prefix=/usr                            \
            --sysconfdir=/etc/ssh                    \
            --with-privsep-path=/var/lib/sshd        \
            --with-default-path=/usr/bin             \
            --with-superuser-path=/usr/sbin:/usr/bin \
            --with-pid-dir=/run
make -j"$(nproc)"
make install
install -v -m755    contrib/ssh-copy-id /usr/bin
install -v -m644    contrib/ssh-copy-id.1 /usr/share/man/man1
install -v -m755 -d /usr/share/doc/openssh-$SSH_VER
install -v -m644    INSTALL LICENCE OVERVIEW README* /usr/share/doc/openssh-$SSH_VER
cd ..

# root では SSH ログインできないようにする(本の推奨)
grep -qx 'PermitRootLogin no' /etc/ssh/sshd_config ||
  echo 'PermitRootLogin no' >> /etc/ssh/sshd_config

# 起動時に sshd を動かす
rm -rf $UNITS
tar -xf $UNITS.tar.xz
make -C $UNITS install-sshd
systemctl restart sshd

id "$SSH_USER" >/dev/null 2>&1 || useradd -m -s /bin/bash "$SSH_USER"
echo
echo "=== Set a new password for $SSH_USER (typing is not shown) ==="
until passwd "$SSH_USER"; do echo "Try again"; done

systemctl is-active sshd
ip -brief address
echo "=== OK: OpenSSH ==="
