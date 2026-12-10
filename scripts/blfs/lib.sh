# BLFS のビルドに使う共通部品。まとまりごとのスクリプトから読み込む。
# 画面のメッセージは英語(Linux コンソールは日本語を表示できないため)。
#
# - 済んだパッケージは /var/lib/blfs-built に記録し、次の実行では飛ばす
# - 失敗したら止まる。ログは /sources/blfs/logs/ に残る

set -eo pipefail

[ "$(id -u)" = 0 ] || { echo "Run this with sudo"; exit 1; }
[ -e /etc/lfs-release ] || { echo "Run this on the LFS system"; exit 1; }

SRC=/sources/blfs
LOGS=$SRC/logs
WORK=$SRC/work
DONE=/var/lib/blfs-built
mkdir -p $SRC $LOGS $WORK $DONE

umask 022
# パッケージごとのファイルの記録(あれば。ビルドの記録用: scripts/lfs/track.sh)
[ -f /sources/scripts/track.sh ] && source /sources/scripts/track.sh
if ! declare -F track_begin > /dev/null; then track_begin() { :; }; track_end() { :; }; fi
export LANG=C.UTF-8 LC_ALL=C.UTF-8
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS="-j$(nproc)"

# ソースを取得して、チェックサムを確認する。3 つ目は保存する名前(省略すると URL の最後)
fetch() {
  local url=$1 md5=$2
  local file=$SRC/${3:-${url##*/}}
  if ! echo "$md5  $file" | md5sum -c --status 2>/dev/null; then
    wget -nv -O "$file.part" "$url" || { echo "=== NG: download $url ==="; exit 1; }
    mv "$file.part" "$file"
  fi
  echo "$md5  $file" | md5sum -c --status || { echo "=== NG: checksum $file ==="; exit 1; }
}

# 使い方: pkg URL MD5 [保存する名前] << 'EOF'
#           展開したソースの中で実行するコマンド(1行に1つ。&& でつながない)
#         EOF
# 保存する名前は「名前-版.tar.*」にする(パッケージの名前と版は、ここから決まる)
pkg() {
  local url=$1 md5=$2 cmds
  local file=${3:-${url##*/}}
  local name=${file%.tar.*}
  cmds=$(cat)

  if [ -e "$DONE/$name" ]; then
    echo "--- skip: $name"
    return 0
  fi
  echo ">>> $name ($(date +%H:%M))"
  fetch "$url" "$md5" "$file"
  rm -rf "$WORK/$name"
  mkdir -p "$WORK/$name"
  tar -xf "$SRC/$file" -C "$WORK/$name" --strip-components=1

  track_begin
  if ! (cd "$WORK/$name" && bash -e -o pipefail -c "$cmds") > "$LOGS/$name.log" 2>&1 < /dev/null; then
    tail -n 25 "$LOGS/$name.log"
    echo "=== NG: $name === (log: $LOGS/$name.log)"
    exit 1
  fi
  ldconfig
  track_end "$name"
  rm -rf "$WORK/$name"
  touch "$DONE/$name"
  echo "=== OK: $name ==="
}
