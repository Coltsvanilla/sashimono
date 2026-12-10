#!/bin/bash
# BLFS の準備。root で実行する(chroot の外)。
#   - 段階2の1(sudo、証明書、wget)のソースを、ホストの wget で先に取る
#       (chroot の中には、wget を作るまで wget がないため。以降のソースは、chroot の中の wget で取る)
#   - chroot の中でも名前を引けるように、ホストの /etc/resolv.conf を置く
#       (できあがったイメージには入れない。12-image.sh が除く)
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

mkdir -p "$SRC/blfs"
while read -r url md5; do
  case $url in ''|'#'*) continue ;; esac
  f=$SRC/blfs/${url##*/}
  if echo "$md5  $f" | md5sum -c --status 2> /dev/null; then continue; fi
  echo ">>> download: ${url##*/}"
  wget -nv --timeout=30 --tries=5 --waitretry=5 -O "$f" "$url" || { rm -f "$f"; echo "=== NG: could not download ${url##*/} ==="; exit 1; }
  echo "$md5  $f" | md5sum -c --status || { echo "=== NG: checksum mismatch: ${url##*/} ==="; exit 1; }
done < "$HERE/../blfs/sources-step1.txt"

cp -L /etc/resolv.conf "$LFS/etc/resolv.conf"
echo "=== ALL OK: BLFS preparation ==="
