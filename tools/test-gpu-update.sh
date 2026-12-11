#!/bin/bash
# 0.1 を入れた機械が、GPU の直し(Mesa、LLVM、ファームウェア、カーネル)を、更新で受け取れることの試験。WSL2 の Debian の root で実行する。
#   1. 0.1 の木(R。公開した ISO の元)の複製の中で、新しいリポジトリ(REPO)を指して sashimono-update apply を実行する
#   2. mesa が llvm を引き込む(依存)。linux が linux-firmware-gpu を引き込む。新しいものが入る
#   3. 入れたあとの libgallium が、足りないライブラリなしで読み込める(これが壊れると、描画が全部だめになる)
#   4. 全パッケージのファイルの検査(pacman -Qk)で、欠けているものがない
# 本物のツリーには何も書かない(lib-chroot-copy.sh の複製)。終わったあと、本物の pacman の記録が変わっていないことも確かめる。
#
#   R=/mnt/lfs-final3 REPO=/mnt/sashimono-gpu-releases/repo bash tools/test-gpu-update.sh
#   R=/mnt/lfs-final3 SERVER=https://github.com/Coltsvanilla/sashimono/releases/download/repo bash tools/test-gpu-update.sh   # 公開した置き場から
set -u
HERE=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
export R=${R:-/mnt/lfs-final3}
REPO=${REPO:-/mnt/sashimono-gpu-releases/repo}
source "$HERE/lib-chroot-copy.sh"
[ -n "${SERVER:-}" ] || [ -f "$REPO/sashimono.db" ] || { echo "NG: no repository at $REPO"; exit 1; }
BEFORE=$(cd $R && ls var/lib/pacman/local | sha256sum; sha256sum boot/vmlinuz-* | sha256sum)
WORK=$(mktemp -d)
cat > $WORK/inner.sh << 'INNER'
set -u
FAIL=0
ok() { if [ "$1" = 0 ]; then echo "  OK : $2"; else echo "  NG : $2"; FAIL=1; fi; }
sed -i 's#^Server.*#Server = file:///tmp/repo#' /etc/pacman.conf
pacman-key --init > /dev/null 2>&1; pacman-key --populate sashimono > /dev/null 2>&1
echo "== 更新の前"
pacman -Q mesa linux sashimono-base
pacman -Q llvm linux-firmware-gpu 2> /dev/null && echo "(0.1 に、もう入っている?)" || echo "llvm、linux-firmware-gpu は、まだない"
echo "== sashimono-update check"
sashimono-update check
echo "== sashimono-update apply"
sashimono-update apply -y 2>&1 | tail -n 30
echo "== 更新のあと"
pacman -Q mesa llvm SPIRV-Tools linux linux-firmware-gpu sashimono-base
pacman -Q mesa | grep -q 'mesa 26.1.7-3'; ok $? "mesa が新しい(26.1.7-3。依存に SPIRV-Tools を足した版)"
pacman -Q llvm > /dev/null 2>&1; ok $? "llvm が、mesa の依存で入った"
pacman -Q linux-firmware-gpu > /dev/null 2>&1; ok $? "linux-firmware-gpu が、linux の依存で入った"
pacman -Q linux | grep -q 'linux 7.3.8-4'; ok $? "linux が新しい(7.3.8-4。音のコーデックを足した版)"
missing=$(ldd /usr/lib/libgallium-26.1.7.so | grep -c "not found"); [ "$missing" = 0 ]; ok $? "libgallium に、足りないライブラリがない"
ls /usr/lib/firmware/amdgpu/* /usr/lib/firmware/i915/*dmc* > /dev/null 2>&1; ok $? "ファームウェア(amdgpu、i915 の DMC)が入った"
[ "$(readlink /boot/vmlinuz)" = "vmlinuz-7.3.8-lfs-13.1-systemd" ] && [ -e /boot/vmlinuz.old ]; ok $? "/boot/vmlinuz が新しいカーネルを指し、前のカーネルが .old に残った"
ls /usr/lib/modules/7.3.8/kernel/sound/hda/codecs/realtek/snd-hda-codec-alc269.ko* /usr/lib/modules/7.3.8/kernel/sound/hda/codecs/hdmi/snd-hda-codec-hdmi.ko* > /dev/null 2>&1; ok $? "音のコーデック(Realtek、HDMI)のモジュールが入った"
zcat /boot/initrd.img | cpio -it --quiet 2> /dev/null | grep -q 'firmware/i915/'; ok $? "initramfs に i915 のファームウェアが入った"
pacman -Qk 2>&1 | grep -v ' 0 missing' | grep -v '^warning: database' > /tmp/qk.txt; [ ! -s /tmp/qk.txt ]; ok $? "pacman -Qk で、欠けているファイルがない"
head -5 /tmp/qk.txt
echo "== もう一度 check(更新はないはず)"; sashimono-update check
pkill gpg-agent 2> /dev/null; pkill dirmngr 2> /dev/null   # pacman-key が起こした常駐プロセス。残ると、複製を外せない
echo "== 結果: $([ $FAIL = 0 ] && echo 全部 OK || echo 失敗あり)"
INNER
# SERVER を指定すると、ファイルの置き場(REPO)の代わりに、その URL(公開した置き場)から更新を取る
if [ -n "${SERVER:-}" ]; then
  sed -i "s#file:///tmp/repo#$SERVER#" $WORK/inner.sh
  run_in_copy $WORK/inner.sh
else
  run_in_copy $WORK/inner.sh "$REPO"
fi
AFTER=$(cd $R && ls var/lib/pacman/local | sha256sum; sha256sum boot/vmlinuz-* | sha256sum)
[ "$BEFORE" = "$AFTER" ] && echo "本物のツリーは変わっていない" || echo "NG: 本物のツリーが変わった"
rm -rf $WORK
