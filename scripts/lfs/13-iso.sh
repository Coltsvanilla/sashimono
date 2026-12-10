#!/bin/bash
# 段階4の5: できあがったシステム($LFS)から、ライブ ISO を作る。WSL2 の Debian の root で実行する(chroot の外)。
#
#   - rootfs.squashfs      $LFS の中身そのもの(インストールされるシステム。読み取り専用で圧縮)
#   - live-layer.squashfs  ライブのときだけ必要な設定(自動ログイン、パスワード無しの sudo、
#                          デスクトップの「インストール」の起動アイコン)。インストール後のシステムには入らない
#   - /boot の kernel と initrd(同じ initrd が、ライブにもインストール後にも使われる)
#   - grub-mkrescue で、BIOS でも UEFI でも起動できる ISO にする(USB メモリに dd で書いても起動できる)
#
# 先に build-all.sh で 11 まで(BLFS と initramfs)終わっていること。パスワードは、ISO のどこにも入らない
# (パスワードを決めるのは、12-image.sh と、インストーラー sashimono-install)。
#
# 環境変数
#   ISO=/mnt/lfs-rebuild.iso   出力のファイル
#   ZLEVEL=15                  zstd の圧縮レベル(大きいほど小さく、遅い。1〜19)
#   VOLID=SASHIMONO_LIVE           ISO のラベル(起動のとき、カーネルの isolabel= と同じにする)
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

ISO=${ISO:-$LFS.iso}
ZLEVEL=${ZLEVEL:-15}
VOLID=${VOLID:-SASHIMONO_LIVE}
WORK=$LFS-iso-work

for c in mksquashfs grub-mkrescue xorriso mformat; do
  command -v $c > /dev/null || { echo "=== NG: $c is missing (run 00-host.sh, or: apt-get install xorriso squashfs-tools mtools grub-common grub-pc-bin grub-efi-amd64-bin) ==="; exit 1; }
done
[ -e "$LFS/etc/lfs-release" ] || { echo "=== NG: $LFS is not a finished LFS ==="; exit 1; }
KERNEL=$(cd "$LFS/boot" && ls vmlinuz-* | sort -V | tail -n 1)
INITRD=$(cd "$LFS/boot" && ls initrd.img-* 2> /dev/null | sort -V | tail -n 1 || true)
[ -n "$KERNEL" ] || { echo "=== NG: no kernel in $LFS/boot ==="; exit 1; }
[ -n "$INITRD" ] || { echo "=== NG: no initrd in $LFS/boot (run scripts/blfs/13-initramfs.sh) ==="; exit 1; }
[ -x "$LFS/usr/sbin/sashimono-install" ] || { echo "=== NG: the installer is not in $LFS (run scripts/blfs/15-installer.sh) ==="; exit 1; }

# 仮想ファイルシステムが残っていたら、中身が入ってしまうので外す
umount_vfs "$LFS"
for m in dev proc sys run; do
  mountpoint -q "$LFS/$m" && { echo "=== NG: $LFS/$m is still mounted ==="; exit 1; }
done

USER_LINE=$(awk -F: '$3>=1000 && $3<65534 {print; exit}' "$LFS/etc/passwd")
LUSER=${USER_LINE%%:*}
LUID=$(echo "$USER_LINE" | cut -d: -f3)
LGID=$(echo "$USER_LINE" | cut -d: -f4)
[ -n "$LUSER" ] || { echo "=== NG: no regular user in $LFS/etc/passwd ==="; exit 1; }

# --- 更新のパッケージ -----------------------------------------------------
# できあがったシステムを、パッケージ(*.pkg.tar.zst)に詰めて、リポジトリ($RELEASES/repo)を作る。
# 前のリリースの記録($RELEASES/pkgstate.json)と比べて、中身が変わったパッケージだけ版(pkgrel)を上げる。
# システムの pacman の記録も、リポジトリと同じ版に書き直す(入れた直後の pacman -Syu で何も変わらない)。
# 署名の鍵があれば署名する(tools/sign-repo.sh。鍵は /root/.sashimono-keys にあり、リポジトリにも ISO にも入れない)。
echo ">>> update packages"
HERE_ISO=$(dirname "$(readlink -f "$0")")
REPO=$(readlink -f "$HERE_ISO/../..")
[ -f "$REPO/config/distro.conf" ] || { echo "=== NG: config/distro.conf not found ==="; exit 1; }
RELEASES=${RELEASES:-/mnt/sashimono-releases}
ln -sfn "$KERNEL" "$LFS/boot/vmlinuz"                  # 決まった名前のリンク(GRUB はこれを指す。更新で付け替わる)
ln -sfn "$INITRD" "$LFS/boot/initrd.img"
mkdir -p "$LFS/var/lib/sashimono" "$RELEASES"
command -v zstd > /dev/null || { echo "=== NG: zstd is missing on the host (apt-get install zstd) ==="; exit 1; }
python3 "$REPO/tools/sashimono-mkpkg.py" --root "$LFS" --out "$RELEASES/repo" --state "$RELEASES/pkgstate.json"         --licenses "$REPO/docs/licenses.tsv" --rewrite-db || { echo "=== NG: sashimono-mkpkg failed ==="; exit 1; }
if [ -d /root/.sashimono-keys/gnupg ]; then
  bash "$REPO/tools/sign-repo.sh" "$RELEASES/repo" || { echo "=== NG: signing failed ==="; exit 1; }
else
  echo "(署名の鍵がないので、リポジトリには署名していません)"
fi
rm -f "$LFS/var/lib/sashimono/manifest.tsv" "$LFS/var/lib/sashimono/version"

rm -rf "$WORK"
mkdir -p "$WORK/iso/boot/grub" "$WORK/iso/LiveOS" "$WORK/layer"

# --- ライブ専用の層 -------------------------------------------------------
echo ">>> live layer"
L=$WORK/layer
mkd() {  # mkd 相対パス: $LFS に同じ道があれば、持ち主と権限を写して作る(重ねたとき、権限が変わらないように)
  mkdir -p "$L/$1"
  [ -e "$LFS/$1" ] && { chmod --reference="$LFS/$1" "$L/$1"; chown --reference="$LFS/$1" "$L/$1"; } || true
}
for d in etc etc/sudoers.d etc/lightdm etc/lightdm/lightdm.conf.d usr usr/share usr/share/applications home home/$LUSER; do
  mkd $d
done
cat > "$L/etc/fstab" << 'EOF'
# ライブ環境: マウントするものはない(ルートは overlay。swap は使わない)
EOF
printf '%s ALL=(ALL) NOPASSWD: ALL\n' "$LUSER" > "$L/etc/sudoers.d/90-live"
chmod 0440 "$L/etc/sudoers.d/90-live"
cat > "$L/etc/lightdm/lightdm.conf.d/50-live-autologin.conf" << EOF
# ライブ環境: パスワード無しで、自動でログインする
[Seat:*]
autologin-user=$LUSER
autologin-user-timeout=0
autologin-session=xfce
EOF
cat > "$L/usr/share/applications/sashimono-install.desktop" << 'EOF'
[Desktop Entry]
Type=Application
Name=Install Sashimono
Name[ja]=Sashimono をインストール
Comment=Install this system on a disk
Comment[ja]=このシステムをディスクにインストールします
Exec=xfce4-terminal --title=Sashimono-installer --hold -x sudo sashimono-install
Icon=system-software-install
Terminal=false
Categories=System;
EOF
mkdir -p "$L/home/$LUSER/Desktop"
cp "$L/usr/share/applications/sashimono-install.desktop" "$L/home/$LUSER/Desktop/sashimono-install.desktop"
chmod 755 "$L/home/$LUSER/Desktop" "$L/home/$LUSER/Desktop/sashimono-install.desktop"
chown "$LUID:$LGID" "$L/home/$LUSER/Desktop" "$L/home/$LUSER/Desktop/sashimono-install.desktop"
chmod 644 "$L/usr/share/applications/sashimono-install.desktop"
mksquashfs "$L" "$WORK/iso/LiveOS/live-layer.squashfs" -comp zstd -noappend -no-progress -quiet

# --- 土台(インストールされるシステム) ------------------------------------
echo ">>> rootfs.squashfs (zstd level $ZLEVEL; this takes a few minutes)"
mksquashfs "$LFS" "$WORK/iso/LiveOS/rootfs.squashfs" \
    -comp zstd -Xcompression-level "$ZLEVEL" -b 1M -noappend -no-progress -processors "$JOBS" \
    -wildcards -e sources 'tmp/*' etc/resolv.conf 'dev/*' 'proc/*' 'sys/*' 'run/*'

# --- 起動 -----------------------------------------------------------------
cp "$LFS/boot/$KERNEL" "$WORK/iso/boot/vmlinuz"
cp "$LFS/boot/$INITRD" "$WORK/iso/boot/initrd.img"
cat > "$WORK/iso/boot/grub/grub.cfg" << EOF
# Sashimono live ISO
set default=0
set timeout=5

if [ "\$grub_platform" = efi ]; then
  set gfxpayload=keep
else
  set gfxpayload=1024x768x32
fi

menuentry "Sashimono (live)" {
        linux   /boot/vmlinuz live=1 isolabel=$VOLID ro
        initrd  /boot/initrd.img
}
menuentry "Sashimono (live, safe graphics: nomodeset)" {
        linux   /boot/vmlinuz live=1 isolabel=$VOLID ro nomodeset
        initrd  /boot/initrd.img
}
EOF

echo ">>> ISO"
rm -f "$ISO"
grub-mkrescue -o "$ISO" "$WORK/iso" -- -volid "$VOLID" 2>&1 | tail -n 4
[ -s "$ISO" ] || { echo "=== NG: $ISO was not created ==="; exit 1; }
rm -rf "$WORK"
ls -lh "$ISO"
echo "=== ALL OK: live ISO $ISO ==="
