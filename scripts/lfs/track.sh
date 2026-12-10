# ビルドしたソフトごとに、入れた(変えた)ファイルの一覧を記録する部品。
# 段階4のパッケージ管理(第 2 段階)のため。仕組みは docs/stage4-pacman.md。
#   track_begin        ビルドの前に呼ぶ(目印のファイルを作る)
#   track_end 名前      ビルドが成功したあとに呼ぶ(目印より新しく変わったファイルを、記録に書く)
# 記録は /var/lib/sashimono/track/連番-名前.list(1 行: 種類 パス。種類は f ファイル、l リンク、d ディレクトリ)。
# 変わったかどうかは、ctime(変えたときに必ず更新され、tar の展開などでも保たれない)で見る。
# 記録の失敗は、ビルドを止めない(パッケージの記録が欠けるだけ)。
# 実際の登録(所有者を決めて pacman の記録に書く)は、ビルドの最後の scripts/blfs/18-register.sh。
TRACK_DIR=${TRACK_DIR:-/var/lib/sashimono/track}

track_begin() {
  { mkdir -p "$TRACK_DIR" && touch "$TRACK_DIR/.mark" && sleep 0.1; } 2> /dev/null || true
}

track_end() {
  local name=$1 n out
  {
    [ -e "$TRACK_DIR/.mark" ] || return 0
    sleep 0.1
    # 連番は、登録のあとに移した記録(/sources/blfs/logs/track)の続きから付ける
    # (あとから足したソフトの記録が、古い記録の後ろになるように)
    n=$(cat "$TRACK_DIR/.seq" 2> /dev/null || echo 0)
    m=$(ls /sources/blfs/logs/track 2> /dev/null | sed -n 's/^0*\([0-9][0-9]*\)-.*/\1/p' | sort -n | tail -n 1)
    if [ -n "$m" ] && [ "$m" -gt "$n" ]; then n=$m; fi
    n=$((n + 1)); echo $n > "$TRACK_DIR/.seq"
    out=$(printf '%s/%05d-%s.list' "$TRACK_DIR" "$n" "${name//\//_}")
    # 記録しない場所: ソース、作業用、ログ、利用者のもの、記録そのもの、仮想ファイルシステム
    find / -xdev \( -path /sources -o -path /tmp -o -path /var/tmp -o -path /root -o -path /home \
        -o -path /run -o -path /dev -o -path /proc -o -path /sys -o -path /mnt -o -path /media \
        -o -path /var/log -o -path /var/cache -o -path /var/lib/sashimono -o -path /var/lib/blfs-built \
        -o -path /var/lib/pacman -o -path /lost+found \) -prune -o \
        -cnewer "$TRACK_DIR/.mark" \( -type f -o -type l -o -type d \) -printf '%y %P\n' > "$out.tmp" \
      && mv "$out.tmp" "$out"
  } 2> /dev/null || true
}
