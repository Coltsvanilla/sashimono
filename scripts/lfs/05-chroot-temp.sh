#!/bin/bash
# 本の 7.5〜7.15: chroot の中で、基本のフォルダとファイルを作り、残りの一時ツールを作る。
# chroot の中の root で実行する(build-all.sh が入る)。
#
# 7.7〜7.14 は docs/ch07-commands.md から tools/doc2steps.awk で作った(以後はこのファイルが正)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

section "7.5 Directories"
step ch07-directories << 'STEP_END'
mkdir -pv /{boot,home,mnt,opt,srv}

mkdir -pv /etc/{opt,sysconfig}
mkdir -pv /lib/firmware
mkdir -pv /media/{floppy,cdrom}
mkdir -pv /usr/{,local/}{include,src}
mkdir -pv /usr/lib/locale
mkdir -pv /usr/local/{bin,lib,sbin}
mkdir -pv /usr/{,local/}share/{color,dict,doc,info,locale,man}
mkdir -pv /usr/{,local/}share/{misc,terminfo,zoneinfo}
mkdir -pv /usr/{,local/}share/man/man{1..8}
mkdir -pv /var/{cache,local,log,mail,opt,spool}
mkdir -pv /var/lib/{color,misc,locate}

ln -sfv /run /var/run
ln -sfv /run/lock /var/lock

install -dv -m 0750 /root
install -dv -m 1777 /tmp /var/tmp
STEP_END

section "7.6 Essential files"
step ch07-essential-files << 'STEP_END'
ln -sfv /proc/self/mounts /etc/mtab

cat > /etc/hosts << EOF
127.0.0.1  localhost $(hostname)
::1        localhost
EOF

cat > /etc/passwd << "EOF"
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
EOF

cat > /etc/group << "EOF"
root:x:0:
bin:x:1:daemon
sys:x:2:
kmem:x:3:
tape:x:4:
tty:x:5:
daemon:x:6:
floppy:x:7:
disk:x:8:
lp:x:9:
dialout:x:10:
audio:x:11:
video:x:12:
utmp:x:13:
clock:x:14:
cdrom:x:15:
adm:x:16:
messagebus:x:18:
systemd-journal:x:23:
input:x:24:
mail:x:34:
kvm:x:61:
systemd-journal-gateway:x:73:
systemd-journal-remote:x:74:
systemd-journal-upload:x:75:
systemd-network:x:76:
systemd-resolve:x:77:
systemd-timesync:x:78:
systemd-coredump:x:79:
uuidd:x:80:
systemd-oom:x:81:
wheel:x:97:
users:x:999:
nogroup:x:65534:
EOF

# 8章のテスト用(8.85 で消す)
echo "tester:x:101:101::/home/tester:/bin/bash" >> /etc/passwd
echo "tester:x:101:" >> /etc/group
install -o tester -d /home/tester

touch /var/log/{btmp,lastlog,faillog,wtmp}
chgrp -v utmp /var/log/lastlog
chmod -v 664  /var/log/lastlog
chmod -v 600  /var/log/btmp
STEP_END

# 7.7 Gettext(翻訳メッセージ)
step ch07-gettext << 'STEP_END'
cd /sources
rm -rf gettext-1.0
tar -xf gettext-1.0.tar.xz
cd gettext-1.0
./configure --disable-shared
make
cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin
cd /sources
rm -rf gettext-1.0
STEP_END

# 7.8 Bison(構文解析器の生成)
step ch07-bison << 'STEP_END'
cd /sources
rm -rf bison-3.8.2
tar -xf bison-3.8.2.tar.xz
cd bison-3.8.2
./configure --prefix=/usr \
            --docdir=/usr/share/doc/bison-3.8.2
make
make install
cd /sources
rm -rf bison-3.8.2
STEP_END

# 7.9 Perl
step ch07-perl << 'STEP_END'
cd /sources
rm -rf perl-5.44.0
tar -xf perl-5.44.0.tar.xz
cd perl-5.44.0
sh Configure -des                                         \
             -D prefix=/usr                               \
             -D vendorprefix=/usr                         \
             -D useshrplib                                \
             -D privlib=/usr/lib/perl5/5.44/core_perl     \
             -D archlib=/usr/lib/perl5/5.44/core_perl     \
             -D sitelib=/usr/lib/perl5/5.44/site_perl     \
             -D sitearch=/usr/lib/perl5/5.44/site_perl    \
             -D vendorlib=/usr/lib/perl5/5.44/vendor_perl \
             -D vendorarch=/usr/lib/perl5/5.44/vendor_perl
make
make install
cd /sources
rm -rf perl-5.44.0
STEP_END

# 7.10 Zlib(圧縮ライブラリ)
step ch07-zlib << 'STEP_END'
cd /sources
rm -rf zlib-1.4
tar -xf zlib-1.4.tar.gz
cd zlib-1.4
./configure --prefix=/usr
make
make install
rm -fv /usr/lib/libz.a
cd /sources
rm -rf zlib-1.4
STEP_END

# 7.11 mpdecimal(10進数の計算)
step ch07-mpdecimal << 'STEP_END'
cd /sources
rm -rf mpdecimal-4.0.1
tar -xf mpdecimal-4.0.1.tar.gz
cd mpdecimal-4.0.1
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpdecimal-4.0.1
make
make install
cd /sources
rm -rf mpdecimal-4.0.1
STEP_END

# 7.12 Python
step ch07-python << 'STEP_END'
cd /sources
rm -rf Python-3.14.11
tar -xf Python-3.14.11.tar.xz
cd Python-3.14.11
./configure --prefix=/usr       \
            --enable-shared     \
            --without-ensurepip \
            --without-static-libpython
make
make install
cd /sources
rm -rf Python-3.14.11
STEP_END

# 7.13 Texinfo(説明書の生成)
step ch07-texinfo << 'STEP_END'
cd /sources
rm -rf texinfo-7.3
tar -xf texinfo-7.3.tar.xz
cd texinfo-7.3
./configure --prefix=/usr
make
make install
cd /sources
rm -rf texinfo-7.3
STEP_END

# 7.14 Util-linux(mount などのシステム用コマンド)
step ch07-util-linux << 'STEP_END'
cd /sources
rm -rf util-linux-2.42.4
tar -xf util-linux-2.42.4.tar.xz
cd util-linux-2.42.4
mkdir -pv /var/lib/hwclock
./configure --libdir=/usr/lib     \
            --runstatedir=/run    \
            --disable-chfn-chsh   \
            --disable-login       \
            --disable-nologin     \
            --disable-su          \
            --disable-setpriv     \
            --disable-runuser     \
            --disable-pylibmount  \
            --disable-static      \
            --disable-liblastlog2 \
            --without-python      \
            ADJTIME_PATH=/var/lib/hwclock/adjtime \
            --docdir=/usr/share/doc/util-linux-2.42.4
make
make install
cd /sources
rm -rf util-linux-2.42.4
STEP_END

section "7.15 Cleaning up"
step ch07-cleanup << 'STEP_END'
rm -rf /usr/share/{info,man,doc}/*
find /usr/{lib,libexec} -name \*.la -delete
rm -rf /tools
STEP_END

echo "=== ALL OK: chroot temporary tools (chapter 7) ==="
