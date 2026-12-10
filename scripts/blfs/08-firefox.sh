#!/bin/bash
# 段階2の8: Web ブラウザー(Firefox ESR 日本語版)。
# 起動した LFS で実行する: sudo bash 08-firefox.sh (先に 04 から 06)
#
# 本(BLFS)はソースからビルドするが、ここでは Mozilla の公式バイナリを入れる。
# https://releases.mozilla.org/pub/firefox/releases/
# Firefox のフォルダーの中は、公式のまま変えない(自動更新を止める設定も足さない)。新しい版にするときは、
# 下の VERSION と SHA256 を書き換えて実行し直す(SHA256 は、版のフォルダの SHA256SUMS にある)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

VERSION=153.9.0esr
SHA256=9944c83ede0cf6b1184a2509508346cf022a6ab85f1f9e159720e9ad7df0d13d
URL=https://releases.mozilla.org/pub/firefox/releases/$VERSION/linux-x86_64/ja/firefox-$VERSION.tar.xz
FILE=$SRC/firefox-$VERSION.tar.xz
DEST=/opt/firefox-$VERSION
track_begin      # パッケージ記録(docs/stage4-pacman.md)

if [ ! -x $DEST/firefox ]; then
  if ! echo "$SHA256  $FILE" | sha256sum -c --status 2>/dev/null; then
    wget -nv -O $FILE.part $URL || { echo "=== NG: download $URL ==="; exit 1; }
    mv $FILE.part $FILE
  fi
  echo "$SHA256  $FILE" | sha256sum -c --status || { echo "=== NG: checksum $FILE ==="; exit 1; }
  rm -rf $DEST.part
  mkdir -p $DEST.part
  tar -xf $FILE -C $DEST.part --strip-components=1 --no-same-owner
  mv $DEST.part $DEST
fi
ln -sfn $DEST /opt/firefox
ln -sf /opt/firefox/firefox /usr/bin/firefox

# Firefox のフォルダーには、何も足さない・変えない(Mozilla の配布の方針。docs/licenses-notes.md)。
# 前は、自動更新を止める設定(distribution/policies.json)を足していた。2026-12-10 にやめた(利用者の判断)ので、残っていれば消す。
# Firefox は root の場所にあるので、使う人の権限では自分を書き換えられない。新しい版があると知らせるだけで、
# 更新は Sashimono のパッケージ(sashimono-update)で届ける。
rm -f $DEST/distribution/policies.json
rmdir $DEST/distribution 2> /dev/null || true

# メニューに登録する
for size in 16 32 48 64 128; do
  install -D -m644 $DEST/browser/chrome/icons/default/default$size.png \
          /usr/share/icons/hicolor/${size}x${size}/apps/firefox.png
done
install -d -m755 /usr/share/applications
cat > /usr/share/applications/firefox.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Firefox ESR
Name[ja]=Firefox ESR
GenericName=Web Browser
GenericName[ja]=ウェブブラウザー
Exec=/usr/bin/firefox %u
Icon=firefox
Terminal=false
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
StartupNotify=true
StartupWMClass=firefox-esr
EOF
chmod 644 /usr/share/applications/firefox.desktop
update-desktop-database
gtk-update-icon-cache -qtf /usr/share/icons/hicolor

# Xfce の「ウェブブラウザー」(ドックの地球のアイコン)を Firefox にする
install -d -m755 /etc/xdg/xfce4
touch /etc/xdg/xfce4/helpers.rc
sed -i '/^WebBrowser=/d' /etc/xdg/xfce4/helpers.rc
echo 'WebBrowser=firefox' >> /etc/xdg/xfce4/helpers.rc
chmod 644 /etc/xdg/xfce4/helpers.rc

# 同梱の部品は Firefox のフォルダから読むので、そこも探す場所に入れて調べる
if LD_LIBRARY_PATH=$DEST ldd $DEST/firefox $DEST/libxul.so $DEST/libmozgtk.so | grep 'not found'; then
  echo "=== NG: Firefox is missing libraries ==="
  exit 1
fi
version=$(/usr/bin/firefox --version) || { echo "=== NG: Firefox does not start ==="; exit 1; }
echo "$version"

echo
track_end "firefox-$VERSION"
echo "=== ALL OK: Firefox ==="
