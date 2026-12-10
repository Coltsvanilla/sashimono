#!/bin/bash
# 段階4の8(第 4 段階で作り直し): 更新の道具(sashimono-update)を入れる。起動した LFS でも、chroot の中でも実行できる。
# sashimono-update は、pacman の入り口(config/update/sashimono-update、bash)。仕組みは docs/stage4-updates.md。
#   /usr/sbin/sashimono-update                           更新を受け取って当てるコマンド(中身は pacman -Syu)
#   /usr/lib/sashimono/boot-hook                         カーネルの更新のときの /boot の後始末
#   /usr/share/libalpm/hooks/{30,70}-sashimono-boot-*.hook   上の後始末を呼ぶ pacman のフック
# pacman 本体は 17-pacman.sh が入れる(ここでは、道具だけを置く)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/update/sashimono-update" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/update not found ==="; exit 1; }

for f in sashimono-update boot-hook; do
  bash -n "$CONF/update/$f" || { echo "=== NG: syntax error in $f ==="; exit 1; }
done

install -m755 "$CONF/update/sashimono-update" /usr/sbin/sashimono-update
install -dm755 /usr/lib/sashimono /usr/share/libalpm/hooks /var/lib/sashimono
install -m755 "$CONF/update/boot-hook" /usr/lib/sashimono/boot-hook
install -m644 "$CONF/update/30-sashimono-boot-pre.hook" "$CONF/update/70-sashimono-boot-post.hook" /usr/share/libalpm/hooks/
# 前の仕組み(差分を当てる版)の残りがあれば、片づける
rm -rf /etc/sashimono /var/cache/sashimono /var/lib/sashimono/manifest.tsv /var/lib/sashimono/version
echo "=== ALL OK: updater (/usr/sbin/sashimono-update, pacman hooks) ==="
