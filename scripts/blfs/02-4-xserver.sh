#!/bin/bash
# 段階2の2-4: X サーバー、入力ドライバー、startx。起動した LFS で実行する: sudo bash 02-4-xserver.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/x/ の各ページ
#
# 本と違うところ:
# - 任意の tearfree パッチは当てない
# - 入力ドライバーは libinput だけ(evdev、synaptics、wacom は省く)
# - xterm で使う等幅フォントとして DejaVu を入れる
source "$(dirname "$(readlink -f "$0")")/lib.sh"

export XORG_PREFIX=/usr
export XORG_CONFIG="--prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static"
X=https://www.x.org/pub/individual

CONFIGURE_BUILD=$'./configure $XORG_CONFIG\nmake\nmake install'
MESON_BUILD=$'mkdir build\ncd build\nmeson setup --prefix=/usr --buildtype=release ..\nninja\nninja install'

# --- X の小さなプログラム群
pkg $X/data/xbitmaps-1.1.4.tar.xz 793992635c45250028eaec226af416fc << 'EOF'
./configure $XORG_CONFIG
make install
EOF

while read -r md5 file; do
  pkg $X/app/$file $md5 <<< "$CONFIGURE_BUILD"
done << 'EOF'
36936e5bcf04b982ea87b4556d082061  iceauth-1.0.11.tar.xz
83d943bbb0e3ab868cb0a7438e135544  mkfontscale-1.2.4.tar.xz
b9efe1d21615c474b22439d41981beef  sessreg-1.1.4.tar.xz
5a10223c3305f48bfb3b09e0a7a139d1  setxkbmap-1.3.5.tar.xz
6484cd8ee30354aaaf8f490988f5f6ef  smproxy-1.0.8.tar.xz
9cfdec89ad7bd86bcdfda150ae995955  xauth-1.1.5.tar.xz
37063ccf902fe3d55a90f387ed62fe1f  xcmsdb-1.0.7.tar.xz
f97e81b2c063f6ae9b18d4b4be7543f6  xcursorgen-1.0.9.tar.xz
700556957773d378fa16a65a4406be0a  xdpyinfo-1.4.0.tar.xz
830a54ef3ba338013e06a1b5b012b4bd  xdriinfo-1.0.8.tar.xz
6d2309b05267e31923b11ed2b83f33ae  xev-1.2.7.tar.xz
687e42aa5afaec37f14da3072651c635  xgamma-1.0.8.tar.xz
45c7e956941194e5f06a9c7307f5f971  xhost-1.0.10.tar.xz
8e4d14823b7cbefe1581c398c6ab0035  xinput-1.6.4.tar.xz
b8128ff6816897bd385ca437cd2886ee  xkbcomp-1.5.0.tar.xz
543c0535367ca30e0b0dbcfa90fefdf9  xkbevd-1.1.6.tar.xz
c572508053297094995f1fc4bc681624  xkbutils-1.0.7.tar.xz
294db9393a9d8e6613e1e3dd4fe0273f  xkill-1.0.7.tar.xz
a98d83568d19cc606b114b133d6ed8be  xlsatoms-1.1.5.tar.xz
cf2fc9e9d298c149253cfc77faaa475e  xlsclients-1.1.6.tar.xz
ba2dd3db3361e374fefe2b1c797c46eb  xmessage-1.0.7.tar.xz
4e6b8655260cca88252e86f5431041c0  xmodmap-1.0.12.tar.xz
ab6c9d17eb1940afcfb80a72319270ae  xpr-1.2.0.tar.xz
5ef4784b406d11bed0fdf07cc6fba16c  xprop-1.2.8.tar.xz
211abd989eef11708cc0a4978d101014  xrandr-1.5.4.tar.xz
44894ebd60a40c54ccc44c67ad3b7de8  xrdb-1.2.3.tar.xz
af26f2a7f128f27e0df30ef246687726  xrefresh-1.1.1.tar.xz
95fcb2ae70ee7e7ef7fe70b096b3d254  xset-1.2.6.tar.xz
33c80b7744f9a452bf9e39ea7303650e  xsetroot-1.1.4.tar.xz
5076c46fe4f6da29377e462ad25c893d  xvinfo-1.1.6.tar.xz
ee94a7722c8b9e37a28f1ac0fc371454  xwd-1.0.10.tar.xz
e24406c671ab09a7ab0e13a7d1ef2752  xwininfo-1.1.7.tar.xz
53d99fe7077b162b0cb87189f7ed71ce  xwud-1.0.8.tar.xz
EOF
rm -f /usr/bin/xkeystone

# --- カーソルとフォント
pkg $X/data/xcursor-themes-1.0.7.tar.xz 070993be1f010b09447ea24bab2c9846 << 'EOF'
./configure --prefix=/usr
make
make install
EOF

while read -r md5 file; do
  pkg $X/font/$file $md5 <<< "$CONFIGURE_BUILD"
done << 'EOF'
42ea8cc91549e43e9251ccbd664e7864  font-util-1.4.2.tar.xz
a56b1a7f2c14173f71f010225fa131f1  encodings-1.1.0.tar.xz
dd1a744b97eb6d388d4e78b17011193e  font-alias-1.0.6.tar.xz
546d17feab30d4e3abcf332b454f58ed  font-adobe-utopia-type1-1.0.5.tar.xz
063bfa1456c8a68208bf96a33f472bb1  font-bh-ttf-1.0.4.tar.xz
51a17c981275439b85e15430a3d711ee  font-bh-type1-1.0.4.tar.xz
00f64a84b6c9886040241e081347a853  font-ibm-type1-1.0.4.tar.xz
fe972eaf13176fa9aa7e74a12ecc801a  font-misc-ethiopic-1.0.5.tar.xz
3b47fed2c032af3a32aad9acc1d25150  font-xfree86-type1-1.0.5.tar.xz
EOF
install -d -m755 /usr/share/fonts
ln -sfn /usr/share/fonts/X11/OTF /usr/share/fonts/X11-OTF
ln -sfn /usr/share/fonts/X11/TTF /usr/share/fonts/X11-TTF

pkg $X/data/xkeyboard-config/xkeyboard-config-2.48.tar.xz 575106aff79b589abe4aff6c4bff4782 <<< "$MESON_BUILD"

# --- X サーバー本体と、必要なライブラリ
pkg https://www.cairographics.org/releases/pixman-0.46.4.tar.gz c08173c8e1d2cc79428d931c13ffda59 <<< "$MESON_BUILD"
pkg https://download.gnome.org/sources/libepoxy/1.5/libepoxy-1.5.10.tar.xz 10c635557904aed5239a4885a7c4efb7 <<< "$MESON_BUILD"

pkg https://downloads.sourceforge.net/libtirpc/libtirpc-1.3.7.tar.bz2 74f97df306b8d6149d3d9898a1d44c6e << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --disable-static --disable-gssapi
make
make install
EOF

pkg $X/xserver/xorg-server-21.1.26.tar.xz bbae291f5e85ca0e4ab07a539b8e8af6 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=$XORG_PREFIX --localstatedir=/var -D glamor=true -D xkb_output_dir=/var/lib/xkb
ninja
ninja install
mkdir -pv /etc/X11/xorg.conf.d
EOF

# --- 入力(キーボードとマウス)
pkg https://www.freedesktop.org/software/libevdev/libevdev-1.13.6.tar.xz 4202ff132e3efe95fe9ca2c4f8f119f7 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=$XORG_PREFIX --buildtype=release -D documentation=disabled -D tests=disabled
ninja
ninja install
EOF

pkg https://bitmath.org/code/mtdev/mtdev-1.1.7.tar.bz2 483ed7fdf7c1e7b7375c05a62848cce7 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://gitlab.freedesktop.org/libinput/libinput/-/archive/1.31.3/libinput-1.31.3.tar.gz 022aa3838b0cf8b932c0e4a4dbeac150 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=$XORG_PREFIX --buildtype=release \
      -D debug-gui=false -D tests=false -D libwacom=false -D udev-dir=/usr/lib/udev
ninja
ninja install
EOF

pkg $X/driver/xf86-input-libinput-1.5.0.tar.xz f8d0fb6987d843e688d597c2b66ec824 <<< "$CONFIGURE_BUILD"

# --- startx と、最初に開くプログラム
pkg $X/app/twm-1.0.13.1.tar.xz 2a337b776c904eab5b874eddc0124d4f << 'EOF'
sed -i -e '/^rcdir =/s,^\(rcdir = \).*,\1/etc/X11/app-defaults,' src/Makefile.in
./configure $XORG_CONFIG
make
make install
EOF

pkg $X/app/xclock-1.2.1.tar.xz 73ae5b4b4b839e13891f9c7d6970b150 <<< "$CONFIGURE_BUILD"

pkg https://invisible-mirror.net/archives/xterm/xterm-411.tgz 08193f9b11db32c37aad00be4e386933 << 'EOF'
sed -i '/v0/{n;s/new:/new:kb=^?:/}' termcap
printf '\tkbs=\\177,\n' >> terminfo
TERMINFO=/usr/share/terminfo ./configure $XORG_CONFIG --with-app-defaults=/etc/X11/app-defaults
make
make install
mkdir -pv /usr/share/applications
cp -v *.desktop /usr/share/applications/
cat >> /etc/X11/app-defaults/XTerm << "XTERM"
*VT100*locale: true
*VT100*faceName: Monospace
*VT100*faceSize: 10
*backarrowKeyIsErase: true
*ptyInitialErase: true
XTERM
EOF

pkg $X/app/xinit-1.4.4.tar.xz e7430a710261c9129b1280f26cb159a5 << 'EOF'
./configure $XORG_CONFIG --with-xinitdir=/etc/X11/app-defaults
make
make install
EOF

# DejaVu フォントは本にチェックサムがないので、取得したときの値で確認する
pkg https://downloads.sourceforge.net/dejavu/dejavu-fonts-ttf-2.37.tar.bz2 d0efec10b9f110a32e9b8f796e21782c << 'EOF'
install -d -m755 /usr/share/fonts/dejavu
install -m644 ttf/*.ttf /usr/share/fonts/dejavu
fc-cache -f /usr/share/fonts/dejavu
EOF

for f in /usr/bin/Xorg /usr/bin/startx /usr/bin/xterm /usr/bin/twm \
         /usr/lib/xorg/modules/input/libinput_drv.so; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: X server ==="
