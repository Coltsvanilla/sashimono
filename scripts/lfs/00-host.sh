#!/bin/bash
# 本の 2〜4章: ビルド用の Debian(WSL2)の準備。root で実行する。
#   1. ビルドに必要なパッケージを入れる(本の 2.2 の要件)
#   2. /bin/sh を bash にする(本の要件。dash のままだと途中で失敗する)
#   3. $LFS の骨組み、sources フォルダ、lfs ユーザーを作る(本の 4章)
#
# パスワードはここでは決めない。lfs ユーザーは直接ログインしない(root から切り替えて使う)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

section "2.2 Host packages"
step ch02-host-packages << 'STEP_END'
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
    build-essential bison gawk texinfo m4 patch file xz-utils bzip2 \
    python3 wget ca-certificates rsync \
    xorriso squashfs-tools mtools grub-common grub-pc-bin grub-efi-amd64-bin \
    gnupg zstd
# (xorriso 以降は、13-iso.sh が、ライブ ISO を作るのに使う。gnupg と zstd は、リポジトリのパッケージを作って署名する tools/sashimono-mkpkg.py と tools/sign-repo.sh が使う)
# 本の要件: awk は gawk、yacc は bison、sh は bash
ln -sf bash /bin/sh
[ "$(readlink -f /usr/bin/awk)" = /usr/bin/gawk ] || update-alternatives --set awk /usr/bin/gawk
test -x /usr/bin/yacc
STEP_END

section "4.2 Layout"
step ch04-layout << 'STEP_END'
mkdir -pv $LFS/sources
chmod -v a+wt $LFS/sources
mkdir -pv $LFS/{etc,var} $LFS/usr/{bin,lib,sbin}
for i in bin lib sbin; do
  ln -sfv usr/$i $LFS/$i
done
case $(uname -m) in
  x86_64) mkdir -pv $LFS/lib64 ;;
esac
mkdir -pv $LFS/tools
STEP_END

section "4.3 lfs user"
step ch04-lfs-user << 'STEP_END'
getent group lfs > /dev/null || groupadd lfs
id lfs > /dev/null 2>&1 || useradd -s /bin/bash -g lfs -m -k /dev/null lfs
chown -v lfs $LFS/{usr{,/*},var,etc,tools}
case $(uname -m) in
  x86_64) chown -v lfs $LFS/lib64 ;;
esac
# 本の 4.4: ホストの bash の設定が混ざらないようにする(7章の前に元へ戻す)
[ ! -e /etc/bash.bashrc ] || mv -v /etc/bash.bashrc /etc/bash.bashrc.NOUSE
STEP_END

echo "=== ALL OK: host preparation (chapters 2-4) ==="
