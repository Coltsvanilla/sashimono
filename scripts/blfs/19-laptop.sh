#!/bin/bash
# ノートパソコン向け: 電池の残量、画面の明るさ、スリープ(電源の管理)と、デスクトップの通知。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 19-laptop.sh (先に 04-3-xfce と 12-defaults)
# 手順: BLFS 13.1-systemd の libusb、UPower、libnotify、libogg、libvorbis、libcanberra、
#       sound-theme-freedesktop、xfce4-notifyd、xfce4-power-manager の各ページ
#
# 本と違うところ:
# - libnotify は GTK 4 がないので、試験を作らない(-D tests=false。本の説明にある切り替え)
# - 電源管理のプラグインを、上のパネルの音量のすぐ後ろに入れる(12-defaults.sh と同じやり方)
# - 蓋を閉じたときのスリープなどは、systemd-logind の既定のまま(電源の管理の設定画面から変えられる)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

MESON_BUILD=$'mkdir build\ncd build\nmeson setup --prefix=/usr --buildtype=release ..\nninja\nninja install'
XFCE_BUILD=$'./configure --prefix=/usr --sysconfdir=/etc\nmake\nmake install'

# --- 電池の情報(UPower)
pkg https://github.com/libusb/libusb/releases/download/v1.0.30/libusb-1.0.30.tar.bz2 b0b0bacc2c6919515db8e863f0517db8 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://gitlab.freedesktop.org/upower/upower/-/archive/v1.91.3/upower-v1.91.3.tar.bz2 bf09da2eb695224e249e38077460414c << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D gtk-doc=false -D man=false
ninja
ninja install
EOF

# --- 通知(libnotify と、通知を画面に出す xfce4-notifyd。notifyd は効果音の libcanberra を使う)
pkg https://download.gnome.org/sources/libnotify/0.8/libnotify-0.8.8.tar.xz 35bef24dc1e9a336394556d09345e078 << 'EOF'
mkdir build
cd build
meson setup --prefix=/usr --buildtype=release -D gtk_doc=false -D man=false -D tests=false ..
ninja
ninja install
if [ -e /usr/share/doc/libnotify ]; then rm -rf /usr/share/doc/libnotify-0.8.8; mv -v /usr/share/doc/libnotify /usr/share/doc/libnotify-0.8.8; fi
EOF

pkg https://downloads.xiph.org/releases/ogg/libogg-1.3.6.tar.xz 529275432dff072f63d4ed0f1f961384 << 'EOF'
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/libogg-1.3.6
make
make install
EOF

pkg https://downloads.xiph.org/releases/vorbis/libvorbis-1.3.7.tar.xz 50902641d358135f06a8392e61c9ac77 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
install -v -m644 doc/Vorbis* /usr/share/doc/libvorbis-1.3.7
EOF

fetch https://www.linuxfromscratch.org/patches/blfs/13.1/libcanberra-0.30-wayland-1.patch 63b8aa3272610d39c3114ffee292f1bc
pkg https://0pointer.de/lennart/projects/libcanberra/libcanberra-0.30.tar.xz 34cb7e4430afaf6f447c4ebdb9b42072 << 'EOF'
patch -Np1 -i /sources/blfs/libcanberra-0.30-wayland-1.patch
./configure --prefix=/usr --disable-oss
make
make docdir=/usr/share/doc/libcanberra-0.30 install
EOF

pkg https://people.freedesktop.org/~mccann/dist/sound-theme-freedesktop-0.8.tar.bz2 d7387912cfd275282d1ec94483cb2f62 << 'EOF'
./configure --prefix=/usr
make
make install
EOF

pkg https://archive.xfce.org/src/apps/xfce4-notifyd/0.9/xfce4-notifyd-0.9.7.tar.bz2 d5bfe1fd8e8da9d64367a1f520d88633 <<< "$XFCE_BUILD"

# --- 電源の管理
pkg https://archive.xfce.org/src/xfce/xfce4-power-manager/4.20/xfce4-power-manager-4.20.1.tar.bz2 021ff5a9f6111e3bedfad87dddf91420 <<< "$XFCE_BUILD"

# 電源管理のプラグイン(plugin-20)を、上のパネル(panel-1)の音量(plugin-19)のすぐ後ろに入れる
PANEL=/etc/xdg/xfce4/panel/default.xml
[ -e "$PANEL" ] || { echo "=== NG: $PANEL is missing (run 04-3-xfce.sh and 12-defaults.sh first) ==="; exit 1; }
if ! grep -q 'value="power-manager-plugin"' "$PANEL"; then
  grep -q '<value type="int" value="19"/>' "$PANEL" || { echo "=== NG: the volume plugin is not in the panel (run 12-defaults.sh first) ==="; exit 1; }
  sed -i '/<property name="panel-1"/,/<\/property>$/ s|^\(\s*\)<value type="int" value="19"/>|&\n\1<value type="int" value="20"/>|' "$PANEL"
  sed -i 's|^\(\s*\)<property name="plugin-19" type="string" value="pulseaudio"/>|&\n\1<property name="plugin-20" type="string" value="power-manager-plugin"/>|' "$PANEL"
  grep -q '<value type="int" value="20"/>' "$PANEL" || { echo "=== NG: could not add the plugin id ==="; exit 1; }
  grep -q 'plugin-20' "$PANEL" || { echo "=== NG: could not add the plugin ==="; exit 1; }
fi

for f in /usr/libexec/upowerd /usr/bin/upower /usr/bin/notify-send /usr/lib/xfce4/notifyd/xfce4-notifyd \
         /usr/bin/xfce4-power-manager /usr/lib/xfce4/panel/plugins/libxfce4powermanager.so \
         /etc/xdg/autostart/xfce4-power-manager.desktop /usr/share/sounds/freedesktop/index.theme; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
echo "=== ALL OK: laptop (UPower, notifications, power manager) ==="
