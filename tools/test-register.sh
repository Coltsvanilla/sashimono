#!/bin/bash
# ビルドの記録(track.sh)と、pacman の記録への登録(sashimono-register.py)の試験。WSL2 の Debian の root で実行する。
# できあがったツリーのハードリンクの複製の中で、次を通す(本物のツリーには、何も書かない)。
#   1. track_begin と track_end が、新しいファイルだけを記録する
#   2. 記録(手で作った、本物のファイルを指すもの)から、持ち主が決まり、pacman の記録に登録される
#   3. pacman -Q、-Qo、-Qk、-Ql が、登録された記録を読める
#   4. 記録にあるソフト(bash)を、新しい版のパッケージで置き換える(pacman -S)と、ファイルと記録が入れ替わる
#
#   bash tools/test-register.sh
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
REPO=$(dirname "$HERE")
source "$HERE/lib-chroot-copy.sh"
T=$(mktemp)
cat > $T << 'INNER'
set -u
cd /tmp
source /tmp/track.sh
echo "== 1. track"
TRACK_DIR=/var/lib/sashimono/track
rm -rf $TRACK_DIR
track_begin
mkdir -p /usr/share/newdir; echo hi > /usr/share/newdir/x; touch /usr/bin/newtool; ln -s newtool /usr/bin/newlink
track_end newpkg-2.5
cat $TRACK_DIR/*newpkg*.list | sort
echo "== 2. 手で作った記録(bash と coreutils の本物のファイルを指す)"
printf 'f usr/bin/bash\nl usr/bin/sh\nf usr/share/info/dir\n' > $TRACK_DIR/00002-ch08-bash.list
printf 'f usr/bin/ls\nf usr/bin/cat\nf usr/share/info/dir\n' > $TRACK_DIR/00003-ch08-coreutils.list
printf 'd usr/share/dbusdir\n' > $TRACK_DIR/00004-ch08-d-bus.list
mkdir -p /usr/share/dbusdir
python3 /tmp/sashimono-register.py --shared /tmp/shared-files.txt
echo "== 3. pacman が読む"
pacman -Q | head -20; echo "(合計 $(pacman -Q | wc -l) 個)"
pacman -Qo /usr/bin/bash /usr/bin/ls /usr/bin/newtool /usr/share/info/dir /etc/passwd
pacman -Ql newpkg | head
pacman -Qk newpkg bash 2>&1 | tail -3
echo "== 4. bash を、新しい版のパッケージで置き換える"
BASHVER=$(pacman -Q bash | cut -d' ' -f2); echo "いまの bash: $BASHVER"
mkdir -p /tmp/pk && chown user /tmp/pk
cat > /tmp/pk/PKGBUILD <<'PKG'
pkgname=bash
pkgver=99.0
pkgrel=1
pkgdesc="bash (test)"
arch=('x86_64')
license=('GPL')
package() {
  install -dm755 "$pkgdir/usr/bin"
  printf '#!/bin/sh\necho "fake bash 99.0"\n' > "$pkgdir/usr/bin/bash"; chmod 755 "$pkgdir/usr/bin/bash"
}
PKG
chown user /tmp/pk/PKGBUILD
su user -c 'cd /tmp/pk && makepkg -f --nodeps --noconfirm' > /tmp/mk.log 2>&1 || tail -15 /tmp/mk.log
cp /tmp/pk/*.pkg.tar.zst /var/lib/sashimono/repo/ && repo-add -q /var/lib/sashimono/repo/sashimono.db.tar.zst /var/lib/sashimono/repo/*.pkg.tar.zst
cp /usr/bin/bash /tmp/bash.real      # 置き換えられる前の bash(このあとも、この複製の中では、/bin/sh として使う)
pacman -Sy --noconfirm > /dev/null 2>&1
pacman -S --noconfirm bash 2>&1 | tail -8
pacman -Q bash; /usr/bin/bash; pacman -Qo /usr/bin/bash; pacman -Qo /usr/bin/sh
echo "== done"
INNER
run_in_copy $T "$REPO/scripts/lfs/track.sh" "$REPO/config/pacman/sashimono-register.py" "$REPO/config/pacman/shared-files.txt"
rm -f $T
