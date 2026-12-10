#!/bin/bash
# 段階2の1: sudo、証明書(libtasn1、p11-kit、make-ca)、wget。LFS が自分でソースを取得できるようにする。
# 起動した LFS でも、chroot の中でも実行できる: bash 01-tools.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/ の各ページ(docs/blfs-01-tools.md)
#
# 本と違うところ:
# - この LFS には PAM がないので、PAM の設定は省く
# - make-ca -g は、Mozilla の証明書の一覧を取得するのでネットワークが必要
#
# wget はこのスクリプトの最後で入る。それまでのソース取得は、wget がまだ無いので、
# 先に別の方法(build-all.sh が、ホストの wget で)取っておく必要がある。
# ソースの URL とチェックサムは、下の pkg の行が記録になっている(scripts/blfs/sources-step1.txt に写してある)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

pkg https://www.sudo.ws/dist/sudo-1.9.17p2.tar.gz dcbf46f739ae06b076e1a11cbb271a10 << 'EOF'
sed -e 's/\([->.a-zA-Z_]*\)->length/ASN1_STRING_length(\1)/' \
    -i lib/iolog/hostcheck.c
./configure --prefix=/usr         \
            --libexecdir=/usr/lib \
            --with-secure-path    \
            --with-env-editor     \
            --docdir=/usr/share/doc/sudo-1.9.17p2 \
            --with-passprompt="[sudo] password for %p: "
make
make install
cat > /etc/sudoers.d/00-sudo << "EOT"
Defaults secure_path="/usr/sbin:/usr/bin"
%wheel ALL=(ALL) ALL
EOT
EOF

pkg https://ftpmirror.gnu.org/libtasn1/libtasn1-4.21.0.tar.gz 2ee1d9f3aa66f1e308c46a283aa9a8c2 << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://github.com/p11-glue/p11-kit/releases/download/0.26.5/p11-kit-0.26.5.tar.xz 308306e889850bff08fae74ae7897a21 << 'EOF'
sed '20,$ d' -i trust/trust-extract-compat
cat >> trust/trust-extract-compat << "EOT"
# Copy existing anchor modifications to /etc/ssl/local
/usr/libexec/make-ca/copy-trust-modifications
# Update trust stores
/usr/sbin/make-ca -r
EOT
mkdir p11-build
cd    p11-build
meson setup ..            \
      --prefix=/usr       \
      --buildtype=release \
      -D trust_paths=/etc/pki/anchors
ninja
ninja install
ln -sfv /usr/libexec/p11-kit/trust-extract-compat \
        /usr/bin/update-ca-certificates
EOF

pkg https://github.com/lfs-book/make-ca/archive/v1.16.1/make-ca-1.16.1.tar.gz bf9cea2d24fc5344d4951b49f275c595 << 'EOF'
sed '/mktemp/s/-t //' -i make-ca
make install
install -vdm755 /etc/ssl/local
/usr/sbin/make-ca -g
systemctl enable update-pki.timer
EOF

pkg https://ftpmirror.gnu.org/libunistring/libunistring-1.4.2.tar.xz e033195d90d0803063f3fecc77148124 << 'EOF'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/libunistring-1.4.2
make
make install
EOF

pkg https://ftpmirror.gnu.org/libidn/libidn2-2.3.8.tar.gz a8e113e040d57a523684e141970eea7a << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

pkg https://github.com/rockdaboot/libpsl/releases/download/0.23.3/libpsl-0.23.3.tar.gz 596df43f3c2a8f1d4a677b032ccbc820 << 'EOF'
mkdir build
cd    build
meson setup --prefix=/usr --buildtype=release
ninja
ninja install
EOF

pkg https://ftpmirror.gnu.org/wget/wget-1.25.0.tar.gz c70ba58b36f944e8ba1d655ace552881 << 'EOF'
NEW_LINE='#if !defined OPENSSL_NO_SSL3_METHOD && OPENSSL_VERSION_NUMBER < 0x40000000L'
sed -i "/SSL3/c $NEW_LINE" src/openssl.c
./configure --prefix=/usr      \
            --sysconfdir=/etc  \
            --with-ssl=openssl
make
make install
EOF

wget -q --spider https://www.linuxfromscratch.org
echo "=== ALL OK: sudo, certificates, wget (HTTPS works) ==="
