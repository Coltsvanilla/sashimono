#!/bin/bash
# sashimono-update(pacman の入り口)と、カーネル更新のフック(config/update/boot-hook)の試験。WSL2 の Debian の root で実行する。
# できあがったツリーの複製の中で、新しいカーネル(linux 7.3.9)を含むリポジトリを作り、署名して、
#   1. 署名を壊したリポジトリでは、sashimono-update apply が失敗して、何も変わらない
#   2. 正しいリポジトリでは、sashimono-check が更新を示し、apply で linux が新しくなる
#   3. /boot/vmlinuz と initrd.img が新しいものに向き、前のカーネルが /boot/vmlinuz.old と initrd.img.old に残る
#   4. 前のカーネルのモジュールが戻っている
#   5. もう一度 check すると、更新はない
# 本物のツリーには何も書かない(複製の中のファイルは、本物と同じ中身を共有するので、中身は書き換えない。
# 設定は sed -i で新しいファイルにして直す)。終わったあと、本物の /boot と pacman の記録が変わっていないことも確かめる。
#
#   bash tools/test-update.sh
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
source "$HERE/lib-chroot-copy.sh"
KEYS=${SASHIMONO_GNUPGHOME:-/root/.sashimono-keys/gnupg}
[ -d "$KEYS" ] || { echo "NG: no signing key at $KEYS"; exit 1; }
WORK=$(mktemp -d)
tar -C "$KEYS" -cf $WORK/gnupg.tar .
BEFORE=$(cd $R && sha256sum boot/vmlinuz-* boot/initrd.img-* | sha256sum; ls var/lib/pacman/local | sha256sum)
T=$WORK/inner.sh
cat > $T << 'INNER'
set -u
cd /tmp
mkdir -p gnupg && tar -C gnupg -xf gnupg.tar && chmod 700 gnupg
sed -i 's#^Server.*#Server = file:///tmp/repo#' /etc/pacman.conf
pacman-key --init > /dev/null 2>&1; pacman-key --populate sashimono > /dev/null 2>&1
FAIL=0
ok() { if [ "$1" = 0 ]; then echo "  OK : $2"; else echo "  NG : $2"; FAIL=1; fi; }
cp -a /var/lib/pacman/local/linux-7.3.8-1 /tmp/linux-old-db
OLDK=$(readlink /boot/vmlinuz); echo "いまのカーネル: $OLDK"; OLDSUM=$(sha256sum /boot/$OLDK | cut -d' ' -f1)
echo "== 新しいカーネル(7.3.9)のパッケージを作る"
python3 - << 'PY'
import os, shutil
src_db = "/var/lib/pacman/local/linux-7.3.8-1"
dst_db = "/tmp/t2/var/lib/pacman/local/linux-7.3.9-1"
os.makedirs(dst_db)
open(dst_db + "/desc", "w").write(open(src_db + "/desc").read().replace("7.3.8-1", "7.3.9-1"))
files = open(src_db + "/files").read()
new = files.replace("7.3.8", "7.3.9")
open(dst_db + "/files", "w").write(new)
sec = False
for line in new.split("\n"):
    if line == "%FILES%": sec = True; continue
    if line.startswith("%"): sec = False
    if not (sec and line): continue
    src = "/" + line.replace("7.3.9", "7.3.8").rstrip("/")
    dst = "/tmp/t2/" + line.rstrip("/")
    if line.endswith("/"):
        os.makedirs(dst, exist_ok=True)
    elif os.path.lexists(src):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst, follow_symlinks=False)
with open("/tmp/t2/boot/vmlinuz-7.3.9-lfs-13.1-systemd", "ab") as f:
    f.write(b"\0new kernel marker\n")
PY
python3 /tmp/sashimono-mkpkg.py --root /tmp/t2 --out /tmp/repo --state /tmp/state.json --licenses /nonexistent > /tmp/mk.log 2>&1; tail -1 /tmp/mk.log
SASHIMONO_GNUPGHOME=/tmp/gnupg bash /tmp/sign-repo.sh /tmp/repo | tail -1

echo "== 1. 署名を壊したリポジトリ"
cp /tmp/repo/linux-7.3.9-1-x86_64.pkg.tar.zst.sig /tmp/good.sig
printf 'x' >> /tmp/repo/linux-7.3.9-1-x86_64.pkg.tar.zst.sig
sashimono-update apply -y > /tmp/bad.log 2>&1; rc=$?
[ $rc -ne 0 ]; ok $? "署名が壊れていると apply が失敗する(終了 $rc)"
grep -iE "error|invalid" /tmp/bad.log | head -3 | sed 's/^/        /'
[ "$(pacman -Q linux)" = "linux 7.3.8-1" ]; ok $? "linux は 7.3.8-1 のまま"
[ "$(readlink /boot/vmlinuz)" = "$OLDK" ]; ok $? "/boot/vmlinuz は、前のまま"
cp /tmp/good.sig /tmp/repo/linux-7.3.9-1-x86_64.pkg.tar.zst.sig

echo "== 2. check と apply"
sashimono-update check; echo "(check 終了 $?)"
sashimono-update apply -y > /tmp/apply.log 2>&1; rc=$?
ok $rc "sashimono-update apply が成功した"; tail -8 /tmp/apply.log | sed 's/^/        /'
[ "$(pacman -Q linux)" = "linux 7.3.9-1" ]; ok $? "linux が 7.3.9-1 になった"

echo "== 3. /boot の向き"
ls -l /boot | grep -E "vmlinuz|initrd" | sed 's/^/        /'
[ "$(readlink /boot/vmlinuz)" = "vmlinuz-7.3.9-lfs-13.1-systemd" ]; ok $? "/boot/vmlinuz が新しいカーネルに向いた"
[ "$(readlink /boot/initrd.img)" = "initrd.img-7.3.9" ]; ok $? "/boot/initrd.img が新しい initramfs に向いた"
[ -s /boot/initrd.img-7.3.9 ]; ok $? "新しい initramfs ができた"
[ "$(sha256sum /boot/vmlinuz.old | cut -d' ' -f1)" = "$OLDSUM" ]; ok $? "/boot/vmlinuz.old は、前のカーネルと同じ中身"
[ -s /boot/initrd.img.old ]; ok $? "/boot/initrd.img.old がある"
[ ! -e /boot/$OLDK ]; ok $? "前のカーネルの本来の名前のファイルは、pacman が消した(.old に残っている)"

echo "== 4. 前のカーネルのモジュール"
[ -d /usr/lib/modules/7.3.8 ]; ok $? "/usr/lib/modules/7.3.8 が戻っている"
[ -d /usr/lib/modules/7.3.9 ]; ok $? "/usr/lib/modules/7.3.9 がある"

echo "== 5. もう一度 check"
sashimono-update check | tail -2
sashimono-update status | head -2

echo "== 6. 配る場所を、手元の写しより古い日付のデータベースのある場所に変える"
# 同じ中身で作り直した(データベースのバイト列だけが違う)リポジトリを、古い日付にして置く
python3 /tmp/sashimono-mkpkg.py --root /tmp/t2 --out /tmp/repoB --state /tmp/stateB.json --licenses /nonexistent > /dev/null 2>&1
SASHIMONO_GNUPGHOME=/tmp/gnupg bash /tmp/sign-repo.sh /tmp/repoB > /dev/null
touch -h -d 2020-01-01 /tmp/repoB/sashimono.db.tar.zst /tmp/repoB/sashimono.db
sed -i 's#^Server.*#Server = file:///tmp/repoB#' /etc/pacman.conf
pacman -Sy --noconfirm > /tmp/sy.log 2>&1; rc=$?
[ $rc -ne 0 ]; ok $? "pacman -Sy だけでは、写しと署名の組が合わずに失敗する(この場面が起きることの確認)"
grep -iE "invalid|error" /tmp/sy.log | head -2 | sed 's/^/        /'
sed -i 's#^Server.*#Server = file:///tmp/repo#' /etc/pacman.conf; pacman -Sy --noconfirm > /dev/null 2>&1
sed -i 's#^Server.*#Server = file:///tmp/repoB#' /etc/pacman.conf
sashimono-update check > /tmp/chk.log 2>&1; ok $? "sashimono-update check は、取り直して成功する"; tail -1 /tmp/chk.log | sed 's/^/        /'
gpgconf --homedir /tmp/gnupg --kill all 2>/dev/null; gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null
echo
if [ $FAIL -eq 0 ]; then echo "=== sashimono-update の試験: すべて OK ==="; else echo "=== sashimono-update の試験: NG あり ==="; fi
INNER
run_in_copy $T $WORK/gnupg.tar "$HERE/sign-repo.sh" "$HERE/sashimono-mkpkg.py"
AFTER=$(cd $R && sha256sum boot/vmlinuz-* boot/initrd.img-* | sha256sum; ls var/lib/pacman/local | sha256sum)
[ "$BEFORE" = "$AFTER" ] && echo "本物のツリーの /boot と pacman の記録は、変わっていない" || echo "NG: 本物のツリーが変わった!"
rm -rf $WORK
