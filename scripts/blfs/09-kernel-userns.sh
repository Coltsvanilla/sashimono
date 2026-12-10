#!/bin/bash
# ユーザー名前空間(CONFIG_USER_NS)を有効にしたカーネルを、起動した LFS に追加する。
# 使い方: sudo bash 09-kernel-userns.sh kernel-7.1.8-userns.tar
# カーネルは WSL2 でビルドしたもの(docs/blfs-09-kernel-userns.md)。
#
# 今のカーネルは残す。新しいカーネルで起動できないときは、GRUB のメニューで
# 元の「Linux 7.1.8-lfs-13.1-systemd」を選ぶ。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

REL=7.1.8-userns
SHA256=f287be4f6bc1f784a0f9713b31af1a4c7004a5f5d144b4dc17741d4f2ffb15cd
FILE=${1:-kernel-$REL.tar}
CFG=/boot/grub/grub.cfg

[ -f "$FILE" ] || { echo "=== NG: file not found: $FILE ==="; exit 1; }
echo "$SHA256  $FILE" | sha256sum -c --status || { echo "=== NG: checksum $FILE ==="; exit 1; }
ROOT_ARG=$(grep -m1 -oE 'root=PARTUUID=[^ ]+' $CFG) || { echo "=== NG: no root= in $CFG ==="; exit 1; }

tmp=$(mktemp -d /var/tmp/kernel.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
tar -xf "$FILE" -C "$tmp"
install -m644 "$tmp/boot/vmlinuz-$REL" "$tmp/boot/System.map-$REL" "$tmp/boot/config-$REL" /boot/
rm -rf "/usr/lib/modules/$REL"
cp -a "$tmp/modules/$REL" /usr/lib/modules/
depmod $REL

# GRUB の先頭(自動で選ばれる場所)に新しいカーネルを足す
if ! grep -q "vmlinuz-$REL " $CFG; then
  cp -p $CFG $CFG.before-userns
  awk -v rel="$REL" -v root="$ROOT_ARG" '
    !done && /^menuentry/ {
      printf "menuentry \"GNU/Linux, Linux %s\" {\n        linux   /boot/vmlinuz-%s %s ro\n}\n\n", rel, rel, root
      done = 1
    }
    { print }
  ' $CFG.before-userns > $CFG
fi

grep -q "vmlinuz-$REL " $CFG || { echo "=== NG: GRUB entry was not added ==="; exit 1; }
echo "--- GRUB entries:"
grep -E '^menuentry|^ +linux' $CFG

echo
echo "=== ALL OK: kernel $REL installed ==="
echo "Reboot, then check:  uname -r ; unshare --user true && echo userns OK"
