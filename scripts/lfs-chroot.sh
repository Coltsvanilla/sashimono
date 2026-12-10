#!/bin/bash
# WSL2 の Debian で root として実行する。
# 仮想ファイルシステムをつないで、LFS の chroot に入る。
# 並列数は JOBS で変えられる(例: JOBS=4 lfs-chroot)。
set -e

LFS=/mnt/lfs
JOBS=${JOBS:-8}

[ "$(id -u)" = 0 ] || { echo "root で実行してください: wsl -d Debian -u root"; exit 1; }
[ -x "$LFS/usr/bin/env" ] || { echo "$LFS に LFS のファイルがありません"; exit 1; }

# chroot の "/" がマウントポイントでないと、unshare(8.77 のテストなど)が失敗する。
# WSL2 の /mnt/lfs はただのフォルダなので、自分自身に bind する。
if ! mountpoint -q $LFS; then
  for d in run sys proc dev; do
    if mountpoint -q $LFS/$d; then
      umount -R $LFS/$d || { echo "chroot をすべて閉じ、PowerShell で wsl --shutdown を実行してからやり直してください"; exit 1; }
    fi
  done
  mount -v --bind $LFS $LFS
fi

mountpoint -q $LFS/dev     || mount -v --bind /dev $LFS/dev
mountpoint -q $LFS/dev/pts || mount -vt devpts devpts -o gid=5,mode=0620 $LFS/dev/pts
mountpoint -q $LFS/proc    || mount -vt proc proc $LFS/proc
mountpoint -q $LFS/sys     || mount -vt sysfs sysfs $LFS/sys
mountpoint -q $LFS/run     || mount -vt tmpfs tmpfs $LFS/run
if [ -h $LFS/dev/shm ]; then
  install -v -d -m 1777 "$LFS$(realpath /dev/shm)"
else
  mountpoint -q $LFS/dev/shm || mount -vt tmpfs -o nosuid,nodev tmpfs $LFS/dev/shm
fi

exec chroot "$LFS" /usr/bin/env -i   \
    HOME=/root                       \
    TERM="$TERM"                     \
    PS1='(lfs chroot) \u:\w\$ '      \
    PATH=/usr/bin:/usr/sbin          \
    MAKEFLAGS="-j$JOBS"              \
    TESTSUITEFLAGS="-j$JOBS"         \
    /bin/bash --login "$@"
