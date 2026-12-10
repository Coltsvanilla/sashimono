#!/bin/bash
# LFS 本体を、空のフォルダから最後まで作る(WSL2 の Debian の root で実行する)。
#
#   sudo bash build-all.sh              # 最初から。途中で止まったら、同じコマンドで続きから進む
#   sudo bash build-all.sh --list       # 段階の一覧
#   sudo bash build-all.sh 05           # 05 から後ろだけ(前の段階は終わっている前提)
#   sudo bash build-all.sh 02 03        # 02 から 03 まで
#
# 環境変数
#   LFS=/mnt/lfs-rebuild   作る場所(既定)。今の /mnt/lfs とは別にしてある
#   JOBS=8                 並列数(既定は CPU の数)
#   RUN_TESTS=1            8章のテストも実行する(数時間かかる。既定は 0)
#
# ログ: $LFS/sources/logs/名前.log   終わった印: $LFS/sources/.done/名前
# やり直したい step は、その印を消す(rm $LFS/sources/.done/名前)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

# 段階の一覧: 番号  実行する場所  スクリプト
STAGES=(
  "00 host   00-host.sh"
  "01 host   01-sources.sh"
  "02 lfs    02-cross-toolchain.sh"
  "03 lfs    03-temp-tools.sh"
  "04 host   04-chroot-prep.sh"
  "05 chroot 05-chroot-temp.sh"
  "06 chroot 06-system-1.sh"
  "07 chroot 07-system-2.sh"
  "08 chroot 08-config.sh"
  "09 chroot 09-kernel.sh"
  "10 host   10-blfs-prep.sh"
  "11 chroot 11-blfs.sh"
  "12 host   12-image.sh"
  "13 host   13-iso.sh"
)

if [ "$1" = --list ]; then
  printf '%s\n' "${STAGES[@]}"
  exit 0
fi
FROM=${1:-00}
TO=${2:-99}

# lfs ユーザーは、環境を空にして切り替える(本の 4.4 と同じ)。
run_lfs() {
  runuser -u lfs -- /usr/bin/env -i HOME=/home/lfs TERM="${TERM:-dumb}" \
      LFS="$LFS" JOBS="$JOBS" /bin/bash "$LFS/sources/scripts/$1"
}

started=$SECONDS
for s in "${STAGES[@]}"; do
  read -r num where script <<< "$s"
  [[ "$num" < "$FROM" || "$num" > "$TO" ]] && continue
  echo
  echo "################ stage $num: $script ($where)"
  case $where in
    host)   bash "$HERE/$script" ;;
    lfs)    sync_scripts
            run_lfs "$script" ;;
    chroot) mount_vfs
            sync_scripts
            in_chroot "$script" ;;
  esac
done
umount_vfs

echo
echo "=== BUILD OK ($((SECONDS - started))s) ==="
