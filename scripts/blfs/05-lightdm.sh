#!/bin/bash
# 段階2の5: ログイン画面(LightDM)と polkit。
# 起動した LFS で実行する: sudo bash 05-lightdm.sh (先に 04-3-xfce.sh)
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/x/lightdm.html と各依存ページ
#
# 本と違うところ:
# - lightdm.service は入れるだけで、自動起動にはしない。一度手で起動してログインを
#   確かめてから、systemctl enable する
# - itstool と Vala は入れない
# - 文書とヘルプは作らない
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# --- LightDM が使うライブラリ
pkg https://www.gnupg.org/ftp/gcrypt/libgpg-error/libgpg-error-1.61.tar.bz2 c89a8c6825cb64c527d5c1c0fb36f245 << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc
make
make install
EOF

pkg https://www.gnupg.org/ftp/gcrypt/libgcrypt/libgcrypt-1.12.2.tar.bz2 4e98430cfc16d842a7231026c32418da << 'EOF'
./configure --prefix=/usr
make
make install
EOF

# intltool が必要とする Perl モジュール(XML::Parser とその依存)
PERL_BUILD=$'perl Makefile.PL\nmake\nmake install'
CPAN=https://cpan.metacpan.org/authors/id
pkg $CPAN/E/ET/ETHER/File-ShareDir-Install-0.14.tar.gz bac4d924f3d863b00648ab56ec0dcbdc <<< "$PERL_BUILD"
pkg $CPAN/P/PL/PLICEASE/Class-Inspector-1.36.tar.gz 084c3aeec023639d21ecbaf7d4460b21 <<< "$PERL_BUILD"
pkg $CPAN/R/RE/REHSACK/File-ShareDir-1.118.tar.gz 0084f730f4e3d4d89703d92b3ea82f54 <<< "$PERL_BUILD"
pkg https://www.cpan.org/authors/id/T/TO/TODDR/XML-Parser-2.59.tar.gz f483e6b8541d60a84e4bf50803e476bc <<< "$PERL_BUILD"

pkg https://launchpad.net/intltool/trunk/0.51.0/+download/intltool-0.51.0.tar.gz 12e517cac2b57a0121cda351570f1e63 << 'EOF'
sed -i 's:\\\${:\\\$\\{:' intltool-update.in
./configure --prefix=/usr
make
make install
EOF

# --- polkit: メニューから再起動や電源オフができるようにする
pkg https://duktape.org/duktape-2.7.0.tar.xz b3200b02ab80125b694bae887d7c1ca6 << 'EOF'
sed -i 's/-Os/-O2/' Makefile.sharedlibrary
make -f Makefile.sharedlibrary INSTALL_PREFIX=/usr
make -f Makefile.sharedlibrary INSTALL_PREFIX=/usr install
EOF

getent group polkitd > /dev/null || groupadd -g 27 polkitd
id polkitd > /dev/null 2>&1 || useradd -c "PolicyKit Daemon Owner" -d /etc/polkit-1 -u 27 -g polkitd -s /bin/false polkitd

pkg https://github.com/polkit-org/polkit/archive/128/polkit-128.tar.gz f1a11d7fedaa6c8c32e846eb6bc0181b << 'EOF'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D man=false -D session_tracking=logind -D tests=false
ninja
ninja install
EOF

# --- キーボード配列の部品(ログイン画面で使う)
pkg https://salsa.debian.org/iso-codes-team/iso-codes/-/archive/v4.20.1/iso-codes-v4.20.1.tar.gz a8f16a62662ec13e55ca255a7c036ee3 << 'EOF'
mkdir build
cd build
meson setup --prefix=/usr ..
ninja
ninja install
EOF

pkg https://people.freedesktop.org/~svu/libxklavier-5.4.tar.bz2 13af74dcb6011ecedf1e3ed122bd31fa << 'EOF'
./configure --prefix=/usr --disable-static
make
make install
EOF

# --- LightDM と、ログイン画面(greeter)
getent group lightdm > /dev/null || groupadd -g 65 lightdm
id lightdm > /dev/null 2>&1 || useradd -c "Lightdm Daemon" -d /var/lib/lightdm -u 65 -g lightdm -s /bin/false lightdm

pkg https://github.com/ubuntu/lightdm/archive/1.33.1/lightdm-1.33.1.tar.gz 1e228e940a9e97a59a4e67b07836ad17 << 'EOF'
# 文書とヘルプはビルドから外す(gtk-doc と yelp-tools が要らなくなる)
sed -i 's/^SUBDIRS += data po src doc help$/SUBDIRS += data po src/' Makefile.am
sed -i -e '/YELP_HELP/d' -e '/GTK_DOC_CHECK/d' -e '/^doc\/Makefile$/d' -e '/^help\/Makefile$/d' configure.ac
autoreconf -fiv
./configure --prefix=/usr --libexecdir=/usr/lib/lightdm --localstatedir=/var --sbindir=/usr/bin \
            --sysconfdir=/etc --disable-static --disable-tests \
            --with-greeter-user=lightdm --with-greeter-session=lightdm-gtk-greeter
make
make install
cp tests/src/lightdm-session /usr/bin
sed -i '1 s/sh/bash --login/' /usr/bin/lightdm-session
rm -rf /etc/init
install -v -dm755 -o lightdm -g lightdm /var/lib/lightdm
install -v -dm755 -o lightdm -g lightdm /var/lib/lightdm-data
install -v -dm755 -o lightdm -g lightdm /var/cache/lightdm
install -v -dm770 -o lightdm -g lightdm /var/log/lightdm
EOF

pkg https://github.com/Xubuntu/lightdm-gtk-greeter/releases/download/lightdm-gtk-greeter-2.0.9/lightdm-gtk-greeter-2.0.9.tar.gz 35752d730f39293c2bbe884ef6963830 << 'EOF'
./configure --prefix=/usr --libexecdir=/usr/lib/lightdm --sbindir=/usr/bin --sysconfdir=/etc \
            --with-libxklavier --enable-kill-on-sigterm --disable-libido --disable-libindicator \
            --disable-static --disable-maintainer-mode
make
make install
EOF

pkg https://www.linuxfromscratch.org/blfs/downloads/13.1-systemd/blfs-systemd-units-20251204.tar.xz 5e36b19bcc9a817051a88c4167b51030 << 'EOF'
make install-lightdm
systemctl disable lightdm.service
EOF

# ログイン画面の見た目(壁紙の代わりに単色、アイコンは入れてある PNG のテーマ)
cat > /etc/lightdm/lightdm-gtk-greeter.conf << 'EOF'
[greeter]
theme-name = Adwaita
icon-theme-name = nuoveXT2
background = #2e4a62
font-name = Sans 11
EOF
chmod 644 /etc/lightdm/lightdm-gtk-greeter.conf

for f in /usr/bin/lightdm /usr/bin/lightdm-gtk-greeter /usr/bin/lightdm-session /etc/pam.d/lightdm \
         /etc/pam.d/lightdm-greeter /usr/share/xsessions/xfce.desktop \
         /usr/share/xgreeters/lightdm-gtk-greeter.desktop /usr/lib/systemd/system/lightdm.service; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

echo
echo "=== ALL OK: LightDM ==="
