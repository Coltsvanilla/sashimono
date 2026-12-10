#!/bin/bash
# 段階2の2-1: X のライブラリ群。起動した LFS で実行する: sudo bash 02-1-xlibs.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/x/xorg7.html
# この LFS では XORG_PREFIX=/usr にする(本の /usr 以外向けの手順は不要)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

export XORG_PREFIX=/usr
export XORG_CONFIG="--prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static"

X=https://www.x.org/pub/individual
FD=https://xorg.freedesktop.org/archive/individual

# --- 土台(通信の決まりごとと、X サーバーとの接続)
pkg $X/util/util-macros-1.20.2.tar.xz 5f683a1966834b0a6ae07b3680bcb863 << 'EOF'
./configure $XORG_CONFIG
make install
EOF

pkg $FD/proto/xorgproto-2025.1.tar.xz 15534fa6fb13a6a70afe7561c1424f3c << 'EOF'
mkdir build
cd build
meson setup --prefix=$XORG_PREFIX ..
ninja
ninja install
rm -rf $XORG_PREFIX/share/doc/xorgproto-2025.1
mv -v $XORG_PREFIX/share/doc/xorgproto{,-2025.1}
EOF

pkg $X/lib/libXau-1.0.12.tar.xz 4c9f81acf00b62e5de56a912691bd737 << 'EOF'
./configure $XORG_CONFIG
make
make install
EOF

pkg $X/lib/libXdmcp-1.1.5.tar.xz ce0af51de211e4c99a111e64ae1df290 << 'EOF'
./configure $XORG_CONFIG --docdir='${datadir}'/doc/libXdmcp-1.1.5
make
make install
EOF

pkg $FD/proto/xcb-proto-1.17.0.tar.xz c415553d2ee1a8cea43c3234a079b53f << 'EOF'
PYTHON=python3 ./configure $XORG_CONFIG
make install
EOF

pkg $FD/lib/libxcb-1.17.0.tar.xz 96565523e9f9b701fcb35d31f1d4086e << 'EOF'
./configure $XORG_CONFIG --without-doxygen --docdir='${datadir}'/doc/libxcb-1.17.0
LC_ALL=en_US.UTF-8 make
make install
chown -R root:root $XORG_PREFIX/share/doc/libxcb-1.17.0
EOF

# --- 文字の描画
pkg https://downloads.sourceforge.net/libpng/libpng-1.6.59.tar.xz fce35ac83494252c178249c3aad9621e << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://downloads.sourceforge.net/freetype/freetype-2.15.0.tar.xz 65d0c613b22d21bb909425c908627689 << 'EOF'
sed -ri "s:.*(AUX_MODULES.*valid):\1:" modules.cfg
sed -r "s:.*(#.*SUBPIXEL_RENDERING) .*:\1:" -i include/freetype/config/ftoption.h
./configure --prefix=/usr --disable-static --enable-freetype-config --with-harfbuzz=dynamic
make
make install
EOF

pkg https://gitlab.freedesktop.org/api/v4/projects/890/packages/generic/fontconfig/2.18.4/fontconfig-2.18.4.tar.xz cba860d64dd6a8c07f9480065f45aed6 << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-docs \
            --docdir=/usr/share/doc/fontconfig-2.18.4
make
make install
EOF

# --- Xorg Libraries(順番に意味があるので並べ替えない)
while read -r md5 file; do
  name=${file%.tar.*}
  conf='./configure $XORG_CONFIG --docdir=$XORG_PREFIX/share/doc/'"$name"
  case $name in
    libXfont2-*) conf="$conf --disable-devel-docs" ;;
    libXt-*)     conf="$conf --with-appdefaultdir=/etc/X11/app-defaults" ;;
    libXpm-*)    conf="$conf --disable-open-zfile" ;;
  esac
  case $name in
    libpciaccess-*|libxkbfile-*)
      cmds=$'meson setup --prefix=$XORG_PREFIX --buildtype=release build\nninja -C build\nninja -C build install' ;;
    *)
      cmds="$conf"$'\nmake\nmake install' ;;
  esac
  pkg $X/lib/$file $md5 <<< "$cmds"
done << 'EOF'
6ad67d4858814ac24e618b8072900664  xtrans-1.6.0.tar.xz
b617a053d2003cc81309f4e13d01379c  libX11-1.8.13.tar.xz
ea8149187a26e9df6dbd94a60b3d8da0  libXext-1.3.7.tar.xz
c5cc0942ed39c49b8fcd47a427bd4305  libFS-1.0.10.tar.xz
d1ffde0a07709654b20bada3f9abdd16  libICE-1.1.2.tar.xz
3aeeea05091db1c69e6f768e0950a431  libSM-1.2.6.tar.xz
ec09c90a1cfd2c0630321d366a5e7203  libXScrnSaver-1.2.5.tar.xz
9acd189c68750b5028cf120e53c68009  libXt-1.3.1.tar.xz
1ef8065f0284e76c2238770365012ab2  libXmu-1.3.1.tar.xz
cdc7a83243dba674b1ea3c365a1deab1  libXpm-3.5.19.tar.xz
2a9793533224f92ddad256492265dd82  libXaw-1.0.16.tar.xz
baa39ada682dd524491a165bb0dfc708  libXfixes-6.0.2.tar.xz
132816d5efccb883bbc2bf45eb905770  libXcomposite-0.4.7.tar.xz
4c54dce455d96e3bdee90823b0869f89  libXrender-0.9.12.tar.xz
5ce55e952ec2d84d9817169d5fdb7865  libXcursor-1.2.3.tar.xz
72bb73f2a07f81784ad69a39d7df1da2  libXdamage-1.1.7.tar.xz
3cba344d6b351cf308114865afa0d91e  libfontenc-1.1.9.tar.xz
134b3f673f6ecd3e67c0e892dd1a89e8  libXfont2-2.0.9.tar.xz
d378be0fcbd1f689f9a132e0d642bc4b  libXft-2.3.9.tar.xz
2b1cde310bc361464df43276fb969adf  libXi-1.8.3.tar.xz
5f3f5754a40730d1518233a60ba5c48e  libXinerama-1.1.6.tar.xz
b550dfa388292a821aecdd52acecc94c  libXrandr-1.5.5.tar.xz
5014282a08b54ec0edfa73c5cf9ae2c1  libXres-1.2.3.tar.xz
b62dc44d8e63a67bb10230d54c44dcb7  libXtst-1.2.5.tar.xz
8a26503185afcb1bbd2c65e43f775a67  libXv-1.0.13.tar.xz
de4227c5722a8f5ca5748f3ef524aeee  libXvMC-1.0.15.tar.xz
543164f1239fbe92cc0a9128d8da88e9  libXxf86dga-1.1.7.tar.xz
bea9e3707fae6c3275769e771006fa0f  libXxf86vm-1.1.7.tar.xz
0c11ea502b531e59563a9aa7979146fc  libpciaccess-0.19.tar.xz
fa0faa5b6a8e726186c535d73712ccea  libxkbfile-1.2.0.tar.xz
9805be7e18f858bed9938542ed2905dc  libxshmfence-1.3.3.tar.xz
53b72ce969745f8d3e41175d6549ce0b  libXpresent-1.0.2.tar.xz
EOF

pkg $X/lib/libxcvt-0.1.3.tar.xz 7fb9c51d33a680f724f34da41768b1d0 << 'EOF'
mkdir build
cd build
meson setup --prefix=$XORG_PREFIX --buildtype=release ..
ninja
ninja install
EOF

# --- XCB の追加部品
pkg https://xcb.freedesktop.org/dist/xcb-util-0.4.1.tar.xz 34d749eab0fd0ffd519ac64798d79847 << 'EOF'
./configure $XORG_CONFIG
make
make install
EOF

while read -r md5 file; do
  pkg $FD/lib/$file $md5 <<< $'./configure $XORG_CONFIG\nmake\nmake install'
done << 'EOF'
a67bfac2eff696170259ef1f5ce1b611  xcb-util-image-0.4.1.tar.xz
fbdc05f86f72f287ed71b162f1a9725a  xcb-util-keysyms-0.4.1.tar.xz
193b890e2a89a53c31e2ece3afcbd55f  xcb-util-renderutil-0.3.10.tar.xz
581b3a092e3c0c1b4de6416d90b969c3  xcb-util-wm-0.4.2.tar.xz
e85bccd1993992be07232f8b80a814c8  xcb-util-cursor-0.1.6.tar.xz
322cf9df283625223933ffcecb4a1cca  xcb-util-errors-1.0.1.tar.xz
EOF

# 次のまとまりやログインした端末でも同じ指定が使えるように残す
mkdir -p /etc/profile.d
cat > /etc/profile.d/xorg.sh << 'EOF'
XORG_PREFIX="/usr"
XORG_CONFIG="--prefix=$XORG_PREFIX --sysconfdir=/etc --localstatedir=/var --disable-static"
export XORG_PREFIX XORG_CONFIG
EOF
chmod 644 /etc/profile.d/xorg.sh

echo
echo "=== ALL OK: X libraries ($(ls $DONE | wc -l) packages) ==="
