#!/bin/bash
# 段階2の4-1: GTK と Xfce の土台(GLib、D-Bus、CMake など)。
# 起動した LFS で実行する: sudo bash 04-1-base.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/ の各ページ
#
# 本と違うところ:
# - libxml2 は ICU なしで作る
# - マニュアルページと API 文書は作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

MESON_BUILD=$'mkdir build\ncd build\nmeson setup --prefix=/usr --buildtype=release ..\nninja\nninja install'

pkg https://download.gnome.org/sources/libxml2/2.15/libxml2-2.15.4.tar.xz 9f5edcbe69198835cb45b4fb2a6d761b << 'EOF'
sed -i "/'git'/,+3d" meson.build
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D history=enabled -D icu=disabled
ninja
ninja install
sed "s/--static/--shared/" -i /usr/bin/xml2-config
EOF

# GLib は一度入れてから GObject Introspection を作り、それを有効にして作り直す
fetch https://www.linuxfromscratch.org/patches/blfs/13.1/glib-skip_warnings-1.patch 729287ad0c60b5b2d6ca9ec4a19d8cec
fetch https://download.gnome.org/sources/gobject-introspection/1.86/gobject-introspection-1.86.0.tar.xz fa0f2ae76868bf35ff725f940d75ec16
pkg https://download.gnome.org/sources/glib/2.88/glib-2.88.4.tar.xz 3120d6787d76b7154379d4c68ce9f55c << 'EOF'
patch -Np1 -i /sources/blfs/glib-skip_warnings-1.patch
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release \
      -D introspection=disabled -D glib_debug=disabled -D man-pages=disabled -D sysprof=disabled
ninja
ninja install
tar xf /sources/blfs/gobject-introspection-1.86.0.tar.xz
meson setup gobject-introspection-1.86.0 gi-build --prefix=/usr --buildtype=release
ninja -C gi-build
ninja -C gi-build install
ldconfig
meson configure -D introspection=enabled
ninja
ninja install
EOF

pkg https://gitlab.freedesktop.org/xdg/shared-mime-info/-/archive/2.5.1/shared-mime-info-2.5.1.tar.gz 5f8baa7bac254ea9e65782f754a2880b << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D update-mimedb=true -D build-tests=false -D build-spec=false
ninja
ninja install
EOF

pkg https://www.freedesktop.org/software/desktop-file-utils/releases/desktop-file-utils-0.28.tar.xz dec5d7265c802db1fde3980356931b7b << 'EOF'
rm -fv /usr/bin/desktop-file-edit
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release
ninja
ninja install
install -vdm755 /usr/share/applications
update-desktop-database /usr/share/applications
EOF

# X のライブラリを入れた後に作り直すと、dbus-launch が X に対応する
pkg https://dbus.freedesktop.org/releases/dbus/dbus-1.16.4.tar.xz b7ed0057777e1aa1bca3348e1aaeedb2 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release --wrap-mode=nofallback
ninja
ninja install
chown -v root:messagebus /usr/libexec/dbus-daemon-launch-helper
chmod -v 4750 /usr/libexec/dbus-daemon-launch-helper
EOF

# --- CMake と、その前に必要なもの
pkg https://github.com/nghttp2/nghttp2/releases/download/v1.70.0/nghttp2-1.70.0.tar.xz 3df2b4b51caa13b76032bfd2d11d4ab2 << 'EOF'
./configure --prefix=/usr --disable-static --enable-lib-only --docdir=/usr/share/doc/nghttp2-1.70.0
make
make install
EOF

pkg https://curl.se/download/curl-8.24.0.tar.xz ca72172ff882c04afed32a4caf99c28a << 'EOF'
./configure --prefix=/usr --disable-static --with-openssl --with-ca-path=/etc/ssl/certs
make
make install
EOF

pkg https://github.com/libarchive/libarchive/releases/download/v3.8.11/libarchive-3.8.11.tar.xz 06cd808c8b79ec02fa580e305eede08f << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
ln -sfv bsdunzip /usr/bin/unzip
EOF

pkg https://dist.libuv.org/dist/v1.52.1/libuv-v1.52.1.tar.gz db711bbe3822dd4fe51fad0cd78baa57 << 'EOF'
sh autogen.sh
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://cmake.org/files/v4.4/cmake-4.4.2.tar.gz 6911f0379d901db23619413f092b99ef << 'EOF'
sed -i '/"lib64"/s/64//' Modules/GNUInstallDirs.cmake
./bootstrap --prefix=/usr --system-libs --mandir=/share/man --no-system-jsoncpp \
            --no-system-cppdap --no-system-librhash --docdir=/share/doc/cmake-4.4.2 \
            --parallel=$(nproc)
make
make install
EOF

pkg https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/3.2.1/libjpeg-turbo-3.2.1.tar.gz dad2613d70883fee715599d5f363bf46 << 'EOF'
mkdir build
cd build
cmake -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=RELEASE -D ENABLE_STATIC=FALSE \
      -D CMAKE_INSTALL_DEFAULT_LIBDIR=lib -D CMAKE_SKIP_INSTALL_RPATH=ON \
      -D CMAKE_INSTALL_DOCDIR=/usr/share/doc/libjpeg-turbo-3.2.1 ..
make
make install
EOF

echo
echo "=== ALL OK: base libraries ==="
