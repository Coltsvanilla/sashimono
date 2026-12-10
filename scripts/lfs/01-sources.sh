#!/bin/bash
# 本の 3章: ソースとパッチを集める。root で実行する。
#   wget-list の URL から、まだ無いものだけを $LFS/sources に取ってくる。
#   md5sums と合わなければ止まる(取りかけの壊れたファイルは消す)。
#
# wget-list と md5sums は、本の 13.1-systemd のものと同じ。
# 本の一覧にない追加は、このスクリプトの末尾の EXTRA で行う(現在は無し)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

cd "$SRC"
n=0
while read -r url; do
  [ -n "$url" ] || continue
  f=${url##*/}
  if [ -s "$f" ] && grep -E "  $f\$" "$HERE/md5sums" | md5sum -c --quiet - 2> /dev/null; then
    continue
  fi
  echo ">>> download: $f"
  rm -f "$f"
  # 1つ目が落ちていたら、ミラーの URL でも試す(savannah は、よく応答しなくなる)
  ok=0
  for u in "$url" \
           "${url/download.savannah.gnu.org/download-mirror.savannah.gnu.org}" \
           "${url/ftpmirror.gnu.org/ftp.gnu.org/gnu}"; do
    if wget -nv --timeout=30 --tries=3 --waitretry=5 -O "$f" "$u"; then ok=1; break; fi
    rm -f "$f"
  done
  [ $ok = 1 ] || { echo "=== NG: could not download $f ==="; exit 1; }
  n=$((n + 1))
done < "$HERE/wget-list"

cp "$HERE/md5sums" "$SRC/md5sums"
if ! (cd "$SRC" && md5sum -c --quiet md5sums); then
  echo "=== NG: checksum mismatch (see above) ==="
  exit 1
fi
# 7.x と 8.x の展開は root で行うので、持ち主は root のままでよい。
echo "=== ALL OK: sources ($(wc -l < "$HERE/md5sums") files verified, $n downloaded) ==="
