#!/bin/bash
# 段階2の6-1: NetworkManager と、パネルに出るネットワークの操作画面。
# 起動した LFS で実行する: sudo bash 06-1-network.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/basicnet/networkmanager.html と各依存ページ
#
# ここでは入れるだけで、ネットワークの管理は切り替えない(06-3 で切り替える)。
#
# 本と違うところ:
# - 暗号には nss でなく GnuTLS を使う。nmtui(newt が必要)は作らない
# - 名前解決は今の systemd-resolved のまま使う(dns=none にしない)
# - Wi-Fi(wpa_supplicant)と、パスワードの保管(gnome-keyring)は後で入れる
# - GTK 4 版、Vala、API 文書は作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

pkg http://libndp.org/files/libndp-1.9.tar.gz 9d486750569e7025e5d0afdcc509b93c << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static
make
make install
EOF

# Python から GObject を扱う部品(NetworkManager のビルドに必要。後で ibus も使う)
pkg https://github.com/pygobject/pycairo/releases/download/v1.29.1/pycairo-1.29.1.tar.gz fc7c3b4104e88df7dea34af4314b9d12 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/pygobject/3.56/pygobject-3.56.3.tar.gz 7fe8fa9ff801a010eca0f0c79f59232b << 'EOF'
mv -v tests/test_gdbus.py tests/test_gdbus.py.nouse
mv -v tests/test_overrides_gtk.py tests/test_overrides_gtk.py.nouse
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release
ninja
ninja install
EOF

pkg https://gitlab.freedesktop.org/NetworkManager/NetworkManager/-/releases/1.58.1/downloads/NetworkManager-1.58.1.tar.xz 7b06b1dd7b56adffc1dbbf3d04bedf8e << 'EOF'
grep -rl '^#!.*python$' | xargs sed -i '1s/python/&3/'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D libaudit=no -D nmtui=false -D ovs=false -D ppp=false \
      -D nbft=false -D selinux=false -D qt=false -D session_tracking=systemd -D nm_cloud_setup=false \
      -D clat=false -D modem_manager=false -D crypto=gnutls -D vapi=false -D tests=no -D man=false
ninja
ninja install
# マニュアルは作らず、同梱の完成済みのものを入れる(本と同じ)
for file in ../man/*.[1578]; do install -D -m644 $file -t /usr/share/man/man${file##*.}; done
EOF

pkg https://download.gnome.org/sources/libsecret/0.21/libsecret-0.21.7.tar.xz 7a938a802a3c17df441fbd0358866e99 << 'EOF'
mkdir bld
cd bld
meson setup .. --prefix=/usr --buildtype=release -D gtk_doc=false -D manpage=false -D vapi=false
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/gcr/3.41/gcr-3.41.2.tar.xz 40a754ba44d5e95e4d07656d6302900c << 'EOF'
sed '/ssh.add/d; /ssh.agent/d' -i meson.build
sed -i 's:"/desktop:"/org:' schema/*.xml
mkdir build
cd build
# GnuPG は入れていない。PGP 鍵を扱うときだけ使うので、場所を指定してビルドだけ通す
# introspection を有効にすると Vala が必要になるので無効にする
meson setup .. --prefix=/usr --buildtype=release -D gtk_doc=false -D ssh_agent=false -D gpg_path=/usr/bin/gpg \
      -D introspection=false
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/libnma/1.10/libnma-1.10.6.tar.xz 71c7ce674fea1fae8f1368a7fcb6ff43 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D gtk_doc=false -D libnma_gtk4=false \
      -D mobile_broadband_provider_info=false -D vapi=false
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/network-manager-applet/1.34/network-manager-applet-1.34.0.tar.xz 83ff059aff3a691766d5f0079209e5af << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D appindicator=no -D selinux=false -D team=false -D wwan=false
ninja
ninja install
EOF

# --- 設定
install -d -m755 /etc/NetworkManager/conf.d
cat > /etc/NetworkManager/NetworkManager.conf << 'EOF'
[main]
plugins=keyfile
EOF
cat > /etc/NetworkManager/conf.d/polkit.conf << 'EOF'
[main]
auth-polkit=true
EOF

# netdev グループのユーザーは、パスワードなしで接続を操作できる
getent group netdev > /dev/null || groupadd -g 86 netdev
if [ -n "$SUDO_USER" ]; then
  usermod -a -G netdev "$SUDO_USER"
fi
cat > /usr/share/polkit-1/rules.d/org.freedesktop.NetworkManager.rules << 'EOF'
polkit.addRule(function(action, subject) {
    if (action.id.indexOf("org.freedesktop.NetworkManager.") == 0 && subject.isInGroup("netdev")) {
        return polkit.Result.YES;
    }
});
EOF
chmod 644 /etc/NetworkManager/NetworkManager.conf /etc/NetworkManager/conf.d/polkit.conf \
          /usr/share/polkit-1/rules.d/org.freedesktop.NetworkManager.rules

for f in /usr/sbin/NetworkManager /usr/bin/nmcli /usr/bin/nm-applet /usr/bin/nm-connection-editor; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: NetworkManager ==="
