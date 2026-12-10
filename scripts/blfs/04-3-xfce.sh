#!/bin/bash
# 段階2の4-3: Xfce 本体と端末。
# 起動した LFS で実行する: sudo bash 04-3-xfce.sh (先に 04-1 と 04-2)
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/xfce/ の各ページ
#
# 本と違うところ:
# - 通知、電源管理、サムネイル、自動マウントは後で入れる(xfce4-notifyd、power-manager、
#   tumbler、thunar-volman、polkit を省く)
# - VTE は GTK 3 だけに対応させる(GTK 4 と ICU なし)
# - 日本語の画面にするため、~/.xinitrc で LANG=ja_JP.UTF-8 を指定する
source "$(dirname "$(readlink -f "$0")")/lib.sh"

MESON_BUILD=$'mkdir build\ncd build\nmeson setup --prefix=/usr --buildtype=release ..\nninja\nninja install'
CMAKE_BUILD=$'mkdir build\ncd build\ncmake -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_INSTALL_LIBDIR=/usr/lib -D CMAKE_BUILD_TYPE=Release -D BUILD_SHARED_LIBS=ON -G Ninja $CMAKE_EXTRA ..\nninja\nninja install'
XFCE_BUILD=$'./configure --prefix=/usr --sysconfdir=/etc\nmake\nmake install'
XFCE=https://archive.xfce.org/src/xfce

pkg https://download.gnome.org/sources/libgudev/238/libgudev-238.tar.xz 46da30a1c69101c3a13fa660d9ab7b73 <<< "$MESON_BUILD"

pkg https://github.com/vcrhonek/hwdata/archive/v0.410/hwdata-0.410.tar.gz 07f1de937ff5b830280f6157221164eb << 'EOF'
./configure --prefix=/usr --disable-blacklist
make install
EOF

pkg https://gitlab.freedesktop.org/emersion/libdisplay-info/-/releases/0.4.0/downloads/libdisplay-info-0.4.0.tar.xz af9f07493bd5ff560a98b95ea4c5c129 <<< "$MESON_BUILD"

# --- 端末の部品(VTE)
pkg https://github.com/fastfloat/fast_float/archive/v8.2.10/fast_float-8.2.10.tar.gz ddcf64ffe15f1e1ed964a355db7a04f3 <<< "$CMAKE_BUILD"
CMAKE_EXTRA="-D FMT_TEST=OFF" pkg https://github.com/fmtlib/fmt/archive/12.2.0/fmt-12.2.0.tar.gz 7be257d8bfad55bc9eabb1288ad895be <<< "$CMAKE_BUILD"
pkg https://github.com/simdutf/simdutf/archive/v9.0.0/simdutf-9.0.0.tar.gz a20af35e2a7c9737d97b7beae96e7146 <<< "$CMAKE_BUILD"

# GnuTLS がないと、端末が「暗号化せずに書き込む」と毎回警告する
pkg https://ftpmirror.gnu.org/nettle/nettle-4.0.tar.gz 144401453f9f35e53938bcacfc59800e << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
chmod -v 755 /usr/lib/libhogweed.so /usr/lib/libnettle.so
EOF

pkg https://www.gnupg.org/ftp/gcrypt/gnutls/v3.8/gnutls-3.8.14.tar.xz 03120af35e75d2d218acc0d494b10505 << 'EOF'
./configure --prefix=/usr --docdir=/usr/share/doc/gnutls-3.8.14 --with-default-trust-store-pkcs11="pkcs11:"
make
make install
EOF

pkg https://gitlab.gnome.org/GNOME/vte/-/archive/0.84.1/vte-0.84.1.tar.gz 9733f0218f72051999e42725fe5fbaa8 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D gtk4=false -D gnutls=true -D icu=false -D vapi=false
ninja
ninja install
rm -v /etc/profile.d/vte.*
EOF

# --- Xfce
pkg $XFCE/libxfce4util/4.20/libxfce4util-4.20.1.tar.bz2 8e30b7735333f74d80c379e15d9da145 <<< "$XFCE_BUILD"
pkg $XFCE/xfconf/4.20/xfconf-4.20.0.tar.bz2 ca596ff0a9be7fa655bb09cb05458644 <<< "$XFCE_BUILD"
pkg $XFCE/libxfce4ui/4.20/libxfce4ui-4.20.2.tar.bz2 ce54074a9ed7964b4a3274e8ac74d949 <<< "$XFCE_BUILD"
pkg $XFCE/exo/4.20/exo-4.20.0.tar.bz2 f059ec3d8686d4b322c42d19ebec0366 <<< "$XFCE_BUILD"
pkg $XFCE/garcon/4.20/garcon-4.20.0.tar.bz2 fe17e9cb15a62013e0086183a446e89e <<< "$XFCE_BUILD"
pkg https://download.gnome.org/sources/libwnck/43/libwnck-43.3.tar.xz 61938ba1c41f38c9c12033aca5706598 <<< "$MESON_BUILD"
# xsltproc は xfce4-dev-tools が必要とする
pkg https://download.gnome.org/sources/libxslt/1.1/libxslt-1.1.45.tar.xz 84bb3f6ba7f5ee98af5dcd72e828c73e << 'EOF'
./configure --prefix=/usr --disable-static --without-python --docdir=/usr/share/doc/libxslt-1.1.45
make
make install
EOF

pkg $XFCE/xfce4-dev-tools/4.20/xfce4-dev-tools-4.20.0.tar.bz2 bea58046e67b4274c022fcff893fa350 <<< "$XFCE_BUILD"

pkg $XFCE/libxfce4windowing/4.20/libxfce4windowing-4.20.7.tar.bz2 7f409dec4961e9340a29b273029453d2 << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --enable-x11 --disable-debug
make
make install
EOF

pkg $XFCE/xfce4-panel/4.20/xfce4-panel-4.20.8.tar.bz2 c4c7919a07c2c48cffea7a608ea86803 <<< "$XFCE_BUILD"
pkg $XFCE/thunar/4.20/thunar-4.20.9.tar.bz2 7d6daadb0c241ebfaed2684950a67f74 <<< "$XFCE_BUILD"
pkg $XFCE/xfce4-appfinder/4.20/xfce4-appfinder-4.20.0.tar.bz2 e60f6c2521a985c6cfe09057d4fb2d69 <<< "$XFCE_BUILD"
pkg $XFCE/xfce4-settings/4.20/xfce4-settings-4.20.5.tar.bz2 681c73af0e2db6f0e13ff61db265556c <<< "$XFCE_BUILD"
pkg $XFCE/xfdesktop/4.20/xfdesktop-4.20.2.tar.bz2 8789870145b82f5ba4f35c8a6522db2e <<< "$XFCE_BUILD"
pkg $XFCE/xfwm4/4.20/xfwm4-4.20.0.tar.bz2 e74cfb30b6e9ebf9cbaac0827dd534e3 <<< "$XFCE_BUILD"

pkg $XFCE/xfce4-session/4.20/xfce4-session-4.20.4.tar.bz2 048a3f838449dd75d358779b528b0a63 << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --disable-legacy-sm
make
make install
EOF

pkg https://archive.xfce.org/src/apps/xfce4-terminal/1.2/xfce4-terminal-1.2.0.tar.xz 1662d52f7ffdcfde7c4ef76fd2358947 << 'EOF'
sed -e '570i #ifdef HAVE_GTK_LAYER_SHELL' -e '574a #endif' -i terminal/terminal-window-dropdown.c
mkdir build
cd build
# マニュアルページの生成は、ない DocBook のファイルをネットワークから読もうとするので省く
meson setup .. --prefix=/usr --buildtype=release -D doc=false
ninja
ninja install
EOF

update-desktop-database
update-mime-database /usr/share/mime
# アイコンの索引を作り直す。古いままだと、パネルのアイコンが歯車の絵になる
gtk-update-icon-cache -qtf /usr/share/icons/hicolor

# アイコンを、入れてある PNG のテーマにする
XSETTINGS=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
sed -i -E 's|(<property name="IconThemeName" type="[a-z]+")( value="[^"]*")?/>|<property name="IconThemeName" type="string" value="nuoveXT2"/>|' $XSETTINGS
grep -q 'value="nuoveXT2"' $XSETTINGS || { echo "=== NG: icon theme was not set ==="; exit 1; }

# startx で Xfce を起動する設定(すでに ~/.xinitrc があれば触らない)
if [ -n "$SUDO_USER" ]; then
  rc=$(getent passwd "$SUDO_USER" | cut -d: -f6)/.xinitrc
  if [ -e "$rc" ]; then
    echo "--- keep existing $rc"
  else
    cat > "$rc" << 'EOF'
export LANG=ja_JP.UTF-8
exec dbus-launch --exit-with-x11 startxfce4
EOF
    chown "$SUDO_USER:" "$rc"
    echo "--- wrote $rc"
  fi
fi

for f in /usr/bin/startxfce4 /usr/bin/xfce4-panel /usr/bin/xfwm4 /usr/bin/xfdesktop \
         /usr/bin/thunar /usr/bin/xfce4-terminal /usr/bin/dbus-launch; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: Xfce ==="
