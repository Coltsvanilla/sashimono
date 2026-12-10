#!/bin/bash
# 段階2の6-2: 音(ALSA、PipeWire)と、パネルの音量調節。
# 起動した LFS で実行する: sudo bash 06-2-audio.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/multimedia/ の各ページ
#
# 本と違うところ:
# - Bluetooth、GStreamer、カメラ(v4l-utils)の対応は入れない
# - 音量調節の xfce4-pulseaudio-plugin は本にないので、Xfce の配布元から取得する
#   (チェックサムは取得したときの値)
# - 文書は作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

fetch https://www.alsa-project.org/files/pub/lib/alsa-ucm-conf-1.2.16.1.tar.bz2 ecf54bb25d1719e5788c94774ec8ce44
pkg https://www.alsa-project.org/files/pub/lib/alsa-lib-1.2.16.1.tar.bz2 c14c9f94f78f76924c13668954997a33 << 'EOF'
./configure
make
make install
tar -C /usr/share/alsa --strip-components=1 -xf /sources/blfs/alsa-ucm-conf-1.2.16.1.tar.bz2
EOF

pkg https://www.alsa-project.org/files/pub/utils/alsa-utils-1.2.16.tar.bz2 570a1627d47b70ad683ef9f2429ddfca << 'EOF'
./configure --disable-alsaconf --disable-bat --disable-xmlto --with-curses=ncursesw
make
make install
EOF

fetch https://www.linuxfromscratch.org/patches/blfs/13.1/lua-5.4.8-shared_library-1.patch dd9bafa25310f188f711b2670275e0cc
pkg https://www.lua.org/ftp/lua-5.4.8.tar.gz 81cf5265b8634967d8a7480d238168ce << 'EOF'
cat > lua.pc << "PC"
V=5.4
R=5.4.8
prefix=/usr
INSTALL_BIN=${prefix}/bin
INSTALL_INC=${prefix}/include
INSTALL_LIB=${prefix}/lib
INSTALL_MAN=${prefix}/share/man/man1
INSTALL_LMOD=${prefix}/share/lua/${V}
INSTALL_CMOD=${prefix}/lib/lua/${V}
exec_prefix=${prefix}
libdir=${exec_prefix}/lib
includedir=${prefix}/include
Name: Lua
Description: An Extensible Extension Language
Version: ${R}
Requires:
Libs: -L${libdir} -llua -lm -ldl
Cflags: -I${includedir}
PC
patch -Np1 -i /sources/blfs/lua-5.4.8-shared_library-1.patch
make linux
make INSTALL_TOP=/usr INSTALL_DATA="cp -d" INSTALL_MAN=/usr/share/man/man1 \
     TO_LIB="liblua.so liblua.so.5.4 liblua.so.5.4.8" install
install -v -m644 -D lua.pc /usr/lib/pkgconfig/lua.pc
EOF

pkg https://github.com/libsndfile/libsndfile/releases/download/1.2.2/libsndfile-1.2.2.tar.xz 04e2e6f726da7c5dc87f8cf72f250d04 << 'EOF'
sed -i '/typedef enum/,/bool ;/d' src/ALAC/alac_encoder.c src/ALAC/alac_decoder.c
./configure --prefix=/usr --docdir=/usr/share/doc/libsndfile-1.2.2
make
make install
EOF

# PulseAudio は、アプリが使う部品(libpulse)のために入れる。音を鳴らすのは PipeWire
pkg https://www.freedesktop.org/software/pulseaudio/releases/pulseaudio-17.0.tar.xz c4a3596a26ff4b9dcd0c394dd1d4f8ee << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D database=gdbm -D doxygen=false -D bluez5=disabled \
      -D tests=false -D man=false
ninja
ninja install
rm -f /usr/share/dbus-1/system.d/pulseaudio-system.conf
EOF

pkg https://gitlab.freedesktop.org/pipewire/pipewire/-/archive/1.6.8/pipewire-1.6.8.tar.bz2 9ae75812a76951c93210a26272c90ef3 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D session-managers="[]"
ninja
ninja install
EOF

pkg https://gitlab.freedesktop.org/pipewire/wireplumber/-/archive/0.5.15/wireplumber-0.5.15.tar.bz2 dba978afa67ba317d99ef03285ad4733 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D system-lua=true
ninja
ninja install
rm -vf /etc/xdg/autostart/pulseaudio.desktop
rm -vf /etc/xdg/Xwayland-session.d/00-pulseaudio-x11
sed -e '$a autospawn = no' -i /etc/pulse/client.conf
EOF

pkg https://archive.xfce.org/src/panel-plugins/xfce4-pulseaudio-plugin/0.5/xfce4-pulseaudio-plugin-0.5.1.tar.xz 186a097794ced3612713c2098ec0b51c << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release
ninja
ninja install
EOF

# ログインしたユーザーで、PipeWire を自動で動かす
systemctl enable --global pipewire.socket pipewire-pulse.socket wireplumber.service
gtk-update-icon-cache -qtf /usr/share/icons/hicolor

for f in /usr/bin/pipewire /usr/bin/wireplumber /usr/bin/pactl /usr/bin/speaker-test \
         /usr/lib/xfce4/panel/plugins/libpulseaudio-plugin.so; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: audio ==="
