#!/bin/bash
# 段階2の1-2: OpenSSH サーバー。起動した LFS でも、chroot の中でも実行できる: bash 01-2-openssh.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/postlfs/openssh.html
# (scripts/blfs-openssh.sh を、ほかの BLFS スクリプトと同じ形にしたもの。ユーザーは 00-user.sh で作る)
#
# 本と違うところ:
# - PAM は使わない(root でログインできなくなったときの逃げ道を残すため)
# - root では SSH ログインできないようにする(本の推奨)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

install -v -g sys -m700 -d /var/lib/sshd
getent group sshd > /dev/null || groupadd -g 50 sshd
getent passwd sshd > /dev/null ||
  useradd -c 'sshd PrivSep' -d /var/lib/sshd -g sshd -s /bin/false -u 50 sshd

pkg https://ftp.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz 24fb1fb2c6ee537582c566dd9ed0e7cb << 'EOF'
./configure --prefix=/usr                            \
            --sysconfdir=/etc/ssh                    \
            --with-privsep-path=/var/lib/sshd        \
            --with-default-path=/usr/bin             \
            --with-superuser-path=/usr/sbin:/usr/bin \
            --with-pid-dir=/run
make
make install
install -v -m755    contrib/ssh-copy-id /usr/bin
install -v -m644    contrib/ssh-copy-id.1 /usr/share/man/man1
install -v -m755 -d /usr/share/doc/openssh-10.6p2
install -v -m644    INSTALL LICENCE OVERVIEW README* /usr/share/doc/openssh-10.6p2
grep -qx 'PermitRootLogin no' /etc/ssh/sshd_config ||
  echo 'PermitRootLogin no' >> /etc/ssh/sshd_config
EOF

# 起動時に sshd を動かす単位ファイル。05-lightdm.sh も同じ圧縮ファイルを使うので、
# pkg(完了の印をつける)は使わず、sshd の分だけ入れる。
UNITS=blfs-systemd-units-20251204
fetch https://www.linuxfromscratch.org/blfs/downloads/13.1-systemd/$UNITS.tar.xz 5e36b19bcc9a817051a88c4167b51030
if [ ! -e $DONE/$UNITS-sshd ]; then
  rm -rf $WORK/$UNITS-sshd
  mkdir -p $WORK/$UNITS-sshd
  tar -xf $SRC/$UNITS.tar.xz -C $WORK/$UNITS-sshd --strip-components=1
  make -C $WORK/$UNITS-sshd install-sshd
  rm -rf $WORK/$UNITS-sshd
  touch $DONE/$UNITS-sshd
fi
echo "=== ALL OK: OpenSSH ==="
