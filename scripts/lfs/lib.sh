# LFS 本体(2〜10章)を作るスクリプトの共通部品。各スクリプトの先頭で読み込む:
#   source "$(dirname "$(readlink -f "$0")")/lib.sh" host|lfs|chroot
#
# 実行する場所(モード)
#   host   ... ビルド用の Debian(WSL2)の root。chroot の外
#   lfs    ... ビルド用の Debian の lfs ユーザー。5〜6章の道具を作る(本の4章の環境)
#   chroot ... 作りかけの LFS の中の root(7章の途中から)
#
# 設定(環境変数で変えられる)
#   LFS        作る場所。既定は /mnt/lfs-rebuild(今ある /mnt/lfs とは別)
#   JOBS       並列数。既定は CPU の数
#   RUN_TESTS  1 にすると 8章のテストも実行する(数時間かかる。既定は 0)
set -eo pipefail

MODE=${1:?"lib.sh needs a mode: host | lfs | chroot"}
HERE=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
export LFS=${LFS:-/mnt/lfs-rebuild}
export RUN_TESTS=${RUN_TESTS:-0}
JOBS=${JOBS:-$(nproc)}

case $MODE in
  host)
    [ "$(id -u)" = 0 ] || { echo "Run this as root"; exit 1; }
    SRC=$LFS/sources
    ;;
  lfs)
    [ "$(id -un)" = lfs ] || { echo "Run this as the lfs user"; exit 1; }
    SRC=$LFS/sources
    # 本の 4.4 の環境。ホストのコマンドと切り離して、作った道具を優先する。
    export LC_ALL=POSIX
    export LFS_TGT=$(uname -m)-lfs-linux-gnu
    export PATH=$LFS/tools/bin:/usr/bin
    [ -L /bin ] && : || PATH=/bin:$PATH
    export CONFIG_SITE=$LFS/usr/etc/config.site
    export MAKEFLAGS="-j$JOBS"
    ;;
  chroot)
    [ "$(id -u)" = 0 ] || { echo "Run this as root"; exit 1; }
    [ -d /sources ] && [ ! -e /etc/debian_version ] || { echo "Run this inside the LFS chroot"; exit 1; }
    SRC=/sources
    export PATH=/usr/bin:/usr/sbin
    export MAKEFLAGS="-j$JOBS"
    export TESTSUITEFLAGS="-j$JOBS"
    ;;
  *) echo "unknown mode: $MODE"; exit 1 ;;
esac

LOGS=$SRC/logs
[ "$MODE" = chroot ] && source "$HERE/track.sh"
DONE=$SRC/.done
mkdir -p "$LOGS" "$DONE"
# lfs ユーザー(5〜6章)も同じ場所に書くので、誰でも書けるようにする(sources と同じ)。
[ "$MODE" = lfs ] || chmod 1777 "$LOGS" "$DONE"
umask 022

# step 名前 << 'STEP_END' ... STEP_END
#   標準入力のコマンドを、独立したシェルで実行する。
#   - 名前の目印があれば飛ばす(途中から再開できる)
#   - ログは $LOGS/名前.log、実行した内容は $LOGS/名前.sh に残る
#   - 1つでも失敗したら、そこで全体を止める
step() {
  local name=$1 script=$LOGS/$1.sh log=$LOGS/$1.log t0=$SECONDS
  cat > "$script"
  if [ -e "$DONE/$name" ]; then
    echo "--- skip: $name (already done)"
    return 0
  fi
  echo ">>> $name"
  [ "$MODE" = chroot ] && track_begin
  { echo 'T=skipped; T1=skipped'; cat "$script"; } > "$script.run"
  # +h: 作った道具をすぐ使えるようにする(本の 4.4)。
  if ! bash +h -e -o pipefail "$script.run" > "$log" 2>&1; then
    echo "=== NG: $name ==="
    echo "log: $log"
    tail -n 25 "$log"
    exit 1
  fi
  rm -f "$script.run"
  [ "$MODE" = chroot ] && track_end "$name"
  touch "$DONE/$name"
  echo "=== OK: $name ($((SECONDS - t0))s) ==="
}

# 後から読んで分かるように、見出しだけの印。
section() { echo; echo "######## $*"; }

# ---- chroot の出入り(host モードの root から使う) ----

# 仮想ファイルシステムを $LFS につなぐ(本の 7.3)。すでにつながっているものは飛ばす。
mount_vfs() {
  local R=${1:-$LFS}
  mkdir -p $R/{dev,proc,sys,run}
  # chroot の "/" がマウントポイントでないと、unshare を使うテストが失敗する。
  # WSL2 の $R はただのフォルダなので、自分自身に bind する。
  # WSL2 ではマウントが「共有」なので、片方向(rslave)にする。そうしないと、別のツリーのビルドが
  # /dev/pts を外したときに、こちらの /dev/pts まで一緒に外れる(2026-12-10、同時に 2 つ流して起きた)
  mountpoint -q $R         || { mount --bind $R $R && mount --make-rslave $R; }
  mountpoint -q $R/dev     || { mount --bind /dev $R/dev && mount --make-rslave $R/dev; }
  mountpoint -q $R/dev/pts || mount -t devpts devpts -o gid=5,mode=0620 $R/dev/pts
  mountpoint -q $R/proc    || mount -t proc proc $R/proc
  mountpoint -q $R/sys     || mount -t sysfs sysfs $R/sys
  mountpoint -q $R/run     || mount -t tmpfs tmpfs $R/run
  if [ -h $R/dev/shm ]; then
    install -d -m 1777 $R$(realpath /dev/shm)
  else
    mountpoint -q $R/dev/shm || mount -t tmpfs -o nosuid,nodev tmpfs $R/dev/shm
  fi
}

# つないだものを外す。$LFS 自身の bind は残す(成功したら外してもよいが、害はない)。
umount_vfs() {
  local R=${1:-$LFS}
  local m
  for m in dev/shm dev/pts dev proc sys run; do
    mountpoint -q $R/$m && umount -R $R/$m || true
  done
}

# in_chroot スクリプト名 ... : $LFS/sources/scripts/ の中のスクリプトを、LFS の中の root として実行する。
in_chroot() {
  chroot "$LFS" /usr/bin/env -i \
      HOME=/root TERM="${TERM:-dumb}" \
      PATH=/usr/bin:/usr/sbin \
      JOBS="$JOBS" RUN_TESTS="$RUN_TESTS" \
      DISTRO_USER="${DISTRO_USER:-user}" SUDO_USER="${DISTRO_USER:-user}" \
      /bin/bash "/sources/scripts/$@"
}

# このスクリプト一式を $LFS/sources/scripts/ にコピーする(chroot の中から使うため)。
# 更新を反映するため、chroot の段階の前に毎回コピーし直す。
sync_scripts() {
  rm -rf "$LFS/sources/scripts" "$LFS/sources/config" "$LFS/sources/blfs-scripts" "$LFS/sources/distro-docs"
  cp -a "$HERE" "$LFS/sources/scripts"
  # ライセンスの一覧と、文面を取り出す道具(scripts/blfs/24-licenses.sh が使う)
  mkdir -p "$LFS/sources/distro-docs"
  for f in tools/license-scan.sh docs/licenses.md docs/licenses.tsv LICENSE; do
    [ ! -f "$HERE/../../$f" ] || cp "$HERE/../../$f" "$LFS/sources/distro-docs/"
  done
  # カーネルの設定など(リポジトリの config/)。スクリプトの2つ上の階層にある。
  [ ! -d "$HERE/../../config" ] || cp -a "$HERE/../../config" "$LFS/sources/config"
  # BLFS のスクリプト(スクリプトの1つ上の階層の blfs/)
  [ ! -d "$HERE/../blfs" ] || cp -a "$HERE/../blfs" "$LFS/sources/blfs-scripts"
}
