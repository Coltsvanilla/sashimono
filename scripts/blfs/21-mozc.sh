#!/bin/bash
# 日本語入力: Mozc(かな漢字変換)を入れ、ibus の標準を Anthy から Mozc に変える。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 21-mozc.sh (先に 07-japanese-input)
# 手順: 配布元の説明(https://github.com/google/mozc の docs/build_mozc_for_linux.md)。Mozc は BLFS にない
#
# 本(配布元の説明)と違うところ:
# - Bazel は、配布元(github.com/bazelbuild/bazel)が作った版(9.0.2。Mozc の .bazeliskrc が指定する版)を
#   ビルドのときだけ使う。Sashimono には入れない。SHA-256 は配布元の .sha256 と一致することを確かめた
# - ビルドの途中で、Bazel が使う部品(abseil、protobuf など)をインターネットから取得する
# - 設定の画面(mozc_tool)と候補の窓(mozc_renderer)のために、Qt 6 の qtbase だけを作る
#   (BLFS の Qt6 のページは、全部入りの qt-everywhere を作る。Mozc には Core、Gui、Widgets で足りる)。
#   入れる場所は、BLFS のすすめのとおり /opt/qt6(/etc/ld.so.conf.d/qt6.conf でライブラリを探せるようにする)
# - ibus の入力は Mozc だけにする。最初は英数(直接入力)で、日本語キーボードの「半角/全角」キーで、
#   ひらがなと英数を切り替える(Mozc の標準のキー。Windows と同じ使い方)。active_on_launch は配布元のまま(False)。
#   ibus の切り替えのキーに「半角/全角」を足す方法は、ログイン直後に効かなかった(2026-12-11 に VM で確かめた)
# - Anthy は消さない(ibus の設定から選べる)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# --- Qt 6(qtbase だけ)。configure の選択肢は BLFS の Qt6 のページと同じ
pkg https://download.qt.io/archive/qt/6.11/6.11.2/submodules/qtbase-everywhere-src-6.11.2.tar.xz cb3b718e2e589b61bd781b4596604a5b qtbase-6.11.2.tar.xz << 'EOF'
./configure -prefix /opt/qt6 -release -sysconfdir /etc/xdg -dbus-linked -openssl-linked -system-sqlite -nomake examples -nomake tests -no-rpath -no-sbom -journald
ninja
ninja install
find /opt/qt6/ -name \*.prl -exec sed -i -e '/^QMAKE_PRL_BUILD_DIR/d' {} \;
install -dm755 /etc/ld.so.conf.d
echo /opt/qt6/lib > /etc/ld.so.conf.d/qt6.conf
EOF

BAZEL_ROOT=/sources/blfs/work/bazel-root
fetch https://github.com/bazelbuild/bazel/releases/download/9.0.2/bazel-9.0.2-linux-x86_64 7602e969afca15fc8fc865f81c15f339

pkg https://github.com/google/mozc/archive/refs/tags/3.35.6354.tar.gz fb69c70d5d0e4574b735d3dbfa5b149c mozc-3.35.6354.tar.gz << 'EOF'
install -m755 /sources/blfs/bazel-9.0.2-linux-x86_64 /sources/blfs/work/bazel
cd src
grep -q '^active_on_launch: False' unix/ibus/ibus_config.textproto
export HOME=/sources/blfs/work/bazel-home
mkdir -p $HOME
/sources/blfs/work/bazel --output_user_root=/sources/blfs/work/bazel-root build server:mozc_server unix/ibus:ibus_mozc gui/tool:mozc_tool renderer/qt:mozc_renderer --repo_env=PKG_CONFIG_PATH=/opt/qt6/lib/pkgconfig --linkopt=-L/opt/qt6/lib --config stable_channel --config release_build --verbose_failures || { /sources/blfs/work/bazel --output_user_root=/sources/blfs/work/bazel-root shutdown; exit 1; }
install -Dm755 bazel-bin/server/mozc_server /usr/lib/mozc/mozc_server
install -Dm755 bazel-bin/unix/ibus/ibus_mozc /usr/lib/ibus-mozc/ibus-engine-mozc
install -Dm755 bazel-bin/gui/tool/mozc_tool /usr/lib/mozc/mozc_tool
install -Dm755 bazel-bin/renderer/qt/mozc_renderer /usr/lib/mozc/mozc_renderer
install -Dm644 bazel-bin/unix/ibus/mozc.xml /usr/share/ibus/component/mozc.xml
/sources/blfs/work/bazel --output_user_root=/sources/blfs/work/bazel-root shutdown
install -dm755 /usr/share/ibus-mozc
install -m644 data/images/product_icon_32bpp-128.png /usr/share/ibus-mozc/product_icon.png
install -m644 data/images/unix/48x48/*.png /usr/share/ibus-mozc/
install -m644 data/images/unix/ui-dictionary.png /usr/share/ibus-mozc/dictionary.png
install -m644 data/images/unix/ui-properties.png /usr/share/ibus-mozc/properties.png
install -m644 data/images/unix/ui-tool.png /usr/share/ibus-mozc/tool.png
install -dm755 /usr/share/licenses/mozc
install -m644 ../LICENSE data/installer/credits_en.html /usr/share/licenses/mozc/
EOF
# Bazel の作業場所は大きい(数 GB)ので消す(途中で止まったときのために、ここでも止める)
[ -x /sources/blfs/work/bazel ] && /sources/blfs/work/bazel --output_user_root=$BAZEL_ROOT shutdown > /dev/null 2>&1 || true
rm -rf $BAZEL_ROOT /sources/blfs/work/bazel-home /sources/blfs/work/bazel

# 入力を Mozc だけにする(07-japanese-input.sh の 90_lfs-ibus より後に読まれるので、こちらが勝つ)。
# 英語配列の入力は、Mozc の英数で打てるので、ibus の英語配列(xkb:jp::jpn)は外す
cat > /usr/share/glib-2.0/schemas/91_sashimono-mozc.gschema.override << 'EOF'
[org.freedesktop.ibus.general]
preload-engines=['mozc-jp']
EOF
chmod 644 /usr/share/glib-2.0/schemas/91_sashimono-mozc.gschema.override
glib-compile-schemas /usr/share/glib-2.0/schemas

for f in /opt/qt6/lib/libQt6Widgets.so.6 /usr/lib/mozc/mozc_tool /usr/lib/mozc/mozc_renderer /usr/lib/mozc/mozc_server /usr/lib/ibus-mozc/ibus-engine-mozc /usr/share/ibus/component/mozc.xml \
         /usr/share/ibus-mozc/product_icon.png /usr/share/ibus-mozc/hiragana.png; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
for b in /usr/lib/mozc/mozc_tool /usr/lib/mozc/mozc_renderer; do
  if ldd $b | grep -q "not found"; then ldd $b | grep "not found"; echo "=== NG: $b needs libraries that are not found ==="; exit 1; fi
done
[ "$(GSETTINGS_BACKEND=memory gsettings get org.freedesktop.ibus.general preload-engines)" = "['mozc-jp']" ] \
  || { echo "=== NG: Mozc is not the only ibus input method ==="; exit 1; }
/usr/lib/ibus-mozc/ibus-engine-mozc --xml | grep -q '<name>mozc-jp</name>' || { echo "=== NG: ibus-engine-mozc does not list mozc-jp ==="; exit 1; }
echo "=== ALL OK: Mozc 3.35.6354 with Qt 6.11.2 (ibus engine mozc-jp is the default) ==="
