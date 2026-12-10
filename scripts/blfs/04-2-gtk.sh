#!/bin/bash
# 段階2の4-2: GTK 3 と、文字や画像を描く部品、アイコン。
# 起動した LFS で実行する: sudo bash 04-2-gtk.sh (先に 04-1-base.sh)
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/ の各ページ
#
# 本と違うところ:
# - Rust が必要な glycin と librsvg は入れない。代わりに gdk-pixbuf の PNG/JPEG/GIF の
#   読み込みを有効にし、アイコンは PNG 形式の lxde-icon-theme を使う(SVG は表示できない)
# - GTK は X11 だけに対応させる(Wayland なし)。デモ、テスト、マニュアルは作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

MESON_BUILD=$'mkdir build\ncd build\nmeson setup --prefix=/usr --buildtype=release ..\nninja\nninja install'

pkg https://github.com/fribidi/fribidi/releases/download/v1.0.18/fribidi-1.0.18.tar.xz 7df3afde2eeec4c7186f4d0798c82767 <<< "$MESON_BUILD"
pkg https://www.cairographics.org/releases/cairo-1.18.4.tar.xz db575fb41bbda127e0147e401f36f8ac <<< "$MESON_BUILD"

pkg https://github.com/harfbuzz/harfbuzz/releases/download/14.3.1/harfbuzz-14.3.1.tar.xz 4baccda978c92e5f27702ed8b3ceefa7 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D graphite2=disabled -D tests=disabled -D docs=disabled
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/pango/1.58/pango-1.58.2.tar.xz 7b5640fd9adfa24554a88b2b9a6cd3f3 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release --wrap-mode=nofallback -D introspection=enabled
ninja
ninja install
EOF

pkg https://download.gnome.org/sources/gdk-pixbuf/2.44/gdk-pixbuf-2.44.7.tar.xz 2a12da2133476b7b36fbfcadd7133315 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release --wrap-mode=nofallback \
      -D png=enabled -D jpeg=enabled -D gif=enabled -D tiff=disabled \
      -D glycin=disabled -D thumbnailer=disabled -D man=false -D tests=false
ninja
ninja install
gdk-pixbuf-query-loaders --update-cache
EOF

pkg https://download.gnome.org/sources/gsettings-desktop-schemas/50/gsettings-desktop-schemas-50.1.tar.xz b3851a1d2dd684f7ea1a1d032e2a7dfb << 'EOF'
sed -i -r 's:"(/system):"/org/gnome\1:g' schemas/*.in
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release
ninja
ninja install
glib-compile-schemas /usr/share/glib-2.0/schemas
EOF

pkg https://download.gnome.org/sources/at-spi2-core/2.60/at-spi2-core-2.60.6.tar.xz 1082626c9a82694b7900f8283b20dfac << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D gtk2_atk_adaptor=false
ninja
ninja install
EOF

pkg https://icon-theme.freedesktop.org/releases/hicolor-icon-theme-0.18.tar.xz ef14f3af03bcde9ed134aad626bdbaad <<< "$MESON_BUILD"

pkg https://download.gnome.org/sources/gtk/3.24/gtk-3.24.52.tar.xz 4dfad1e56bf8ad25dfab58add17e7146 << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D broadway_backend=true -D wayland_backend=false \
      -D man=false -D demos=false -D examples=false -D tests=false
ninja
ninja install
gtk-query-immodules-3.0 --update-cache
glib-compile-schemas /usr/share/glib-2.0/schemas
EOF

pkg https://downloads.sourceforge.net/lxde/lxde-icon-theme-0.5.1.tar.xz 7467133275edbbcc79349379235d4411 << 'EOF'
./configure --prefix=/usr
make install
gtk-update-icon-cache -qf /usr/share/icons/nuoveXT2
EOF

pkg https://www.freedesktop.org/software/startup-notification/releases/startup-notification-0.12.tar.gz 2cd77326d4dcaed9a5a23a1232fb38e9 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

echo
echo "=== ALL OK: GTK ==="
