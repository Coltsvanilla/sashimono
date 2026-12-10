#!/bin/bash
# 段階4: 名前とロゴ、壁紙を入れる。起動した LFS でも、chroot の中でも実行できる: sudo bash 11-branding.sh
# 名前などは config/distro.conf から読む(書き換えてから、このスクリプトを実行し直せば反映される)。
# 画像は config/branding/(tools/make-branding.ps1 で作る)。
#
# 変えるもの
#   /etc/os-release、/etc/lsb-release、/etc/issue(コンソールの案内)、/etc/hostname(まだ lfs のとき)
#   ログイン画面の背景、ユーザーの標準アイコン
#   Xfce の標準の壁紙(ユーザーがすでに壁紙を決めている場合は、そのユーザーの設定が優先される)
# /etc/lfs-release は変えない(BLFS のスクリプトが、LFS かどうかの判定に使う)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/distro.conf" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/distro.conf not found ==="; exit 1; }
source "$CONF/distro.conf"
for f in logo.png wallpaper.png; do
  [ -f "$CONF/branding/$f" ] || { echo "=== NG: missing $CONF/branding/$f ==="; exit 1; }
done

ID=$DISTRO_ID
install -vDm644 "$CONF/branding/logo.png"      /usr/share/pixmaps/$ID.png
install -vDm644 "$CONF/branding/wallpaper.png" /usr/share/backgrounds/$ID/wallpaper.png

cat > /etc/os-release << EOF
NAME="$DISTRO_NAME"
VERSION="$DISTRO_VERSION"
ID=$ID
VERSION_ID=$DISTRO_VERSION
PRETTY_NAME="$DISTRO_NAME $DISTRO_VERSION"
VERSION_CODENAME="$DISTRO_CODENAME"
HOME_URL="$DISTRO_HOME_URL"
LOGO=$ID
BUILD_ID="Linux From Scratch $(cat /etc/lfs-release)"
EOF

cat > /etc/lsb-release << EOF
DISTRIB_ID="$DISTRO_NAME"
DISTRIB_RELEASE="$DISTRO_VERSION"
DISTRIB_CODENAME="$DISTRO_CODENAME"
DISTRIB_DESCRIPTION="$DISTRO_NAME $DISTRO_VERSION"
EOF

# コンソールのログイン前の案内(最後の「バックスラッシュ l」は端末名。agetty が置き換える)。
printf '%s %s (\\l)\n\n' "$DISTRO_NAME" "$DISTRO_VERSION" > /etc/issue

[ "$(cat /etc/hostname 2> /dev/null)" != lfs ] || echo "$ID" > /etc/hostname

# ログイン画面
cat > /etc/lightdm/lightdm-gtk-greeter.conf << EOF
[greeter]
theme-name = Adwaita
icon-theme-name = nuoveXT2
background = /usr/share/backgrounds/$ID/wallpaper.png
default-user-image = /usr/share/pixmaps/$ID.png
font-name = Sans 11
EOF
chmod 644 /etc/lightdm/lightdm-gtk-greeter.conf

# Xfce の標準の壁紙(モニターの名前ごとに書く。VirtualBox は Virtual-1)
XML=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
mkdir -p "$(dirname "$XML")"
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<channel name="xfce4-desktop" version="1.0">'
  echo '  <property name="backdrop" type="empty">'
  echo '    <property name="screen0" type="empty">'
  for m in Virtual-1 VGA-1 HDMI-1 DP-1 eDP-1 0; do
    echo "      <property name=\"monitor$m\" type=\"empty\">"
    echo '        <property name="workspace0" type="empty">'
    echo '          <property name="color-style" type="int" value="0"/>'
    echo '          <property name="image-style" type="int" value="5"/>'
    echo "          <property name=\"last-image\" type=\"string\" value=\"/usr/share/backgrounds/$ID/wallpaper.png\"/>"
    echo '        </property>'
    echo '      </property>'
  done
  echo '    </property>'
  echo '  </property>'
  echo '</channel>'
} > "$XML"
chmod 644 "$XML"

echo "=== ALL OK: branding ($DISTRO_NAME $DISTRO_VERSION) ==="
