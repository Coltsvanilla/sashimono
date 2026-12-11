#!/bin/bash
# GPU(画面の描画の機器)のファームウェアを入れる。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 19-1-gpu-firmware.sh
# 手順: BLFS 13.1-systemd の「About Firmware」のページ。カーネルのドライバは config/config-7.3.8(2026-12-12)
#
# 入れるもの(linux-firmware から、GPU のぶんだけ。zstd で縮めて入れる。22-wifi.sh と同じ):
#   i915(Intel。DMC は、画面の省電力に要る)、xe(新しい Intel)、amdgpu(AMD の HD 7000 以降)、radeon(AMD の HD 2000〜6000 ほか)、
#   nvidia(nouveau 用。Kepler〜Pascal などの、小さいもの)
# 入れないもの: NVIDIA の Turing 以降の GSP のファームウェア(1 世代あたり 30〜80 MB、合わせて約 100 MB)。
#   その世代の GPU では nouveau が動かず、画面は llvmpipe(CPU)で描く。ISO の大きさが落ち着いたら、足すかどうかを決める
# ファームウェアは、配布してよいが中身は公開されていないもの(ファイルごとのライセンスは WHENCE と LICENSES/)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# 22-wifi.sh と同じソースの tar。ハードリンクで 2 つ目の名前にする(ダウンロードとソースの束で、2 回持たない)
FW_URL=https://cdn.kernel.org/pub/linux/kernel/firmware/linux-firmware-20261124.tar.xz
FW_MD5=94e278a02de00a43dbd35e5c23fc802f
[ -e $SRC/linux-firmware-gpu-20261124.tar.xz ] || [ ! -e $SRC/linux-firmware-20261124.tar.xz ] \
  || ln $SRC/linux-firmware-20261124.tar.xz $SRC/linux-firmware-gpu-20261124.tar.xz

pkg $FW_URL $FW_MD5 linux-firmware-gpu-20261124.tar.xz << 'EOF'
rm -rf ../fw-all
./copy-firmware.sh --zstd ../fw-all > /dev/null
cd ../fw-all
install -dm755 /usr/lib/firmware
for p in i915 xe amdgpu radeon; do
  [ -e "$p" ] || { echo "no firmware dir: $p"; exit 1; }
  cp -a --parents "$p" /usr/lib/firmware/
done
# NVIDIA は GSP(大きい)を除く
find nvidia \( -name gsp -prune \) -o \( -type f -o -type l \) -print | while read -r f; do
  cp -a --parents "$f" /usr/lib/firmware/
done
# GSP を入れなかったので、その先を指していたリンク(nvidia/ad106 など)は、行き先がない。消す
find /usr/lib/firmware/nvidia -xtype l -delete
find /usr/lib/firmware/nvidia -type d -empty -delete
cd -
install -dm755 /usr/share/licenses/linux-firmware-gpu
cp -a WHENCE LICENSE LICENSES /usr/share/licenses/linux-firmware-gpu/
rm -rf ../fw-all
EOF

# 行き先のないリンクがないこと
dangling=$(find /usr/lib/firmware/i915 /usr/lib/firmware/xe /usr/lib/firmware/amdgpu /usr/lib/firmware/radeon /usr/lib/firmware/nvidia -xtype l 2> /dev/null | head -n 5)
[ -z "$dangling" ] || { echo "$dangling"; echo "=== NG: dangling firmware links ==="; exit 1; }
ls /usr/lib/firmware/i915/*dmc* > /dev/null 2>&1 || { echo "=== NG: no i915 DMC firmware ==="; exit 1; }
ls /usr/lib/firmware/amdgpu/* > /dev/null 2>&1 || { echo "=== NG: no amdgpu firmware ==="; exit 1; }

echo
echo "=== ALL OK: GPU firmware ==="
