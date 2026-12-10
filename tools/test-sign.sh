#!/bin/bash
# パッケージの署名の試験(段階4の第 3 段階)。WSL2 の Debian の root で、できあがったツリーのハードリンクの複製の中で実行する。
# (複製の作り方は tools/lib-chroot-copy.sh。本物のツリーには何も書かない。)
#   1. 鍵の束(keyring)が空のままだと、署名つきのリポジトリは使えない
#   2. 配っている公開鍵(/usr/share/pacman/keyrings)を pacman-key --populate sashimono で入れると、使える
#   3. 署名のあるパッケージは入る
#   4. 中身を書き換えられたパッケージは、拒否される
#   5. 署名のないパッケージは、拒否される
#   6. 知らない鍵の署名のパッケージは、拒否される
#   7. データベースに署名がないと、拒否される
#   8. 初回起動で鍵の束を作るサービスが、入っている
# 署名の秘密鍵は、複製の /tmp に一時的に写す(複製と一緒に消える)。
#
#   bash tools/test-sign.sh
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
source "$HERE/lib-chroot-copy.sh"
KEYS=${SASHIMONO_GNUPGHOME:-/root/.sashimono-keys/gnupg}
[ -d "$KEYS" ] || { echo "NG: no signing key at $KEYS"; exit 1; }
TMPD=$(mktemp -d)
tar -C "$KEYS" -cf $TMPD/gnupg.tar .
T=$TMPD/inner.sh
cat > $T << 'INNER'
set -u
cd /tmp
mkdir -p gnupg && tar -C gnupg -xf gnupg.tar && chmod 700 gnupg
export SASHIMONO_GNUPGHOME=/tmp/gnupg
sed -i 's#^Server.*#Server = file:///var/lib/sashimono/repo#' /etc/pacman.conf   # 複製の中だけ、手元のリポジトリに向ける
REPO=/var/lib/sashimono/repo
mkpkg() { # mkpkg NAME VER [EXTRA]
  rm -rf /tmp/pk && mkdir -p /tmp/pk && chown user /tmp/pk
  cat > /tmp/pk/PKGBUILD <<PKG
pkgname=$1
pkgver=$2
pkgrel=1
pkgdesc="signing test package"
arch=('x86_64')
package() { install -dm755 "\$pkgdir/usr/bin"; printf '#!/bin/sh\necho signed $1 $2 ${3:-}\n' > "\$pkgdir/usr/bin/$1"; chmod 755 "\$pkgdir/usr/bin/$1"; }
PKG
  chown user /tmp/pk/PKGBUILD
  su user -c 'cd /tmp/pk && makepkg -f --nodeps --noconfirm' > /tmp/makepkg.log 2>&1 || { tail -20 /tmp/makepkg.log; return 1; }
  cp /tmp/pk/*.pkg.tar.zst $REPO/
}
mkdb() { rm -f $REPO/sashimono.db* $REPO/sashimono.files*; repo-add -q $REPO/sashimono.db.tar.zst $REPO/*.pkg.tar.zst; }
sigdb() { GNUPGHOME=/tmp/gnupg gpg --batch -q --pinentry-mode loopback --passphrase '' --detach-sign --no-armor -o $REPO/sashimono.db.tar.zst.sig $REPO/sashimono.db.tar.zst; ln -sf sashimono.db.tar.zst.sig $REPO/sashimono.db.sig; }
ok()  { if [ $? -eq 0 ]; then echo "  OK : $1"; else echo "  NG : $1"; FAIL=1; fi; }
FAIL=0
expect_fail() { # expect_fail 説明 コマンド...
  local msg=$1; shift
  if "$@" > /tmp/out.log 2>&1; then echo "  NG : $msg (通ってしまった)"; FAIL=1; else echo "  OK : $msg"; grep -iE "signature|trust|key|invalid|missing|failed|error" /tmp/out.log | head -3 | sed 's/^/        /'; fi
}
grep -E '^SigLevel' /etc/pacman.conf

echo "== 準備: パッケージを作って、署名する"
rm -f $REPO/*.pkg.tar.zst
mkpkg sashimono-sig 1.0 && mkdb && bash /tmp/sign-repo.sh $REPO
ls $REPO

echo "== 1. 鍵の束が空だと使えない"
ls /etc/pacman.d/gnupg
expect_fail "鍵の束なし: pacman -Sy が失敗する" pacman -Sy --noconfirm

echo "== 2. 鍵の束を作って、配っている公開鍵を入れる"
pacman-key --init > /tmp/init.log 2>&1; ok "pacman-key --init"
pacman-key --populate sashimono > /tmp/pop.log 2>&1; ok "pacman-key --populate sashimono"; tail -3 /tmp/pop.log
pacman-key --list-keys 2>&1 | grep -A1 -i sashimono | head -4

echo "== 3. 署名のあるパッケージは入る"
pacman -Sy --noconfirm > /tmp/out.log 2>&1; ok "pacman -Sy(データベースの署名の確認)"; tail -2 /tmp/out.log
pacman -S --noconfirm sashimono-sig > /tmp/out.log 2>&1; ok "pacman -S sashimono-sig"; tail -3 /tmp/out.log
sashimono-sig; pacman -Q sashimono-sig
pacman -R --noconfirm sashimono-sig > /dev/null 2>&1

echo "== 4. 署名のあとで、中身をすり替えられたパッケージは拒否される"
mkpkg sashimono-sig 2.0 && mkdb && bash /tmp/sign-repo.sh $REPO > /dev/null
f=$(ls $REPO/sashimono-sig-2.0*.pkg.tar.zst)
cp $f /tmp/good.pkg; cp $f.sig /tmp/good.pkg.sig
mkpkg sashimono-sig 2.0 evil                       # 同じ名前と版で、中身の違うパッケージ
mkdb
sigdb   # データベースだけ、正しく署名しなおす
cp /tmp/good.pkg.sig $f.sig                   # パッケージの署名は、もとのパッケージのまま
rm -f /var/lib/pacman/sync/sashimono.db*; pacman -Sy --noconfirm > /dev/null 2>&1   # 同じ秒に作りなおすと「更新なし」とみなされるので、手元の写しを消す
expect_fail "すり替えたパッケージ: pacman -S が失敗する" pacman -S --noconfirm sashimono-sig

echo "== 5. 署名のないパッケージは拒否される"
cp /tmp/good.pkg $f; rm -f $f.sig; mkdb
sigdb
rm -f /var/lib/pacman/sync/sashimono.db*; pacman -Sy --noconfirm > /dev/null 2>&1   # 同じ秒に作りなおすと「更新なし」とみなされるので、手元の写しを消す
expect_fail "署名なし: pacman -S が失敗する" pacman -S --noconfirm sashimono-sig

echo "== 6. 知らない鍵の署名のパッケージは拒否される"
mkdir -p /tmp/gnupg2 && chmod 700 /tmp/gnupg2
GNUPGHOME=/tmp/gnupg2 gpg --batch -q --pinentry-mode loopback --passphrase '' --quick-generate-key "Someone Else <x@example.invalid>" ed25519 sign never 2>/dev/null
GNUPGHOME=/tmp/gnupg2 gpg --batch -q --pinentry-mode loopback --passphrase '' --detach-sign --no-armor -o $f.sig $f
rm -f /var/lib/pacman/sync/sashimono.db*; pacman -Sy --noconfirm > /dev/null 2>&1   # 同じ秒に作りなおすと「更新なし」とみなされるので、手元の写しを消す
expect_fail "別の鍵: pacman -S が失敗する" pacman -S --noconfirm sashimono-sig

echo "== 7. データベースに署名がないと拒否される"
rm -f $REPO/sashimono.db.sig $REPO/sashimono.db.tar.zst.sig
expect_fail "データベースの署名なし: pacman -Sy が失敗する" pacman -Sy --noconfirm

echo "== 8. 初回起動のサービス"
ls -l /etc/systemd/system/pacman-keyring-init.service /etc/systemd/system/multi-user.target.wants/pacman-keyring-init.service
ls /usr/share/pacman/keyrings/
pacman -Qk pacman | tail -1
ldd /usr/bin/pacman | grep -E "gpgme|assuan"
for h in /tmp/gnupg /tmp/gnupg2 /etc/pacman.d/gnupg; do gpgconf --homedir $h --kill all 2>/dev/null; done   # 常駐の gpg-agent を止める(止めないと、複製を外せない)
echo
if [ $FAIL -eq 0 ]; then echo "=== 署名の試験: すべて OK ==="; else echo "=== 署名の試験: NG あり ==="; fi
INNER
run_in_copy $T $TMPD/gnupg.tar "$HERE/sign-repo.sh"
rm -rf $TMPD
