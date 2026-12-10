#!/bin/bash
# 基本システムが pacman に登録されていることの試験(段階4の第 2 段階)。WSL2 の Debian の root で実行する。
# 登録まで終わった(build-all.sh 11 の 18-register.sh まで済んだ)ツリーの、ハードリンクの複製の中で行う。本物のツリーには何も書かない。
#   1. 登録されたパッケージの数と版
#   2. 全ファイルの検査(pacman -Qk): 欠けているファイルが無い
#   3. ファイルの持ち主(pacman -Qo)
#   4. 登録されたファイルと衝突するパッケージは、持ち主の名前つきで拒否される
#   5. 基本のソフト(bc)を、新しい版のパッケージで置き換える(古いファイルが消えて、新しいものが入る)
#   6. 基本のソフト(dejagnu)を、pacman で消す
#
#   bash tools/test-base.sh
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
source "$HERE/lib-chroot-copy.sh"
T=$(mktemp)
cat > $T << 'INNER'
set -u
cd /tmp
# この試験は、署名を確かめるものではない(署名は tools/test-sign.sh)ので、複製の中だけ、署名の確認を外す。
# (sed -i は新しいファイルを作るので、本物のツリーの設定には響かない)
sed -i -e "s/^SigLevel.*/SigLevel = Never/" -e "s#^Server.*#Server = file:///var/lib/sashimono/repo#" /etc/pacman.conf
mkrepo() {  # mkrepo ディレクトリ: そこの PKGBUILD でパッケージを作り、リポジトリに登録する
  chown -R user $1
  su user -c "cd $1 && makepkg -f --nodeps --noconfirm" > /tmp/mk.log 2>&1 || { tail -15 /tmp/mk.log; return 1; }
  cp $1/*.pkg.tar.zst /var/lib/sashimono/repo/
  rm -f /var/lib/sashimono/repo/sashimono.db* /var/lib/sashimono/repo/sashimono.files*
  repo-add -q /var/lib/sashimono/repo/sashimono.db.tar.zst /var/lib/sashimono/repo/*.pkg.tar.zst
}
echo "== 1. 登録の状態"
echo "パッケージ数: $(pacman -Q 2>/dev/null | wc -l)"
echo "記録を読むときの警告(unknown key など): $(pacman -Q 2>&1 >/dev/null | grep -vc "database file for")"
pacman -Q bash coreutils linux glibc firefox pacman systemd gcc sashimono-base
echo "== 2. pacman -Qk(欠けのあるものだけ表示)"
pacman -Qk 2>&1 | grep -v " 0 missing files" | head -10
echo "(検査 終了。上に何も無ければ、欠けは無い)"
echo "== 3. pacman -Qo"
pacman -Qo /usr/bin/ls /usr/bin/bash /usr/lib/libc.so.6 /opt/firefox/firefox /usr/bin/pacman /etc/passwd /usr/bin/xfce4-terminal /usr/bin/gcc /usr/lib/systemd/systemd
pacman -Qo $(ls /boot/vmlinuz-*)
echo "== 4. 衝突"
mkdir -p /tmp/pk2; cat > /tmp/pk2/PKGBUILD <<'PKG'
pkgname=sashimono-conflict
pkgver=1
pkgrel=1
arch=('x86_64')
package() { install -dm755 "$pkgdir/usr/bin"; echo x > "$pkgdir/usr/bin/ls"; }
PKG
mkrepo /tmp/pk2; pacman -Sy --noconfirm > /dev/null 2>&1
pacman -S --noconfirm sashimono-conflict 2>&1 | tail -3
echo "== 5. bc を置き換える"
echo "いまの bc: $(pacman -Q bc); ファイル数 $(pacman -Ql bc | wc -l)"; echo "1+2" | bc
pacman -Ql bc | grep -v '/$' | sed 's/^bc //'
mkdir -p /tmp/pk3; cat > /tmp/pk3/PKGBUILD <<'PKG'
pkgname=bc
pkgver=99.0
pkgrel=1
arch=('x86_64')
license=('GPL')
package() {
  install -dm755 "$pkgdir/usr/bin"
  printf '#!/bin/sh\necho "new bc 99.0"\n' > "$pkgdir/usr/bin/bc"; chmod 755 "$pkgdir/usr/bin/bc"
}
PKG
mkrepo /tmp/pk3; pacman -Sy --noconfirm > /dev/null 2>&1
pacman -S --noconfirm bc 2>&1 | tail -4
echo "いまの bc: $(pacman -Q bc)"; bc; ls /usr/share/man/man1/bc.1* /usr/bin/dc 2>&1 | head -3
echo "== 6. dejagnu を消す"
echo "ファイル数 $(pacman -Ql dejagnu | wc -l)"; ls /usr/bin/runtest
pacman -R --noconfirm dejagnu 2>&1 | tail -3
ls /usr/bin/runtest /usr/share/dejagnu 2>&1 | head -2; pacman -Q dejagnu 2>&1 | tail -1
echo "== done"
INNER
run_in_copy $T
rm -f $T
