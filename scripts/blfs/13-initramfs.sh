#!/bin/bash
# 段階4の4: initramfs を作る。起動した LFS でも、chroot の中でも実行できる: sudo bash 13-initramfs.sh
#   - cpio を入れる(initramfs の作成に使う。BLFS の cpio のページ)
#   - mkinitramfs(config/initramfs/、BLFS の「About initramfs」が元)を入れて、/boot/initrd.img-<バージョン> を作る
# カーネルを作り直したり、/etc/udev/rules.d を変えたりしたら、もう一度実行して作り直す。
# grub.cfg の initrd の行は、12-image.sh が書く(すでにあるシステムは、/boot/grub/grub.cfg に
# `initrd /boot/initrd.img-<バージョン>` の行を足す)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/initramfs/mkinitramfs" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/initramfs not found ==="; exit 1; }

pkg https://ftpmirror.gnu.org/cpio/cpio-2.15.tar.bz2 3394d444ca1905ea56c94b628b706a0b << 'EOF'
sed -e "/^extern int (\*xstat)/s/()/(const char * restrict,  struct stat * restrict)/" \
    -i src/extern.h
sed -e "/^int (\*xstat)/s/()/(const char * restrict,  struct stat * restrict)/" \
    -i src/global.c
./configure --prefix=/usr \
            --enable-mt   \
            --with-rmt=/usr/libexec/rmt
make
make install-strip    # この段階は 25-strip.sh より後なので、ここで取り除く
EOF

install -m755 "$CONF/initramfs/mkinitramfs" /usr/sbin/mkinitramfs
install -dm755 /usr/share/mkinitramfs
install -m644 "$CONF/initramfs/init.in" /usr/share/mkinitramfs/init.in

# カーネルのバージョン(/usr/lib/modules の中の名前)
KVER=$(ls /usr/lib/modules | sort -V | tail -n 1)
[ -n "$KVER" ] || { echo "=== NG: no kernel modules (run 09-kernel.sh first) ==="; exit 1; }

mkinitramfs "$KVER"
IMG=/boot/initrd.img-$KVER
[ -s "$IMG" ] || { echo "=== NG: $IMG was not created ==="; exit 1; }

# 中身を確かめる: init、udevd、NVMe のモジュールが入っていること
LIST=$(zcat "$IMG" | cpio -it --quiet | sed 's|^\./||')
for f in init usr/lib/systemd/systemd-udevd usr/bin/kmod usr/sbin/switch_root usr/lib/udev/rules.d \
         usr/lib/libkmod.so.2 etc/group; do
  echo "$LIST" | grep -qx "$f" || { echo "=== NG: $f is not in $IMG ==="; exit 1; }
done
echo "$LIST" | grep -q '/nvme\.ko' || { echo "=== NG: nvme.ko is not in $IMG ==="; exit 1; }
# 組み込みの i915 が、起動のすぐあとに読むファームウェア(DMC など)が入っていること(2026-12-12)
if ls /usr/lib/firmware/i915/* > /dev/null 2>&1; then
  echo "$LIST" | grep -q 'usr/lib/firmware/i915/' || { echo "=== NG: no i915 firmware in $IMG ==="; exit 1; }
fi
ls -l "$IMG"
echo "=== ALL OK: initramfs ($IMG) ==="
