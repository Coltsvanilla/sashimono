#!/bin/bash
# 段階4の5(インストーラー用の部品): UEFI で起動する・インストールするための道具。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 14-uefi-tools.sh
#   - GRUB の 64 ビット UEFI 版(LFS の 8.65.2。BIOS 版のあとに、同じソースからもう一度作って入れる。
#     BIOS 用(i386-pc)と UEFI 用(x86_64-efi)が、/usr/lib/grub に並ぶ)
#   - efivar、popt、efibootmgr(UEFI の起動項目を作る)
#   - dosfstools(UEFI の EFI システム区画 = FAT を作る)
#   - rsync(インストーラーが、ライブの中身をディスクへ写す)
# 本と違うところ:
#   - 32 ビット UEFI は入れない(ごく古い機器だけ)
#   - rsync は、サーバー(rsyncd)の設定と単位は入れない。文書も作らない
#   - efivar のパッチのチェックサムは、取得したときの値
source "$(dirname "$(readlink -f "$0")")/lib.sh"

[ -e /usr/lib/grub/i386-pc ] || { echo "=== NG: GRUB (BIOS) is not installed (run 07-system-2.sh first) ==="; exit 1; }
# LFS で取得済みの GRUB のソースを使う(同じファイルなので、また取得しない)
[ -e /sources/blfs/grub-2.14.tar.xz ] || cp /sources/grub-2.14.tar.xz /sources/blfs/

# GRUB(UEFI 用)。ソースは LFS が使ったものと同じ(チェックサムは scripts/lfs/md5sums と同じ)
pkg https://ftpmirror.gnu.org/grub/grub-2.14.tar.xz 383f9effad01c235d2535357ff717543 << 'EOF'
unset {C,CPP,CXX,LD}FLAGS
sed 's/--image-base/--nonexist-linker-option/' -i configure
./configure --prefix=/usr       \
            --sysconfdir=/etc   \
            --target=x86_64     \
            --with-platform=efi \
            --disable-efiemu    \
            --disable-werror
make
make install
EOF
[ -e /usr/lib/grub/x86_64-efi/linux.mod ] || { echo "=== NG: GRUB (x86_64-efi) was not installed ==="; exit 1; }
[ -e /usr/lib/grub/i386-pc/linux.mod ]    || { echo "=== NG: GRUB (i386-pc) is gone ==="; exit 1; }

fetch https://www.linuxfromscratch.org/patches/blfs/13.1/efivar-39-upstream_fixes-1.patch 231bf2f0502aa256de91cae7d921c2a5
pkg https://github.com/rhboot/efivar/archive/39/efivar-39.tar.gz a8fc3e79336cd6e738ab44f9bc96a5aa << 'EOF'
patch -Np1 -i /sources/blfs/efivar-39-upstream_fixes-1.patch
make ENABLE_DOCS=0
make install ENABLE_DOCS=0 LIBDIR=/usr/lib
EOF

pkg https://ftp.osuosl.org/pub/rpm/popt/releases/popt-1.x/popt-1.19.tar.gz eaa2135fddb6eb03f2c87ee1823e5a78 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://github.com/rhboot/efibootmgr/archive/18/efibootmgr-18.tar.gz e170147da25e1d5f72721ffc46fe4e06 << 'EOF'
make EFIDIR=sashimono EFI_LOADER=grubx64.efi
make install EFIDIR=sashimono
EOF

pkg https://github.com/dosfstools/dosfstools/releases/download/v4.2/dosfstools-4.2.tar.gz 49c8e457327dc61efab5b115a27b087a << 'EOF'
./configure --prefix=/usr            \
            --enable-compat-symlinks \
            --mandir=/usr/share/man  \
            --docdir=/usr/share/doc/dosfstools-4.2
make
make install
EOF

pkg https://www.samba.org/ftp/rsync/src/rsync-3.5.2.tar.gz 5402db5b3778b6cfef496bed612845d7 << 'EOF'
./configure --prefix=/usr    \
            --disable-xxhash \
            --without-included-zlib
make
make install
EOF

for c in efibootmgr mkfs.vfat rsync grub-install; do
  command -v $c > /dev/null || { echo "=== NG: $c is missing ==="; exit 1; }
done
echo "=== ALL OK: UEFI tools (GRUB x86_64-efi, efibootmgr, dosfstools, rsync) ==="
