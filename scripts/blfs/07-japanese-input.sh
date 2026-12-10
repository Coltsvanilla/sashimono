#!/bin/bash
# 段階2の7: 日本語入力(ibus と Anthy)。
# 起動した LFS で実行する: sudo bash 07-japanese-input.sh (先に 06-1-network.sh)
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/general/ibus.html と各依存ページ
#
# 本と違うところ:
# - Anthy(anthy-unicode と ibus-anthy)は本にないので、配布元から取得する
#   https://github.com/fujiwarat/anthy-unicode  https://github.com/ibus/ibus-anthy
#   (anthy-unicode と UCD.zip は本にチェックサムがないので、取得したときの値で確認する)
# - GTK 4、Wayland、通知、絵文字辞書には対応させない
# - Ctrl+Space でも入力を切り替えられるようにし、Anthy は最初からひらがな入力にする
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# --- ibus のビルドと設定の保存に必要なもの
pkg https://download.gnome.org/sources/vala/0.56/vala-0.56.19.tar.xz a2dc825de503fad703584cfb0ed50302 << 'EOF'
./configure --prefix=/usr --disable-valadoc
make
make install
EOF

pkg https://download.gnome.org/sources/dconf/0.49/dconf-0.49.0.tar.xz 1a3ff8a464a4d9ebbaf112005bfed95a << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D bash_completion=false -D man=false
ninja
ninja install
EOF

# --- ibus
fetch https://www.unicode.org/Public/17.0.0/ucd/UCD.zip aa35d214bbc24b3b8d07b96bb9db7dca
pkg https://github.com/ibus/ibus/archive/1.5.34/ibus-1.5.34.tar.gz 7504f9c694d12e3cfe1e9e358f84c21f << 'EOF'
python3 -m zipfile -e /sources/blfs/UCD.zip /usr/share/unicode/ucd
sed -e 's@/desktop/ibus@/org/freedesktop/ibus@g' -i data/dconf/org.freedesktop.ibus.gschema.xml
if ! [ -e /usr/bin/gtkdocize ]; then sed '/docs/d;/GTK_DOC/d' -i Makefile.am configure.ac; fi
SAVE_DIST_FILES=1 NOCONFIGURE=1 ./autogen.sh
./configure --prefix=/usr --sysconfdir=/etc --disable-python2 --disable-appindicator \
            --disable-gtk2 --disable-gtk4 --disable-wayland --disable-libnotify --disable-emoji-dict
make
make install
gtk-query-immodules-3.0 --update-cache
EOF

# --- Anthy(かな漢字変換)
pkg https://github.com/fujiwarat/anthy-unicode/archive/1.0.0.20260213/anthy-unicode-1.0.0.20260213.tar.gz 5da1c899fd91032a97d3da8e2aa9253c << 'EOF'
NOCONFIGURE=1 ./autogen.sh
./configure --prefix=/usr --sysconfdir=/etc --disable-static
make
make install
EOF

pkg https://github.com/ibus/ibus-anthy/releases/download/1.5.18/ibus-anthy-1.5.18.tar.gz 9d8f0207396ae473d2687371e71fdae8 << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --disable-static
make
make install
EOF

# --- 設定
# 最初から Anthy を使えるようにし、Ctrl+Space(と Super+Space)で切り替える
cat > /usr/share/glib-2.0/schemas/90_lfs-ibus.gschema.override << 'EOF'
[org.freedesktop.ibus.general]
preload-engines=['xkb:jp::jpn', 'anthy']
use-system-keyboard-layout=true

[org.freedesktop.ibus.general.hotkey]
triggers=['<Control>space', '<Super>space']

# 初期設定は直接入力(3)なので、切り替えたらすぐ日本語が打てるようにひらがな(0)にする
[org.freedesktop.ibus.engine.anthy.common]
input-mode=0
EOF
chmod 644 /usr/share/glib-2.0/schemas/90_lfs-ibus.gschema.override
glib-compile-schemas /usr/share/glib-2.0/schemas

# アプリが ibus を使うための環境変数(ログインのときに PAM が読む)
touch /etc/environment
for line in GTK_IM_MODULE=ibus QT_IM_MODULE=ibus XMODIFIERS=@im=ibus; do
  grep -qxF "$line" /etc/environment || echo "$line" >> /etc/environment
done
chmod 644 /etc/environment

# ログインしたら ibus を起動する
install -d -m755 /etc/xdg/autostart
cat > /etc/xdg/autostart/ibus-daemon.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=IBus
Comment=Input method framework
Exec=ibus-daemon --daemonize --replace --xim
EOF
chmod 644 /etc/xdg/autostart/ibus-daemon.desktop
gtk-update-icon-cache -qtf /usr/share/icons/hicolor

for f in /usr/bin/ibus-daemon /usr/bin/ibus-setup /usr/share/ibus/component/anthy.xml \
         /usr/lib/gtk-3.0/3.0.0/immodules/im-ibus.so; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: Japanese input ==="
