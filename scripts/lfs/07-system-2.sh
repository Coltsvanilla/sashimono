#!/bin/bash
# 本の 8章(後半 8.33〜): 基本システムを作る。chroot の中の root で実行する。
# RUN_TESTS=1 を付けると、テストも実行する(結果は /sources/logs/名前.log)。付けなければテストは省く。
#
# このファイルは docs/ch08-commands-*.md から tools/doc2steps.awk で作った(以後はこのファイルが正)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

# 8.33 Ncurses(文字画面のライブラリ)
step ch08-ncurses << 'STEP_END'
cd /sources
rm -rf ncurses-6.6
tar -xf ncurses-6.6.tar.gz
cd ncurses-6.6
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --with-shared           \
            --without-debug         \
            --without-normal        \
            --with-cxx-shared       \
            --enable-pc-files       \
            --with-pkg-config-libdir=/usr/lib/pkgconfig
make
make DESTDIR=$PWD/dest install
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i dest/usr/include/curses.h
cp --remove-destination -av dest/* /
for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
done
ln -sfv libncursesw.so /usr/lib/libcurses.so
cp -v -R doc -T /usr/share/doc/ncurses-6.6
cd /sources
rm -rf ncurses-6.6
STEP_END

# 8.34 Sed(文字列の置き換え)
step ch08-sed << 'STEP_END'
cd /sources
rm -rf sed-4.10
tar -xf sed-4.10.tar.xz
cd sed-4.10
./configure --prefix=/usr
make
make html
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/sed.log; T=${PIPESTATUS[0]}; }
fi
# 並列で入れると、入れ替え途中の /usr/bin/sed を説明書の手順が使おうとして
# 「Permission denied」になり、sed.1 が入らないことがある。1 つずつ入れる。
make -j1 install
[ -s /usr/share/man/man1/sed.1 ] || { echo "=== NG: sed.1 was not installed ==="; exit 1; }
install -vDm644 doc/sed.html -t /usr/share/doc/sed-4.10
cd /sources
rm -rf sed-4.10
echo "=== OK: Sed (test=$T) ==="
STEP_END

# 8.35 Psmisc(プロセスを調べる道具)
step ch08-psmisc << 'STEP_END'
cd /sources
rm -rf psmisc-23.7
tar -xf psmisc-23.7.tar.xz
cd psmisc-23.7
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/psmisc.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf psmisc-23.7
echo "=== OK: Psmisc (test=$T) ==="
STEP_END

# 8.36 Gettext(メッセージの翻訳)
step ch08-gettext << 'STEP_END'
cd /sources
rm -rf gettext-1.0
tar -xf gettext-1.0.tar.xz
cd gettext-1.0
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/gettext-1.0
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/gettext.log; T=${PIPESTATUS[0]}; }
fi
make install
chmod -v 0755 /usr/lib/preloadable_libintl.so
cd /sources
rm -rf gettext-1.0
echo "=== OK: Gettext (test=$T) ==="
STEP_END

# 8.37 Bison(構文解析器を作る道具)
step ch08-bison << 'STEP_END'
cd /sources
rm -rf bison-3.8.2
tar -xf bison-3.8.2.tar.xz
cd bison-3.8.2
./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/bison.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf bison-3.8.2
echo "=== OK: Bison (test=$T) ==="
STEP_END

# 8.38 Grep(文字列の検索)
step ch08-grep << 'STEP_END'
cd /sources
rm -rf grep-3.12
tar -xf grep-3.12.tar.xz
cd grep-3.12
sed -i "s/echo/#echo/" src/egrep.sh
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/grep.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf grep-3.12
echo "=== OK: Grep (test=$T) ==="
STEP_END

# 8.39 Bash(シェル)
step ch08-bash << 'STEP_END'
cd /sources
rm -rf bash-5.3
tar -xf bash-5.3.tar.gz
cd bash-5.3
./configure --prefix=/usr             \
            --without-bash-malloc     \
            --with-installed-readline \
            --docdir=/usr/share/doc/bash-5.3
make
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { LC_ALL=C.UTF-8 su -s /usr/bin/expect tester << "EOF" 2>&1 | tee /sources/logs/bash.log
set timeout -1
spawn make tests
expect eof
lassign [wait] _ _ _ value
exit $value
EOF
  T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf bash-5.3
echo "=== OK: Bash (test=$T) ==="
STEP_END

# 8.40 Libtool(ライブラリ作りの補助)
step ch08-libtool << 'STEP_END'
cd /sources
rm -rf libtool-2.6.2
tar -xf libtool-2.6.2.tar.xz
cd libtool-2.6.2
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/libtool.log; T=${PIPESTATUS[0]}; }
fi
make install
rm -fv /usr/lib/libltdl.a
cd /sources
rm -rf libtool-2.6.2
echo "=== OK: Libtool (test=$T) ==="
STEP_END

# 8.41 GDBM(簡単なデータベース)
step ch08-gdbm << 'STEP_END'
cd /sources
rm -rf gdbm-1.26
tar -xf gdbm-1.26.tar.gz
cd gdbm-1.26
./configure --prefix=/usr    \
            --disable-static \
            --enable-libgdbm-compat
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/gdbm.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf gdbm-1.26
echo "=== OK: GDBM (test=$T) ==="
STEP_END

# 8.42 Gperf(ハッシュ関数を作る道具)
step ch08-gperf << 'STEP_END'
cd /sources
rm -rf gperf-3.3
tar -xf gperf-3.3.tar.gz
cd gperf-3.3
./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/gperf.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf gperf-3.3
echo "=== OK: Gperf (test=$T) ==="
STEP_END

# 8.43 Expat(XML の読み取り)
step ch08-expat << 'STEP_END'
cd /sources
rm -rf expat-2.11.0
tar -xf expat-2.11.0.tar.xz
cd expat-2.11.0
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/expat-2.11.0
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/expat.log; T=${PIPESTATUS[0]}; }
fi
make install
install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.11.0
cd /sources
rm -rf expat-2.11.0
echo "=== OK: Expat (test=$T) ==="
STEP_END

# 8.44 Inetutils(基本のネットワークコマンド)
step ch08-inetutils << 'STEP_END'
cd /sources
rm -rf inetutils-2.8
tar -xf inetutils-2.8.tar.gz
cd inetutils-2.8
sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
./configure --prefix=/usr        \
            --bindir=/usr/bin    \
            --localstatedir=/var \
            --disable-logger     \
            --disable-whois      \
            --disable-rcp        \
            --disable-rexec      \
            --disable-rlogin     \
            --disable-rsh        \
            --disable-servers
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/inetutils.log; T=${PIPESTATUS[0]}; }
fi
make install
mv -v /usr/{,s}bin/ifconfig
cd /sources
rm -rf inetutils-2.8
echo "=== OK: Inetutils (test=$T) ==="
STEP_END

# 8.45 Less(ファイルを1画面ずつ読む)
step ch08-less << 'STEP_END'
cd /sources
rm -rf less-704
tar -xf less-704.tar.gz
cd less-704
./configure --prefix=/usr --sysconfdir=/etc
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/less.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf less-704
echo "=== OK: Less (test=$T) ==="
STEP_END

# 8.46 Perl(プログラミング言語)
step ch08-perl << 'STEP_END'
cd /sources
rm -rf perl-5.44.0
tar -xf perl-5.44.0.tar.xz
cd perl-5.44.0
export BUILD_ZLIB=False
export BUILD_BZIP2=0
sh Configure -des                                          \
             -D prefix=/usr                                \
             -D vendorprefix=/usr                          \
             -D privlib=/usr/lib/perl5/5.44/core_perl      \
             -D archlib=/usr/lib/perl5/5.44/core_perl      \
             -D sitelib=/usr/lib/perl5/5.44/site_perl      \
             -D sitearch=/usr/lib/perl5/5.44/site_perl     \
             -D vendorlib=/usr/lib/perl5/5.44/vendor_perl  \
             -D vendorarch=/usr/lib/perl5/5.44/vendor_perl \
             -D man1dir=/usr/share/man/man1                \
             -D man3dir=/usr/share/man/man3                \
             -D pager="/usr/bin/less -isR"                 \
             -D useshrplib                                 \
             -D usethreads
make
if [ "$RUN_TESTS" = 1 ]; then
  { TEST_JOBS=8 make test_harness 2>&1 | tee /sources/logs/perl.log; T=${PIPESTATUS[0]}; }
fi
make install
unset BUILD_ZLIB BUILD_BZIP2
cd /sources
rm -rf perl-5.44.0
echo "=== OK: Perl (test=$T) ==="
STEP_END

# 8.47 Autoconf(configure を作る道具)
step ch08-autoconf << 'STEP_END'
cd /sources
rm -rf autoconf-2.73
tar -xf autoconf-2.73.tar.xz
cd autoconf-2.73
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/autoconf.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf autoconf-2.73
echo "=== OK: Autoconf (test=$T) ==="
STEP_END

# 8.48 Automake(Makefile を作る道具)
step ch08-automake << 'STEP_END'
cd /sources
rm -rf automake-1.18.1
tar -xf automake-1.18.1.tar.xz
cd automake-1.18.1
./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1
make
if [ "$RUN_TESTS" = 1 ]; then
  { make -j8 check 2>&1 | tee /sources/logs/automake.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf automake-1.18.1
echo "=== OK: Automake (test=$T) ==="
STEP_END

# 8.49 OpenSSL(暗号ライブラリ)
step ch08-openssl << 'STEP_END'
cd /sources
rm -rf openssl-4.1.0
tar -xf openssl-4.1.0.tar.gz
cd openssl-4.1.0
./config --prefix=/usr         \
         --openssldir=/etc/ssl \
         --libdir=lib          \
         shared                \
         zlib-dynamic
make
if [ "$RUN_TESTS" = 1 ]; then
  { HARNESS_JOBS=8 make test 2>&1 | tee /sources/logs/openssl.log; T=${PIPESTATUS[0]}; }
fi
make INSTALL_LIBS= MANSUFFIX=ssl install
mv -v /usr/share/doc/openssl /usr/share/doc/openssl-4.1.0
cp -vfr doc/* /usr/share/doc/openssl-4.1.0
cd /sources
rm -rf openssl-4.1.0
echo "=== OK: OpenSSL (test=$T) ==="
STEP_END

# 8.50 Libelf(実行ファイル形式を扱うライブラリ)
step ch08-libelf << 'STEP_END'
cd /sources
rm -rf elfutils-0.195
tar -xf elfutils-0.195.tar.bz2
cd elfutils-0.195
./configure --prefix=/usr        \
            --disable-debuginfod \
            --enable-libdebuginfod=dummy
make -C lib
make -C libelf
if [ "$RUN_TESTS" = 1 ]; then
  { make -k check 2>&1 | tee /sources/logs/libelf.log; T=${PIPESTATUS[0]}; }
fi
make -C libelf install
install -vm644 config/libelf.pc /usr/lib/pkgconfig
rm /usr/lib/libelf.a
cd /sources
rm -rf elfutils-0.195
echo "=== OK: Libelf (test=$T) ==="
STEP_END

# 8.51 Libffi(ほかの言語の関数を呼ぶ仕組み)
step ch08-libffi << 'STEP_END'
cd /sources
rm -rf libffi-3.8.2
tar -xf libffi-3.8.2.tar.gz
cd libffi-3.8.2
./configure --prefix=/usr    \
            --disable-static \
            --without-gcc-arch
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/libffi.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf libffi-3.8.2
echo "=== OK: Libffi (test=$T) ==="
STEP_END

# 8.52 Sqlite(データベース)
step ch08-sqlite << 'STEP_END'
cd /sources
rm -rf sqlite-autoconf-3530400
tar -xf sqlite-autoconf-3530400.tar.gz
cd sqlite-autoconf-3530400
python3 -m zipfile -e ../sqlite-doc-3530400.zip .
./configure --prefix=/usr     \
            --disable-static  \
            --enable-fts{4,5} \
            CPPFLAGS="-D SQLITE_ENABLE_COLUMN_METADATA=1 \
                      -D SQLITE_ENABLE_UNLOCK_NOTIFY=1   \
                      -D SQLITE_ENABLE_DBSTAT_VTAB=1     \
                      -D SQLITE_SECURE_DELETE=1"
make LDFLAGS.rpath=""
make install
cp -v -R sqlite-doc-3530400 -T /usr/share/doc/sqlite-3.53.4
cd /sources
rm -rf sqlite-autoconf-3530400
STEP_END

# 8.53 mpdecimal(10進数の計算)
step ch08-mpdecimal << 'STEP_END'
cd /sources
rm -rf mpdecimal-4.0.1
tar -xf mpdecimal-4.0.1.tar.gz
cd mpdecimal-4.0.1
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpdecimal-4.0.1
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check_local 2>&1 | tee /sources/logs/mpdecimal.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf mpdecimal-4.0.1
echo "=== OK: mpdecimal (test=$T) ==="
STEP_END

# 8.54 Python(プログラミング言語)
step ch08-python << 'STEP_END'
cd /sources
rm -rf Python-3.14.11
tar -xf Python-3.14.11.tar.xz
cd Python-3.14.11
patch -Np1 -i ../Python-3.14.8-openssl_4-1.patch
./configure --prefix=/usr          \
            --enable-shared        \
            --with-system-expat    \
            --enable-optimizations \
            --without-static-libpython
make
if [ "$RUN_TESTS" = 1 ]; then
  { make test TESTOPTS="--timeout 120" 2>&1 | tee /sources/logs/python.log; T=${PIPESTATUS[0]}; }
fi
make install
cat > /etc/pip.conf << EOF
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
install -v -dm755 /usr/share/doc/python-3.14.11/html
tar --strip-components=1  \
    --no-same-owner       \
    --no-same-permissions \
    -C /usr/share/doc/python-3.14.11/html \
    -xvf ../python-3.14.11-docs-html.tar.bz2
cd /sources
rm -rf Python-3.14.11
echo "=== OK: Python (test=$T) ==="
STEP_END

# 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)
step ch08-flit-core << 'STEP_END'
cd /sources
rm -rf flit_core-4.0.2
tar -xf flit_core-4.0.2.tar.gz
cd flit_core-4.0.2
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist flit_core
cd /sources
rm -rf flit_core-4.0.2
STEP_END

# 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)
step ch08-packaging << 'STEP_END'
cd /sources
rm -rf packaging-26.3
tar -xf packaging-26.3.tar.gz
cd packaging-26.3
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist packaging
cd /sources
rm -rf packaging-26.3
STEP_END

# 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)
step ch08-wheel << 'STEP_END'
cd /sources
rm -rf wheel-0.48.0
tar -xf wheel-0.48.0.tar.gz
cd wheel-0.48.0
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist wheel
cd /sources
rm -rf wheel-0.48.0
STEP_END

# 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)
step ch08-setuptools << 'STEP_END'
cd /sources
rm -rf setuptools-84.0.0
tar -xf setuptools-84.0.0.tar.gz
cd setuptools-84.0.0
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist setuptools
cd /sources
rm -rf setuptools-84.0.0
STEP_END

# 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)
step ch08-meson << 'STEP_END'
cd /sources
rm -rf meson-1.12.0
tar -xf meson-1.12.0.tar.gz
cd meson-1.12.0
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist meson
install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
cd /sources
rm -rf meson-1.12.0
STEP_END

# 8.60 Kmod(カーネルモジュールの操作)
step ch08-kmod << 'STEP_END'
cd /sources
rm -rf kmod-34.2
tar -xf kmod-34.2.tar.xz
cd kmod-34.2
mkdir -p build
cd build
meson setup --prefix=/usr ..    \
            --buildtype=release \
            -D manpages=false
ninja
ninja install
cd /sources
rm -rf kmod-34.2
STEP_END

# 8.61 Coreutils(ls や cp などの基本コマンド)
step ch08-coreutils << 'STEP_END'
cd /sources
rm -rf coreutils-9.11
tar -xf coreutils-9.11.tar.xz
cd coreutils-9.11
patch -Np1 -i ../coreutils-9.11-i18n-1.patch
autoreconf -fv
automake -af
FORCE_UNSAFE_CONFIGURE=1 ./configure \
            --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make NON_ROOT_USERNAME=tester check-root 2>&1 | tee /sources/logs/coreutils-root.log; T1=${PIPESTATUS[0]}; }
fi
if [ "$RUN_TESTS" = 1 ]; then
  { getent group dummy > /dev/null || groupadd -g 102 dummy -U tester; }
fi
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make -k RUN_EXPENSIVE_TESTS=yes check" < /dev/null 2>&1 | tee /sources/logs/coreutils.log; T=${PIPESTATUS[0]}; }
fi
getent group dummy > /dev/null && groupdel dummy || true
make install
mv -v /usr/bin/chroot /usr/sbin
mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
cd /sources
rm -rf coreutils-9.11
echo "=== OK: Coreutils (test=$T1,$T) ==="
STEP_END

# 8.62 Diffutils(ファイルの違いを調べる)
step ch08-diffutils << 'STEP_END'
cd /sources
rm -rf diffutils-3.12
tar -xf diffutils-3.12.tar.xz
cd diffutils-3.12
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/diffutils.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf diffutils-3.12
echo "=== OK: Diffutils (test=$T) ==="
STEP_END

# 8.63 Findutils(ファイルを探す)
step ch08-findutils << 'STEP_END'
cd /sources
rm -rf findutils-4.11.0
tar -xf findutils-4.11.0.tar.xz
cd findutils-4.11.0
./configure --prefix=/usr --localstatedir=/var/lib/locate
make
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make check -k" 2>&1 | tee /sources/logs/findutils.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf findutils-4.11.0
echo "=== OK: Findutils (test=$T) ==="
STEP_END

# 8.64 Groff(文書の整形)
step ch08-groff << 'STEP_END'
cd /sources
rm -rf groff-1.24.1
tar -xf groff-1.24.1.tar.gz
cd groff-1.24.1
PAGE=A4 ./configure --prefix=/usr
make -j1
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/groff.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf groff-1.24.1
echo "=== OK: Groff (test=$T) ==="
STEP_END

# 8.65 GRUB(ブートローダー)
step ch08-grub << 'STEP_END'
cd /sources
rm -rf grub-2.14
tar -xf grub-2.14.tar.xz
cd grub-2.14
unset {C,CPP,CXX,LD}FLAGS
sed 's/--image-base/--nonexist-linker-option/' -i configure
./configure --prefix=/usr     \
            --sysconfdir=/etc \
            --disable-efiemu  \
            --disable-werror
make
make install
cd /sources
rm -rf grub-2.14
STEP_END

# 8.66 Gzip(圧縮)
step ch08-gzip << 'STEP_END'
cd /sources
rm -rf gzip-1.14
tar -xf gzip-1.14.tar.xz
cd gzip-1.14
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/gzip.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf gzip-1.14
echo "=== OK: Gzip (test=$T) ==="
STEP_END

# 8.67 IPRoute2(ネットワークの設定)
step ch08-iproute2 << 'STEP_END'
cd /sources
rm -rf iproute2-7.1.0
tar -xf iproute2-7.1.0.tar.xz
cd iproute2-7.1.0
sed -i /ARPD/d Makefile
rm -fv man/man8/arpd.8
make NETNS_RUN_DIR=/run/netns
make SBINDIR=/usr/sbin install
install -vDm644 COPYING README* -t /usr/share/doc/iproute2-7.1.0
cd /sources
rm -rf iproute2-7.1.0
STEP_END

# 8.68 Kbd(キーボードと画面の文字)
step ch08-kbd << 'STEP_END'
cd /sources
rm -rf kbd-2.10.0
tar -xf kbd-2.10.0.tar.xz
cd kbd-2.10.0
patch -Np1 -i ../kbd-2.10.0-backspace-1.patch
sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
./configure --prefix=/usr --disable-vlock
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/kbd.log; T=${PIPESTATUS[0]}; }
fi
make install
cp -R -v docs/doc -T /usr/share/doc/kbd-2.10.0
cd /sources
rm -rf kbd-2.10.0
echo "=== OK: Kbd (test=$T) ==="
STEP_END

# 8.69 Libpipeline(プログラムをつなぐライブラリ)
step ch08-libpipeline << 'STEP_END'
cd /sources
rm -rf libpipeline-1.5.8
tar -xf libpipeline-1.5.8.tar.gz
cd libpipeline-1.5.8
./configure --prefix=/usr
make
make install
cd /sources
rm -rf libpipeline-1.5.8
STEP_END

# 8.70 Make(ビルドの実行役)
step ch08-make << 'STEP_END'
cd /sources
rm -rf make-4.4.1
tar -xf make-4.4.1.tar.gz
cd make-4.4.1
./configure --prefix=/usr
make
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/make.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf make-4.4.1
echo "=== OK: Make (test=$T) ==="
STEP_END

# 8.71 Patch(差分の適用)
step ch08-patch << 'STEP_END'
cd /sources
rm -rf patch-2.8.1
tar -xf patch-2.8.1.tar.xz
cd patch-2.8.1
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/patch.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf patch-2.8.1
echo "=== OK: Patch (test=$T) ==="
STEP_END

# 8.72 Tar(アーカイブ)
step ch08-tar << 'STEP_END'
cd /sources
rm -rf tar-1.35
tar -xf tar-1.35.tar.xz
cd tar-1.35
patch -Np1 -i ../tar-1.35-acl_fix-1.patch
FORCE_UNSAFE_CONFIGURE=1  \
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/tar.log; T=${PIPESTATUS[0]}; }
fi
make install
make -C doc install-html docdir=/usr/share/doc/tar-1.35
cd /sources
rm -rf tar-1.35
echo "=== OK: Tar (test=$T) ==="
STEP_END

# 8.73 Texinfo(info 形式の文書)
step ch08-texinfo << 'STEP_END'
cd /sources
rm -rf texinfo-7.3
tar -xf texinfo-7.3.tar.xz
cd texinfo-7.3
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/texinfo.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf texinfo-7.3
echo "=== OK: Texinfo (test=$T) ==="
STEP_END

# 8.74 Vim(テキストエディタ)
step ch08-vim << 'STEP_END'
cd /sources
rm -rf vim-9.2.1434
tar -xf vim-9.2.1434.tar.gz
cd vim-9.2.1434
echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
./configure --prefix=/usr
make
chown -R tester .
sed '/test_plugin_glvs/d' -i src/testdir/Make_all.mak
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "TERM=xterm-256color LANG=en_US.UTF-8 make -j1 test" &> /sources/logs/vim.log; T=$?; }
fi
make install
ln -sfv vim /usr/bin/vi
for L in  /usr/share/man/{,*/}man1/vim.1; do
    ln -sfv vim.1 $(dirname $L)/vi.1
done
ln -sfnv ../vim/vim92/doc /usr/share/doc/vim-9.2.1434
cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc

" Ensure defaults are set before customizing settings, not after
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1

set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif

" End /etc/vimrc
EOF
cd /sources
rm -rf vim-9.2.1434
echo "=== OK: Vim (test=$T) ==="
STEP_END

# 8.75 MarkupSafe、8.76 Jinja2(systemd のビルドに使う Python の部品)
step ch08-markupsafe << 'STEP_END'
cd /sources
rm -rf markupsafe-3.0.3
tar -xf markupsafe-3.0.3.tar.gz
cd markupsafe-3.0.3
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist Markupsafe
cd /sources
rm -rf markupsafe-3.0.3
STEP_END

# 8.75 MarkupSafe、8.76 Jinja2(systemd のビルドに使う Python の部品)
step ch08-jinja2 << 'STEP_END'
cd /sources
rm -rf jinja2-3.1.6
tar -xf jinja2-3.1.6.tar.gz
cd jinja2-3.1.6
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist Jinja2
cd /sources
rm -rf jinja2-3.1.6
STEP_END

# 8.77 Systemd(システムの起動と管理)
step ch08-systemd << 'STEP_END'
cd /sources
rm -rf systemd-261.2
tar -xf systemd-261.2.tar.gz
cd systemd-261.2
sed -e 's/GROUP="render"/GROUP="video"/' \
    -e 's/GROUP="sgx", //'               \
    -i rules.d/50-udev-default.rules.in
mkdir -p build
cd build
meson setup ..                \
      --prefix=/usr           \
      --buildtype=release     \
      -D default-dnssec=no    \
      -D firstboot=false      \
      -D install-tests=false  \
      -D ldconfig=false       \
      -D sysusers=false       \
      -D rpmmacrosdir=no      \
      -D homed=disabled       \
      -D man=disabled         \
      -D mode=release         \
      -D pamconfdir=no        \
      -D dev-kvm-mode=0660    \
      -D nobody-group=nogroup \
      -D sysupdate=disabled   \
      -D ukify=disabled       \
      -D docdir=/usr/share/doc/systemd-261.2
ninja
echo 'NAME="Linux From Scratch"' > /etc/os-release
if [ "$RUN_TESTS" = 1 ]; then
  { unshare -m ninja test 2>&1 | tee /sources/logs/systemd.log; T=${PIPESTATUS[0]}; }
fi
ninja install
tar -xf ../../systemd-man-pages-261.2.tar.xz \
    --no-same-owner --strip-components=1     \
    -C /usr/share/man
systemd-machine-id-setup
systemctl preset-all
cd /sources
rm -rf systemd-261.2
echo "=== OK: Systemd (test=$T) ==="
STEP_END

# 8.78 D-Bus(プログラム同士の連絡役)
step ch08-d-bus << 'STEP_END'
cd /sources
rm -rf dbus-1.16.4
tar -xf dbus-1.16.4.tar.xz
cd dbus-1.16.4
mkdir -p build
cd build
meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback ..
ninja
if [ "$RUN_TESTS" = 1 ]; then
  { ninja test 2>&1 | tee /sources/logs/dbus.log; T=${PIPESTATUS[0]}; }
fi
ninja install
ln -sfv /etc/machine-id /var/lib/dbus
cd /sources
rm -rf dbus-1.16.4
echo "=== OK: D-Bus (test=$T) ==="
STEP_END

# 8.79 Man-DB(man コマンド)
step ch08-man-db << 'STEP_END'
cd /sources
rm -rf man-db-2.13.1
tar -xf man-db-2.13.1.tar.xz
cd man-db-2.13.1
./configure --prefix=/usr                         \
            --docdir=/usr/share/doc/man-db-2.13.1 \
            --sysconfdir=/etc                     \
            --disable-setuid                      \
            --enable-cache-owner=bin              \
            --with-browser=/usr/bin/lynx          \
            --with-vgrind=/usr/bin/vgrind         \
            --with-grap=/usr/bin/grap
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/man-db.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf man-db-2.13.1
echo "=== OK: Man-DB (test=$T) ==="
STEP_END

# 8.80 Procps-ng(ps や top)
step ch08-procps-ng << 'STEP_END'
cd /sources
rm -rf procps-ng-4.0.7
tar -xf procps-ng-4.0.7.tar.xz
cd procps-ng-4.0.7
./configure --prefix=/usr                           \
            --docdir=/usr/share/doc/procps-ng-4.0.7 \
            --disable-static                        \
            --disable-kill                          \
            --enable-watch8bit                      \
            --with-systemd
make
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/procps-ng.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf procps-ng-4.0.7
echo "=== OK: Procps-ng (test=$T) ==="
STEP_END

# 8.81 Util-linux(ディスクや端末の道具)
step ch08-util-linux << 'STEP_END'
cd /sources
rm -rf util-linux-2.42.4
tar -xf util-linux-2.42.4.tar.xz
cd util-linux-2.42.4
./configure --bindir=/usr/bin     \
            --libdir=/usr/lib     \
            --runstatedir=/run    \
            --sbindir=/usr/sbin   \
            --disable-chfn-chsh   \
            --disable-login       \
            --disable-nologin     \
            --disable-su          \
            --disable-setpriv     \
            --disable-runuser     \
            --disable-pylibmount  \
            --disable-liblastlog2 \
            --disable-static      \
            --without-python      \
            ADJTIME_PATH=/var/lib/hwclock/adjtime \
            --docdir=/usr/share/doc/util-linux-2.42.4
make
touch /etc/fstab
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "make -k check" 2>&1 | tee /sources/logs/util-linux.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf util-linux-2.42.4
echo "=== OK: Util-linux (test=$T) ==="
STEP_END

# 8.82 E2fsprogs(ext4 ファイルシステムの道具)
step ch08-e2fsprogs << 'STEP_END'
cd /sources
rm -rf e2fsprogs-1.47.4
tar -xf e2fsprogs-1.47.4.tar.gz
cd e2fsprogs-1.47.4
mkdir -v build
cd build
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-elf-shlibs \
             --disable-libblkid  \
             --disable-libuuid   \
             --disable-uuidd     \
             --disable-fsck
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/e2fsprogs.log; T=${PIPESTATUS[0]}; }
fi
make install
rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
gunzip -v /usr/share/info/libext2fs.info.gz
install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info
makeinfo -o      doc/com_err.info ../lib/et/com_err.texinfo
install -v -m644 doc/com_err.info /usr/share/info
install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info
cd /sources
rm -rf e2fsprogs-1.47.4
echo "=== OK: E2fsprogs (test=$T) ==="
STEP_END

echo "=== ALL OK: base system part 2 (chapter 8) ==="
