#!/bin/bash
# 本の 7.2〜7.4: chroot に入る前の準備。root で実行する(chroot の外)。
#   - 4章で脇に置いた bash の設定を戻す
#   - $LFS の持ち主を root にする

# 仮想ファイルシステムのマウントと、スクリプトのコピーは、build-all.sh が chroot の前に行う。
source "$(dirname "$(readlink -f "$0")")/lib.sh" host

section "7.2 Ownership"
step ch07-ownership << 'STEP_END'
[ ! -e /etc/bash.bashrc.NOUSE ] || mv -v /etc/bash.bashrc.NOUSE /etc/bash.bashrc
chown --from lfs -R root:root $LFS/{usr,var,etc,tools}
case $(uname -m) in
  x86_64) chown --from lfs -R root:root $LFS/lib64 ;;
esac
STEP_END


echo "=== ALL OK: chroot preparation ==="
