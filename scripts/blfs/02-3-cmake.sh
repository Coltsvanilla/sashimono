#!/bin/bash
# 段階2の2-3(前半): CMake と、その前に必要なもの(libxml2、nghttp2、curl、libarchive、libuv)。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 02-3-cmake.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/ の各ページ
#
# もとは 04-1-base.sh の中にあった。次の 02-3-llvm.sh(Mesa の GPU ドライバのための LLVM)が CMake を使い、
# Mesa(02-3-mesa.sh)は LLVM のあとに作るので、ここに移した(2026-12-12)。
# すでに作ったツリーでは、完了の印があるので、何も起きない。
#
# 本と違うところ:
# - libxml2 は ICU なしで作る
# - マニュアルページと API 文書は作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

pkg https://download.gnome.org/sources/libxml2/2.15/libxml2-2.15.4.tar.xz 9f5edcbe69198835cb45b4fb2a6d761b << 'EOF'
sed -i "/'git'/,+3d" meson.build
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D history=enabled -D icu=disabled
ninja
ninja install
sed "s/--static/--shared/" -i /usr/bin/xml2-config
EOF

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

for f in /usr/bin/cmake /usr/bin/xmllint /usr/bin/curl; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: CMake ==="
