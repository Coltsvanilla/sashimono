#!/bin/bash
# 基本システムのパッケージ(tools/sashimono-mkpkg.py が作ったもの)の試験(段階4の第 4 段階)。WSL2 の Debian の root で実行する。
# できあがったツリーの複製の中で、署名つきのリポジトリから、**空の場所に、全パッケージを入れて**、ツリーと同じになるかを確かめ、
# そのあと、1 つのパッケージを新しい版にして、pacman -Syu で更新できるかを確かめる。本物のツリーには何も書かない。
#
#   bash tools/test-repo.sh [リポジトリのフォルダ]      (既定: 試験用に、いまのツリーから作る)
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
source "$HERE/lib-chroot-copy.sh"
WORK=$(mktemp -d /mnt/sashimono-releases/test-repo.XXXXXX)
REPO=${1:-}
if [ -z "$REPO" ]; then
  REPO=$WORK/repo
  python3 "$HERE/sashimono-mkpkg.py" --root $R --out $REPO --state $WORK/state.json > $WORK/mkpkg.log 2>&1 || { cat $WORK/mkpkg.log; exit 1; }
  tail -1 $WORK/mkpkg.log
  bash "$HERE/sign-repo.sh" $REPO || exit 1
fi
KEYS=${SASHIMONO_GNUPGHOME:-/root/.sashimono-keys/gnupg}
tar -C "$KEYS" -cf $WORK/gnupg.tar .
if [ -f $WORK/state.json ]; then cp $WORK/state.json $WORK/state0.json; else cp "${SASHIMONO_RELEASES:-/mnt/sashimono-releases}/pkgstate.json" $WORK/state0.json; fi   # 前のリリースの記録(版の付け方に使う)
T=$WORK/inner.sh
cat > $T << 'INNER'
set -u
cd /tmp
mkdir -p gnupg && tar -C gnupg -xf gnupg.tar && chmod 700 gnupg
NR=/tmp/nr; mkdir -p $NR/var/lib/pacman /tmp/cache
cat > /tmp/t.conf <<CONF
[options]
Architecture = x86_64
SigLevel = Required DatabaseRequired TrustedOnly
[sashimono]
Server = file:///tmp/repo
CONF
PM="pacman --config /tmp/t.conf --root $NR --dbpath $NR/var/lib/pacman --cachedir /tmp/cache --noconfirm"
echo "== 鍵束"
pacman-key --init > /dev/null 2>&1; pacman-key --populate sashimono > /dev/null 2>&1; echo "鍵束: $?"
echo "== 空の場所に、全パッケージを入れる"
$PM -Sy > /tmp/sy.log 2>&1; tail -2 /tmp/sy.log
PKGS=$(pacman --config /tmp/t.conf --dbpath $NR/var/lib/pacman -Slq 2>/dev/null)
echo "リポジトリのパッケージ: $(echo "$PKGS" | wc -l) 個"
$PM -S $PKGS > /tmp/inst.log 2>&1; echo "install exit: $?"; grep -E "^error|conflict|warning" /tmp/inst.log | head -8; tail -2 /tmp/inst.log
echo "入った記録: $($PM -Q 2>/dev/null | wc -l) 個"
echo "== ツリーと同じか(パッケージに入っている全ファイルを、種類、権限、持ち主、中身で比べる)"
cat > /tmp/cmp.py <<'PY'
import os, sys, stat, hashlib, glob
nr = "/tmp/nr"
files = []
for f in glob.glob(nr + "/var/lib/pacman/local/*/files"):
    sec = False
    for line in open(f, encoding="utf-8"):
        line = line.rstrip("\n")
        if line == "%FILES%": sec = True; continue
        if line.startswith("%"): sec = False; continue
        if sec and line: files.append(line)
def sig(root, rel):
    p = os.path.join(root, rel.rstrip("/"))
    try: st = os.lstat(p)
    except FileNotFoundError: return None
    m = st.st_mode
    base = (stat.S_IFMT(m), stat.S_IMODE(m), st.st_uid, st.st_gid)
    if stat.S_ISREG(m): return base + (hashlib.sha256(open(p, "rb").read()).hexdigest(),)
    if stat.S_ISLNK(m): return base + (os.readlink(p),)
    return base
bad = dirs = 0
for rel in sorted(set(files)):
    a, b = sig("/", rel), sig(nr, rel)
    if a != b:
        if a and b and a[0] == stat.S_IFDIR and a[2:] == b[2:]:
            dirs += 1          # ディレクトリの権限だけの違い: 複数のパッケージが同じ場所に作るので、入れる順で決まる
            print("  (許す)ディレクトリの権限:", rel, oct(a[1]), oct(b[1]))
            continue
        bad += 1
        if bad <= 10: print("  違う:", rel, a, b)
print("比べたもの: %d 個、違い: %d 個(ほかに、ディレクトリの権限だけの違い %d 個)" % (len(set(files)), bad, dirs))
print("=== 一致: OK ===" if bad == 0 else "=== 一致: NG ===")
PY
python3 /tmp/cmp.py
echo "== pacman -Qk(欠けのあるものだけ表示)"
$PM -Qk 2>&1 | grep -v " 0 missing files" | head -5; echo "(終わり)"
echo "== 新しい版を出して、pacman -Syu で更新する"
mkdir -p /tmp/t2/var/lib/pacman/local
cp -a $NR/var/lib/pacman/local/bc-* /tmp/t2/var/lib/pacman/local/
(cd $NR && for f in $(sed -n '/%FILES%/,/^%/p' /tmp/t2/var/lib/pacman/local/bc-*/files | grep -v '^%' | grep -v '/$'); do mkdir -p /tmp/t2/$(dirname $f); cp -a $f /tmp/t2/$f; done)
echo "# new bc" >> /tmp/t2/usr/bin/bc
python3 /tmp/sashimono-mkpkg.py --root /tmp/t2 --out /tmp/repo --state /tmp/state0.json --only bc --licenses /nonexistent > /tmp/mk2.log 2>&1; tail -1 /tmp/mk2.log
SASHIMONO_GNUPGHOME=/tmp/gnupg bash /tmp/sign-repo.sh /tmp/repo > /dev/null
echo "更新前: $($PM -Q bc)"
$PM -Syu > /tmp/up.log 2>&1; echo "upgrade exit: $?"; tail -3 /tmp/up.log
echo "更新後: $($PM -Q bc); 末尾: $(tail -c 9 $NR/usr/bin/bc | tr -d "
")"
gpgconf --homedir /tmp/gnupg --kill all 2>/dev/null; gpgconf --homedir /etc/pacman.d/gnupg --kill all 2>/dev/null
INNER
run_in_copy $T $REPO $WORK/gnupg.tar $WORK/state0.json "$HERE/sign-repo.sh" "$HERE/sashimono-mkpkg.py"
echo "(リポジトリのフォルダ $REPO は残してある。要らなければ rm -rf $WORK)"
