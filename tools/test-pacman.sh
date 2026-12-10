#!/bin/bash
# pacman と makepkg の試験。WSL2 の Debian の root で、できあがったツリーのハードリンクの複製の中で実行する
# (複製の作り方は tools/lib-chroot-copy.sh)。本物のツリーには、何も書かない。
# 複製の中で、試験用のパッケージを作って(makepkg)、リポジトリに登録して(repo-add)、
# 入れる、調べる、更新する(設定ファイルを直してあるときの .pacnew)、消す(.pacsave)、
# すでにあるファイルと衝突するパッケージを入れる(拒否される)、までを通す。結果は、画面を見て判断する。
#
#   bash tools/test-pacman.sh          (先に、build-all.sh 11 で 17-pacman.sh まで済ませておく)
set -u
source "$(dirname "$(readlink -f "$0")")/lib-chroot-copy.sh"
T=$(mktemp)
cat > $T << 'INNER'
set -u
cd /tmp
# この試験は、署名を確かめるものではない(署名は tools/test-sign.sh)ので、複製の中だけ、署名の確認を外す。
# (sed -i は新しいファイルを作るので、本物のツリーの設定には響かない)
sed -i -e "s/^SigLevel.*/SigLevel = Never/" -e "s#^Server.*#Server = file:///var/lib/sashimono/repo#" /etc/pacman.conf
echo "== users"; awk -F: '$3>=1000 && $3<65534{print $1}' /etc/passwd
mkpkg() { # mkpkg VER: 試験パッケージを作る(一般ユーザーで)
  rm -rf /tmp/pk && mkdir -p /tmp/pk && chown user /tmp/pk
  cat > /tmp/pk/PKGBUILD <<PKG
pkgname=sashimono-hello
pkgver=$1
pkgrel=1
pkgdesc="pacman test package"
arch=('x86_64')
license=('MIT')
backup=('etc/sashimono-hello.conf')
package() {
  install -dm755 "\$pkgdir/usr/bin" "\$pkgdir/etc"
  printf '#!/bin/sh\necho hello from pacman $1\n' > "\$pkgdir/usr/bin/sashimono-hello"
  chmod 755 "\$pkgdir/usr/bin/sashimono-hello"
  echo "conf $1" > "\$pkgdir/etc/sashimono-hello.conf"
}
PKG
  chown user /tmp/pk/PKGBUILD
  su user -c 'cd /tmp/pk && makepkg -f --nodeps --noconfirm' > /tmp/makepkg.log 2>&1 || { tail -20 /tmp/makepkg.log; return 1; }
  cp /tmp/pk/*.pkg.tar.zst /var/lib/sashimono/repo/
  rm -f /var/lib/sashimono/repo/sashimono.db* /var/lib/sashimono/repo/sashimono.files*
  repo-add -q /var/lib/sashimono/repo/sashimono.db.tar.zst /var/lib/sashimono/repo/*.pkg.tar.zst
}
echo "== makepkg 1.0"; mkpkg 1.0 && ls -l /var/lib/sashimono/repo
echo "== pacman -Sy / -S"; pacman -Sy --noconfirm 2>&1 | tail -3; pacman -Ss sashimono-hello; pacman -S --noconfirm sashimono-hello 2>&1 | tail -6
echo "== run"; sashimono-hello; cat /etc/sashimono-hello.conf
echo "== query"; pacman -Q sashimono-hello; pacman -Ql sashimono-hello; pacman -Qo /usr/bin/sashimono-hello; pacman -Qk sashimono-hello
echo "== user edits conf, then upgrade to 1.1"; echo "my edit" > /etc/sashimono-hello.conf
mkpkg 1.1 && pacman -Syu --noconfirm 2>&1 | tail -6
sashimono-hello; echo "conf now: $(cat /etc/sashimono-hello.conf)"; ls /etc/sashimono-hello.conf*
echo "== remove"; pacman -R --noconfirm sashimono-hello 2>&1 | tail -3; ls /usr/bin/sashimono-hello 2>&1 | head -1; ls /etc/sashimono-hello.conf*
echo "== file conflict with an unowned file (base system file)"
mkdir -p /tmp/pk2 && chown user /tmp/pk2 && cat > /tmp/pk2/PKGBUILD <<'PKG'
pkgname=sashimono-conflict
pkgver=1
pkgrel=1
arch=('x86_64')
package() { install -dm755 "$pkgdir/usr/bin"; echo x > "$pkgdir/usr/bin/ls"; }
PKG
chown user /tmp/pk2/PKGBUILD
su user -c 'cd /tmp/pk2 && makepkg -f --nodeps --noconfirm' > /tmp/mk2.log 2>&1
cp /tmp/pk2/*.pkg.tar.zst /var/lib/sashimono/repo/; rm -f /var/lib/sashimono/repo/sashimono.db* /var/lib/sashimono/repo/sashimono.files*; repo-add -q /var/lib/sashimono/repo/sashimono.db.tar.zst /var/lib/sashimono/repo/*.pkg.tar.zst
pacman -Sy --noconfirm > /dev/null 2>&1; pacman -S --noconfirm sashimono-conflict 2>&1 | tail -4
echo "== done"
INNER
run_in_copy $T
rm -f $T
