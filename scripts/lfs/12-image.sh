#!/bin/bash
# 本の 10.2(fstab)と 10.4(GRUB)に当たる作業。作ったシステムを、起動できるディスクイメージにする。
# WSL2 の Debian の root で実行する(chroot の外)。実行のたびに、イメージを最初から作り直す。
#
#   1. 空のイメージ(疎なファイル)を作り、区画を切る(swap と root)
#   2. $LFS の中身をコピーする(/sources は除く)
#   3. /etc/fstab を作り、GRUB を入れて、grub.cfg を書く
#   4. root のパスワードを、対話で設定する(端末から実行したとき)
#
# 環境変数
#   IMG=/mnt/lfs-rebuild.img     イメージのファイル
#   IMG_SIZE=60G                 仮想の大きさ(使った分しかディスクを使わない)
#   SWAP_SIZE=4G                 swap 区画の大きさ
#
# パスワードはスクリプトにも、チャットにも書かない。
# VirtualBox で使うには、PowerShell で次のように変換する(docs/stage3-rebuild.md)。
#   VBoxManage convertfromraw <イメージ> <出力>.vdi --format VDI
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

IMG=${IMG:-$LFS.img}
IMG_SIZE=${IMG_SIZE:-60G}
SWAP_SIZE=${SWAP_SIZE:-4G}
MNT=$LFS-image
KERNEL=7.3.8-lfs-13.1-systemd
KVER=7.3.8   # /usr/lib/modules の中の名前。initramfs(13-initramfs.sh)のファイル名にも使う

[ -e "$LFS/etc/lfs-release" ] || { echo "=== NG: $LFS is not a finished LFS (run build-all.sh first) ==="; exit 1; }
[ -e "$LFS/boot/vmlinuz-$KERNEL" ] || { echo "=== NG: kernel is not built ==="; exit 1; }
[ -e "$LFS/boot/initrd.img-$KVER" ] || { echo "=== NG: initramfs is not built (run scripts/blfs/13-initramfs.sh) ==="; exit 1; }

LOOP=
cleanup() {
  set +e
  if [ -d "$MNT" ]; then
    umount_vfs "$MNT"
    mountpoint -q "$MNT" && umount "$MNT"
    rmdir "$MNT" 2> /dev/null
  fi
  [ -z "$LOOP" ] || losetup -d "$LOOP"
}
trap cleanup EXIT

umount_vfs   # $LFS のほうの仮想ファイルシステムは外しておく
rm -f "$IMG"
truncate -s "$IMG_SIZE" "$IMG"

echo ">>> partition"
# 1番目が swap、2番目が root(あとから root を広げやすいように、最後に置く)。
sfdisk --quiet "$IMG" << EOF
label: dos
,$SWAP_SIZE,S
,,L,*
EOF
LOOP=$(losetup --find --show --partscan "$IMG")
echo "loop device: $LOOP"
mkswap -q -L lfs-swap "${LOOP}p1"
mkfs.ext4 -q -L lfs-root "${LOOP}p2"

echo ">>> copy files (this takes a while)"
mkdir -p "$MNT"
mount "${LOOP}p2" "$MNT"
rsync -aHAX --numeric-ids --one-file-system --info=stats1 \
    --exclude=/sources --exclude='/tmp/*' --exclude=/etc/resolv.conf \
    "$LFS/" "$MNT/"
mkdir -p "$MNT"/{dev,proc,sys,run,sources}

echo ">>> fstab and GRUB"
ROOT_UUID=$(blkid -s UUID -o value "${LOOP}p2")
SWAP_UUID=$(blkid -s UUID -o value "${LOOP}p1")
ROOT_PARTUUID=$(blkid -s PARTUUID -o value "${LOOP}p2")
[ -n "$ROOT_UUID" ] && [ -n "$SWAP_UUID" ] && [ -n "$ROOT_PARTUUID" ] || { echo "=== NG: could not read the UUIDs ==="; exit 1; }

cat > "$MNT/etc/fstab" << EOF
# Begin /etc/fstab

# file system  mount-point  type     options             dump  fsck
#                                                              order

UUID=$ROOT_UUID  /     ext4  defaults  1  1
UUID=$SWAP_UUID  swap  swap  pri=1     0  0

# End /etc/fstab
EOF

mount_vfs "$MNT"
chroot "$MNT" /usr/bin/env -i HOME=/root PATH=/usr/bin:/usr/sbin \
    /usr/sbin/grub-install --target=i386-pc "$LOOP"
cat > "$MNT/boot/grub/grub.cfg" << EOF
# Begin /boot/grub/grub.cfg
set default=0
set timeout=5

insmod part_msdos
insmod ext2

search --set=root --fs-uuid $ROOT_UUID
set gfxpayload=1024x768x32

menuentry "GNU/Linux, Linux $KERNEL" {
        linux   /boot/vmlinuz-$KERNEL root=PARTUUID=$ROOT_PARTUUID ro
        initrd  /boot/initrd.img-$KVER
}
EOF

# パスワード(root と、一般ユーザー)。対話のときだけ設定する。すでに設定済みなら飛ばす。
for who in root "${DISTRO_USER:-user}"; do
  getent_line=$(grep "^$who:" "$MNT/etc/passwd" || true)
  [ -n "$getent_line" ] || continue
  if grep -q "^$who:[*!x]*:" "$MNT/etc/shadow"; then
    if [ -t 0 ]; then
      echo ">>> set the password of '$who' for the new system (typed here only, never saved in a script)"
      until chroot "$MNT" /usr/bin/env -i HOME=/root TERM="${TERM:-dumb}" PATH=/usr/bin:/usr/sbin /usr/bin/passwd "$who"; do
        echo "Try again"
      done
    else
      echo "!!! '$who' has no password yet. Run 12-image.sh again from a terminal."
    fi
  fi
done

sync
echo "=== ALL OK: image $IMG ==="
