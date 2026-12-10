# 試験用の部品(source して使う)。できあがったツリーのハードリンクの複製を作り、その中で、スクリプトを chroot で実行する。
# 本物のツリーには、何も書かない(新しいファイルを作るだけの試験に限る。既存のファイルを書き換えると、複製と本物が同じ中身を共有しているので、本物も変わる)。
# 使い方: run_in_copy 試験スクリプト [追加のファイル...](複製の中で /bin/bash で実行される。追加のファイルは複製の /tmp に置かれる)
R=${R:-/mnt/lfs-rebuild}; C=/mnt/sashimono-pm-test

run_in_copy() {
  local inner=$1; shift
  [ -x $R/usr/bin/pacman ] || { echo "NG: pacman is not in $R (run build-all.sh 11)"; return 1; }
  # ハードリンクの複製は、同じマウントの中でしか作れない。ビルドが残した自分自身へのバインドを外す
  mountpoint -q $R && umount $R
  mountpoint -q $R && { echo "tree is still a mountpoint"; return 1; }
  rm -rf $C; cp -al $R $C || { echo "copy failed"; return 1; }
  mkdir -p $C/{dev,proc,sys,run}
  cp "$inner" $C/tmp/inner.sh
  for f in "$@"; do cp -a "$f" $C/tmp/; done      # 追加で渡すファイル(複製の中の /tmp に置かれる)
  mount --bind $C $C; mount --make-rslave $C; mount --bind /dev $C/dev; mount --make-rslave $C/dev; mount -t devpts devpts -o gid=5,mode=0620 $C/dev/pts
  mount -t proc proc $C/proc; mount -t sysfs sysfs $C/sys; mount -t tmpfs tmpfs $C/run
  chroot $C /usr/bin/env -i HOME=/root TERM=dumb PATH=/usr/bin:/usr/sbin /bin/bash /tmp/inner.sh 2>&1
  # 試験で動いた fakeroot の常駐プロセスが終わるまで、少し待ってから外す
  sleep 3; for i in 1 2 3 4 5; do umount -R $C && break; sleep 3; done
  grep -q "$C" /proc/mounts && { echo "NG: $C is still mounted; not removing it"; return 1; }
  rm -rf $C
  echo "(試験用の複製を消した。$R は変更していない)"
}
