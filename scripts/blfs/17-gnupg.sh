#!/bin/bash
# 段階4の9(第 3 段階): 署名の確認に使う GnuPG と gpgme(pacman が、パッケージとリポジトリの署名を確かめるのに使う)。
# 起動した LFS でも、chroot の中でも実行できる。仕組みは docs/stage4-pacman.md。
# 版と手順は BLFS 13.1-systemd(npth 1.8、libassuan 3.0.2、libksba 1.8.0、gnupg 2.5.21、gpgme 2.1.2)。
# 本と違うところ:
#   - OpenLDAP は入れない(gnupg を --disable-ldap にする。LDAP のキーサーバーが使えなくなるだけ)
#   - pinentry は入れない(パスワードの入力画面。pacman の鍵束はパスワードなしで作るので要らない。
#     利用者が自分の鍵にパスワードを付けたいときは、あとで入れる)
#   - 文書(texinfo、html、pdf)は、gnupg の標準のもの以外は作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

pkg https://www.gnupg.org/ftp/gcrypt/npth/npth-1.8.tar.bz2 cb4fc0402be5ba67544e499cb2c1a74d << 'EOT'
./configure --prefix=/usr
make
make install
EOT

pkg https://www.gnupg.org/ftp/gcrypt/libassuan/libassuan-3.0.2.tar.bz2 c6f1bf4bd2aaa79cd1635dcc070ba51a << 'EOT'
./configure --prefix=/usr
make
make install
EOT

pkg https://www.gnupg.org/ftp/gcrypt/libksba/libksba-1.8.0.tar.bz2 182951961170c12f6569454717a1383a << 'EOT'
./configure --prefix=/usr
make
make install
EOT

pkg https://www.gnupg.org/ftp/gcrypt/gnupg/gnupg-2.5.21.tar.bz2 39311d55044c9548b5eb8f53466a86b5 << 'EOT'
mkdir build
cd build
../configure --prefix=/usr          \
             --localstatedir=/var   \
             --sysconfdir=/etc      \
             --disable-ldap         \
             --docdir=/usr/share/doc/gnupg-2.5.21
make
make install
EOT

pkg https://www.gnupg.org/ftp/gcrypt/gpgme/gpgme-2.3.1.tar.bz2 86da914b261ad00766c62b36d0c585c5 << 'EOT'
mkdir build
cd build
../configure --prefix=/usr --disable-static
make
make install
EOT

for c in gpg gpgconf gpg-agent; do
  command -v $c > /dev/null || { echo "=== NG: $c was not installed ==="; exit 1; }
done
[ -e /usr/include/gpgme.h ] || { echo "=== NG: gpgme was not installed ==="; exit 1; }
echo "=== ALL OK: GnuPG and gpgme ($(gpg --version | head -1)) ==="
