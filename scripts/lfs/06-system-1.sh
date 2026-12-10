#!/bin/bash
# 本の 8章(前半 8.3〜8.32): 基本システムを作る。chroot の中の root で実行する。
# RUN_TESTS=1 を付けると、テストも実行する(結果は /sources/logs/名前.log)。付けなければテストは省く。
#
# このファイルは docs/ch08-commands-*.md から tools/doc2steps.awk で作った(以後はこのファイルが正)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

# 8.3 Man-pages(説明書)
step ch08-man-pages << 'STEP_END'
cd /sources
rm -rf man-pages-6.18
tar -xf man-pages-6.18.tar.xz
cd man-pages-6.18
rm -v man3/crypt*
make -R GIT=false prefix=/usr install
cd /sources
rm -rf man-pages-6.18
STEP_END

# 8.4 Iana-Etc(サービス名とポート番号の表)
step ch08-iana-etc << 'STEP_END'
cd /sources
rm -rf iana-etc-20260805
tar -xf iana-etc-20260805.tar.gz
cd iana-etc-20260805
cp -v services protocols /etc
cd /sources
rm -rf iana-etc-20260805
STEP_END

# ① ビルドとテスト
step ch08-glibc-build << 'STEP_END'
cd /sources
rm -rf glibc-2.44
tar -xf glibc-2.44.tar.xz
cd glibc-2.44
patch -Np1 -i ../glibc-fhs-1.patch
patch -Np1 -i ../glibc-2.44-upstream_fixes-5.patch
mkdir -v build
cd       build
../configure --prefix=/usr                   \
             --disable-werror                \
             --disable-nscd                  \
             libc_cv_slibdir=/usr/lib        \
             --enable-stack-protector=strong \
             --enable-kernel=5.10
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/glibc.log; T=${PIPESTATUS[0]}; }
fi
echo "=== OK: Glibc build (test=$T) ==="
STEP_END

# ② インストールと設定
step ch08-glibc-install << 'STEP_END'
cd /sources/glibc-2.44/build
touch /etc/ld.so.conf
sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile
make install
sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd
STEP_END

# ② インストールと設定
step ch08-locales << 'STEP_END'
localedef -i C -f UTF-8 C.UTF-8
localedef -i cs_CZ -f UTF-8 cs_CZ.UTF-8
localedef -i de_DE -f ISO-8859-1 de_DE
localedef -i de_DE@euro -f ISO-8859-15 de_DE@euro
localedef -i de_DE -f UTF-8 de_DE.UTF-8
localedef -i el_GR -f ISO-8859-7 el_GR
localedef -i en_GB -f ISO-8859-1 en_GB
localedef -i en_GB -f UTF-8 en_GB.UTF-8
localedef -i en_HK -f ISO-8859-1 en_HK
localedef -i en_PH -f ISO-8859-1 en_PH
localedef -i en_US -f ISO-8859-1 en_US
localedef -i en_US -f UTF-8 en_US.UTF-8
localedef -i es_ES -f ISO-8859-15 es_ES@euro
localedef -i es_MX -f ISO-8859-1 es_MX
localedef -i fa_IR -f UTF-8 fa_IR
localedef -i fr_FR -f ISO-8859-1 fr_FR
localedef -i fr_FR@euro -f ISO-8859-15 fr_FR@euro
localedef -i fr_FR -f UTF-8 fr_FR.UTF-8
localedef -i is_IS -f ISO-8859-1 is_IS
localedef -i is_IS -f UTF-8 is_IS.UTF-8
localedef -i it_IT -f ISO-8859-1 it_IT
localedef -i it_IT -f ISO-8859-15 it_IT@euro
localedef -i it_IT -f UTF-8 it_IT.UTF-8
localedef -i ja_JP -f EUC-JP ja_JP
localedef -i ja_JP -f UTF-8 ja_JP.UTF-8
localedef -i nl_NL@euro -f ISO-8859-15 nl_NL@euro
localedef -i ru_RU -f KOI8-R ru_RU.KOI8-R
localedef -i ru_RU -f UTF-8 ru_RU.UTF-8
localedef -i se_NO -f UTF-8 se_NO.UTF-8
localedef -i ta_IN -f UTF-8 ta_IN.UTF-8
localedef -i tr_TR -f UTF-8 tr_TR.UTF-8
localedef -i zh_CN -f GB18030 zh_CN.GB18030
localedef -i zh_HK -f BIG5-HKSCS zh_HK.BIG5-HKSCS
localedef -i zh_TW -f UTF-8 zh_TW.UTF-8
STEP_END

# ② インストールと設定
step ch08-glibc << 'STEP_END'
cd /sources/glibc-2.44/build
cat > /etc/nsswitch.conf << "EOF"
# Begin /etc/nsswitch.conf

passwd: files systemd
group: files systemd
shadow: files systemd

hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files

protocols: files
services: files
ethers: files
rpc: files

# End /etc/nsswitch.conf
EOF
tar -xf ../../tzdata2026f.tar.gz
ZONEINFO=/usr/share/zoneinfo
mkdir -pv $ZONEINFO/{posix,right}
for tz in etcetera southamerica northamerica europe africa antarctica  \
          asia australasia backward; do
    zic -L /dev/null   -d $ZONEINFO       ${tz}
    zic -L /dev/null   -d $ZONEINFO/posix ${tz}
    zic -L leapseconds -d $ZONEINFO/right ${tz}
done
cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
zic -d $ZONEINFO -p America/New_York
unset ZONEINFO tz
ln -sfv /usr/share/zoneinfo/Asia/Tokyo /etc/localtime
cat > /etc/ld.so.conf << "EOF"
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib

EOF
cat >> /etc/ld.so.conf << "EOF"
# Add an include directory
include /etc/ld.so.conf.d/*.conf

EOF
mkdir -pv /etc/ld.so.conf.d
cd /sources
rm -rf glibc-2.44
date
STEP_END

# 8.6 Zlib(圧縮ライブラリ)
step ch08-zlib << 'STEP_END'
cd /sources
rm -rf zlib-1.4
tar -xf zlib-1.4.tar.gz
cd zlib-1.4
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/zlib.log; T=${PIPESTATUS[0]}; }
fi
make install
rm -fv /usr/lib/libz.a
cd /sources
rm -rf zlib-1.4
echo "=== OK: Zlib (test=$T) ==="
STEP_END

# 8.7 Bzip2(圧縮)
step ch08-bzip2 << 'STEP_END'
cd /sources
rm -rf bzip2-1.0.8
tar -xf bzip2-1.0.8.tar.gz
cd bzip2-1.0.8
patch -Np1 -i ../bzip2-1.0.8-install_docs-1.patch
sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
make -f Makefile-libbz2_so
make clean
make
make PREFIX=/usr install
cp -av libbz2.so.* /usr/lib
ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so
ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so.1
cp -v bzip2-shared /usr/bin/bzip2
for i in /usr/bin/{bzcat,bunzip2}; do
  ln -sfv bzip2 $i
done
rm -fv /usr/lib/libbz2.a
cd /sources
rm -rf bzip2-1.0.8
STEP_END

# 8.8 Xz(圧縮)
step ch08-xz << 'STEP_END'
cd /sources
rm -rf xz-5.8.4
tar -xf xz-5.8.4.tar.xz
cd xz-5.8.4
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/xz-5.8.4
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/xz.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf xz-5.8.4
echo "=== OK: Xz (test=$T) ==="
STEP_END

# 8.9 Lz4(高速な圧縮)
step ch08-lz4 << 'STEP_END'
cd /sources
rm -rf lz4-1.10.0
tar -xf lz4-1.10.0.tar.gz
cd lz4-1.10.0
make BUILD_STATIC=no PREFIX=/usr
if [ "$RUN_TESTS" = 1 ]; then
  { make -j1 check 2>&1 | tee /sources/logs/lz4.log; T=${PIPESTATUS[0]}; }
fi
make BUILD_STATIC=no PREFIX=/usr install
cd /sources
rm -rf lz4-1.10.0
echo "=== OK: Lz4 (test=$T) ==="
STEP_END

# 8.10 Zstd(圧縮)
step ch08-zstd << 'STEP_END'
cd /sources
rm -rf zstd-1.5.7
tar -xf zstd-1.5.7.tar.gz
cd zstd-1.5.7
make prefix=/usr
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/zstd.log; T=${PIPESTATUS[0]}; }
fi
make prefix=/usr install
rm -v /usr/lib/libzstd.a
cd /sources
rm -rf zstd-1.5.7
echo "=== OK: Zstd (test=$T) ==="
STEP_END

# 8.11 File(ファイルの種類の判定)
step ch08-file << 'STEP_END'
cd /sources
rm -rf file-5.48
tar -xf file-5.48.tar.gz
cd file-5.48
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/file.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf file-5.48
echo "=== OK: File (test=$T) ==="
STEP_END

# 8.12 Readline(コマンド行の編集)
step ch08-readline << 'STEP_END'
cd /sources
rm -rf readline-8.3
tar -xf readline-8.3.tar.gz
cd readline-8.3
sed -i '/MV.*old/d' Makefile.in
sed -i '/{OLDSUFF}/c:' support/shlib-install
sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
sed -e '270a\
     else\
       chars_avail = 1;'      \
    -e '288i\   result = -1;' \
    -i.orig input.c
./configure --prefix=/usr    \
            --disable-static \
            --with-curses    \
            --docdir=/usr/share/doc/readline-8.3
make SHLIB_LIBS="-lncursesw"
make install
install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.3
cd /sources
rm -rf readline-8.3
STEP_END

# 8.13 Pcre2(正規表現ライブラリ)
step ch08-pcre2 << 'STEP_END'
cd /sources
rm -rf pcre2-10.49
tar -xf pcre2-10.49.tar.bz2
cd pcre2-10.49
./configure --prefix=/usr                       \
            --docdir=/usr/share/doc/pcre2-10.49 \
            --enable-unicode                    \
            --enable-jit                        \
            --enable-pcre2-16                   \
            --enable-pcre2-32                   \
            --enable-pcre2grep-libz             \
            --enable-pcre2grep-libbz2           \
            --enable-pcre2test-libreadline      \
            --disable-static
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/pcre2.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf pcre2-10.49
echo "=== OK: Pcre2 (test=$T) ==="
STEP_END

# 8.14 M4(マクロ処理)
step ch08-m4 << 'STEP_END'
cd /sources
rm -rf m4-1.4.21
tar -xf m4-1.4.21.tar.xz
cd m4-1.4.21
./configure --prefix=/usr
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/m4.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf m4-1.4.21
echo "=== OK: M4 (test=$T) ==="
STEP_END

# 8.15 Bc(計算機)
step ch08-bc << 'STEP_END'
cd /sources
rm -rf bc-7.0.3
tar -xf bc-7.0.3.tar.xz
cd bc-7.0.3
CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r
make
if [ "$RUN_TESTS" = 1 ]; then
  { make test 2>&1 | tee /sources/logs/bc.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf bc-7.0.3
echo "=== OK: Bc (test=$T) ==="
STEP_END

# 8.16 Flex(字句解析器の生成)
step ch08-flex << 'STEP_END'
cd /sources
rm -rf flex-2.6.4
tar -xf flex-2.6.4.tar.gz
cd flex-2.6.4
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/flex-2.6.4
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/flex.log; T=${PIPESTATUS[0]}; }
fi
make install
ln -sfv flex   /usr/bin/lex
ln -sfv flex.1 /usr/share/man/man1/lex.1
cd /sources
rm -rf flex-2.6.4
echo "=== OK: Flex (test=$T) ==="
STEP_END

# 8.17 Tcl(テストで使うスクリプト言語)
step ch08-tcl << 'STEP_END'
cd /sources
rm -rf tcl8.6.18
tar -xf tcl8.6.18-src.tar.gz
cd tcl8.6.18
SRCDIR=$(pwd)
cd unix
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --disable-rpath
make
sed -e "s|$SRCDIR/unix|/usr/lib|" \
    -e "s|$SRCDIR|/usr/include|"  \
    -i tclConfig.sh
sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.13|/usr/lib/tdbc1.1.13|" \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13/generic|/usr/include|"     \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13/library|/usr/lib/tcl8.6|"  \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13|/usr/include|"             \
    -i pkgs/tdbc1.1.13/tdbcConfig.sh
sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.7|/usr/lib/itcl4.3.7|" \
    -e "s|$SRCDIR/pkgs/itcl4.3.7/generic|/usr/include|"    \
    -e "s|$SRCDIR/pkgs/itcl4.3.7|/usr/include|"            \
    -i pkgs/itcl4.3.7/itclConfig.sh
unset SRCDIR
if [ "$RUN_TESTS" = 1 ]; then
  { LC_ALL=C.UTF-8 make test 2>&1 | tee /sources/logs/tcl.log; T=${PIPESTATUS[0]}; }
fi
make install
chmod 644 /usr/lib/libtclstub8.6.a
chmod -v u+w /usr/lib/libtcl8.6.so
make install-private-headers
ln -sfv tclsh8.6 /usr/bin/tclsh
mv -v /usr/share/man/man3/{Thread,Tcl_Thread}.3
cd ..
tar -xf ../tcl8.6.18-html.tar.gz --strip-components=1
mkdir -v -p /usr/share/doc/tcl-8.6.18
cp -v -r  ./html/* /usr/share/doc/tcl-8.6.18
cd /sources
rm -rf tcl8.6.18
echo "=== OK: Tcl (test=$T) ==="
STEP_END

# 8.18 Expect(対話プログラムの自動操作)
step ch08-expect << 'STEP_END'
cd /sources
rm -rf expect5.45.4
tar -xf expect5.45.4.tar.gz
cd expect5.45.4
python3 -c 'from pty import spawn; spawn(["echo", "ok"])'
patch -Np1 -i ../expect-5.45.4-gcc15-1.patch
./configure --prefix=/usr           \
            --with-tcl=/usr/lib     \
            --enable-shared         \
            --disable-rpath         \
            --mandir=/usr/share/man \
            --with-tclinclude=/usr/include
make
if [ "$RUN_TESTS" = 1 ]; then
  { make test 2>&1 | tee /sources/logs/expect.log; T=${PIPESTATUS[0]}; }
fi
make install
ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
cd /sources
rm -rf expect5.45.4
echo "=== OK: Expect (test=$T) ==="
STEP_END

# 8.19 DejaGNU(テストの実行の仕組み)
step ch08-dejagnu << 'STEP_END'
cd /sources
rm -rf dejagnu-1.6.3
tar -xf dejagnu-1.6.3.tar.gz
cd dejagnu-1.6.3
mkdir -v build
cd       build
../configure --prefix=/usr
makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
makeinfo --plaintext       -o doc/dejagnu.txt  ../doc/dejagnu.texi
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/dejagnu.log; T=${PIPESTATUS[0]}; }
fi
make install
install -v -dm755  /usr/share/doc/dejagnu-1.6.3
install -v -m644   doc/dejagnu.{html,txt} /usr/share/doc/dejagnu-1.6.3
cd /sources
rm -rf dejagnu-1.6.3
echo "=== OK: DejaGNU (test=$T) ==="
STEP_END

# 8.20 Ninja(高速なビルド実行役)
step ch08-ninja << 'STEP_END'
cd /sources
rm -rf ninja-1.13.2
tar -xf ninja-1.13.2.tar.gz
cd ninja-1.13.2
sed -i '/int Guess/a \
  int   j = 0;\
  char* jobs = getenv( "NINJAJOBS" );\
  if ( jobs != NULL ) j = atoi( jobs );\
  if ( j > 0 ) return j;\
' src/ninja.cc
python3 configure.py --bootstrap --verbose
install -vm755 ninja /usr/bin/
install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
install -vDm644 misc/zsh-completion  /usr/share/zsh/site-functions/_ninja
cd /sources
rm -rf ninja-1.13.2
STEP_END

# 8.21 Pkgconf(ライブラリの場所を調べる)
step ch08-pkgconf << 'STEP_END'
cd /sources
rm -rf pkgconf-3.0.11
tar -xf pkgconf-3.0.11.tar.xz
cd pkgconf-3.0.11
tar -xf ../meson-1.12.0.tar.gz
mkdir build
cd    build
python3 ../meson-1.12.0/meson.py setup --prefix=/usr --buildtype=release ..
ninja
if [ "$RUN_TESTS" = 1 ]; then
  { ninja test 2>&1 | tee /sources/logs/pkgconf.log; T=${PIPESTATUS[0]}; }
fi
ninja install
mv /usr/share/doc/pkgconf{,-3.0.5}
ln -sfv pkgconf   /usr/bin/pkg-config
ln -sfv pkgconf.1 /usr/share/man/man1/pkg-config.1
cd /sources
rm -rf pkgconf-3.0.11
echo "=== OK: Pkgconf (test=$T) ==="
STEP_END

# ① ビルドとテスト
step ch08-binutils-build << 'STEP_END'
cd /sources
rm -rf binutils-2.47
tar -xf binutils-2.47.tar.xz
cd binutils-2.47
mkdir -v build
cd       build
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-ld=default \
             --enable-plugins    \
             --enable-shared     \
             --disable-werror    \
             --enable-64-bit-bfd \
             --enable-new-dtags  \
             --with-system-zlib  \
             --with-lib-path=/usr/lib \
             --enable-default-hash-style=gnu
make tooldir=/usr
if [ "$RUN_TESTS" = 1 ]; then
  { make -k check 2>&1 | tee /sources/logs/binutils.log; T=${PIPESTATUS[0]}; }
fi
echo "=== OK: Binutils build (test=$T) ==="
STEP_END

# ② インストール
step ch08-binutils << 'STEP_END'
cd /sources/binutils-2.47/build
make tooldir=/usr install
rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a \
        /usr/share/doc/gprofng/
cd /sources
rm -rf binutils-2.47
STEP_END

# 8.23 GMP(大きな数の計算)
step ch08-gmp << 'STEP_END'
cd /sources
rm -rf gmp-6.3.0
tar -xf gmp-6.3.0.tar.xz
cd gmp-6.3.0
sed -i '/long long t1;/,+1s/()/(...)/' configure
./configure --prefix=/usr    \
            --enable-cxx     \
            --disable-static \
            --docdir=/usr/share/doc/gmp-6.3.0
make
make html
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/gmp.log; T=${PIPESTATUS[0]}; }
fi
P=skipped
if [ "$RUN_TESTS" = 1 ]; then
  P=$(cat $(find -name "*.log") | grep -c ^PASS || true)
fi
make install
make install-html
cd /sources
rm -rf gmp-6.3.0
echo "=== OK: GMP (test=$T PASS=$P) ==="
STEP_END

# 8.24 MPFR(多倍長の小数計算)
step ch08-mpfr << 'STEP_END'
cd /sources
rm -rf mpfr-4.2.2
tar -xf mpfr-4.2.2.tar.xz
cd mpfr-4.2.2
./configure --prefix=/usr        \
            --disable-static     \
            --enable-thread-safe \
            --docdir=/usr/share/doc/mpfr-4.2.2
make
make html
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/mpfr.log; T=${PIPESTATUS[0]}; }
fi
make install
make install-html
cd /sources
rm -rf mpfr-4.2.2
echo "=== OK: MPFR (test=$T) ==="
STEP_END

# 8.25 MPC(複素数の計算)
step ch08-mpc << 'STEP_END'
cd /sources
rm -rf mpc-1.4.1
tar -xf mpc-1.4.1.tar.xz
cd mpc-1.4.1
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpc-1.4.1
make
make html
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/mpc.log; T=${PIPESTATUS[0]}; }
fi
make install
make install-html
cd /sources
rm -rf mpc-1.4.1
echo "=== OK: MPC (test=$T) ==="
STEP_END

# 8.26 Attr(拡張属性)
step ch08-attr << 'STEP_END'
cd /sources
rm -rf attr-2.6.0
tar -xf attr-2.6.0.tar.gz
cd attr-2.6.0
./configure --prefix=/usr     \
            --disable-static  \
            --sysconfdir=/etc \
            --docdir=/usr/share/doc/attr-2.6.0
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/attr.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf attr-2.6.0
echo "=== OK: Attr (test=$T) ==="
STEP_END

# 8.27 Acl(きめ細かいアクセス権)
step ch08-acl << 'STEP_END'
cd /sources
rm -rf acl-2.4.0
tar -xf acl-2.4.0.tar.xz
cd acl-2.4.0
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/acl-2.4.0
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/acl.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf acl-2.4.0
echo "=== OK: Acl (test=$T) ==="
STEP_END

# 8.28 Libcap(root の権限を分割する仕組み)
step ch08-libcap << 'STEP_END'
cd /sources
rm -rf libcap-2.78
tar -xf libcap-2.78.tar.xz
cd libcap-2.78
sed -i '/install -m.*STA/d' libcap/Makefile
make prefix=/usr lib=lib
if [ "$RUN_TESTS" = 1 ]; then
  { make test 2>&1 | tee /sources/logs/libcap.log; T=${PIPESTATUS[0]}; }
fi
make prefix=/usr lib=lib install
cd /sources
rm -rf libcap-2.78
echo "=== OK: Libcap (test=$T) ==="
STEP_END

# 8.29 Libxcrypt(パスワードの暗号化)
step ch08-libxcrypt << 'STEP_END'
cd /sources
rm -rf libxcrypt-4.5.2
tar -xf libxcrypt-4.5.2.tar.xz
cd libxcrypt-4.5.2
sed -i '/strchr/s/const//' lib/crypt-{sm3,gost}-yescrypt.c
./configure --prefix=/usr                \
            --enable-hashes=strong,glibc \
            --enable-obsolete-api=no     \
            --disable-static             \
            --disable-failure-tokens
make
if [ "$RUN_TESTS" = 1 ]; then
  { make check 2>&1 | tee /sources/logs/libxcrypt.log; T=${PIPESTATUS[0]}; }
fi
make install
cd /sources
rm -rf libxcrypt-4.5.2
echo "=== OK: Libxcrypt (test=$T) ==="
STEP_END

# 8.30 Shadow(ユーザーとパスワードの管理)
step ch08-shadow << 'STEP_END'
cd /sources
rm -rf shadow-4.20.4
tar -xf shadow-4.20.4.tar.xz
cd shadow-4.20.4
find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
sed -e 's:#ENCRYPT_METHOD SHA512:ENCRYPT_METHOD YESCRYPT:' \
    -e 's:/var/spool/mail:/var/mail:'                      \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                     \
    -i etc/login.defs
touch /usr/bin/passwd
./configure --sysconfdir=/etc   \
            --disable-static    \
            --with-{b,yes}crypt \
            --without-libbsd    \
            --disable-logind    \
            --with-group-name-max-length=32
make
make exec_prefix=/usr install
make -C man install-man
pwconv
grpconv
mkdir -p /etc/default
useradd -D --gid 999
touch /etc/sub{u,g}id
cd /sources
rm -rf shadow-4.20.4
STEP_END

# 8.31 Gawk(テキスト処理)
step ch08-gawk << 'STEP_END'
cd /sources
rm -rf gawk-5.4.1
tar -xf gawk-5.4.1.tar.xz
cd gawk-5.4.1
sed -i 's/extras//' Makefile.in
./configure --prefix=/usr
make
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/gawk.log; T=${PIPESTATUS[0]}; }
fi
rm -f /usr/bin/gawk-5.4.1
make install
ln -sfv gawk.1 /usr/share/man/man1/awk.1
install -vDm644 doc/{awkforai.txt,*.{eps,pdf,jpg}} -t /usr/share/doc/gawk-5.4.1
cd /sources
rm -rf gawk-5.4.1
echo "=== OK: Gawk (test=$T) ==="
STEP_END

# ① ビルドとテスト
step ch08-gcc-build << 'STEP_END'
cd /sources
rm -rf gcc-16.2.0
tar -xf gcc-16.2.0.tar.xz
cd gcc-16.2.0
case $(uname -m) in
  x86_64)
    sed -e '/m64=/s/lib64/lib/' \
        -i.orig gcc/config/i386/t-linux64
  ;;
esac
mkdir -v build
cd       build
../configure --prefix=/usr            \
             LD=ld                    \
             --enable-languages=c,c++ \
             --enable-default-pie     \
             --enable-default-ssp     \
             --enable-host-pie        \
             --enable-targets=all     \
             --disable-multilib       \
             --disable-bootstrap      \
             --disable-fixincludes    \
             --with-system-zlib
make
ulimit -s -H unlimited
chown -R tester .
if [ "$RUN_TESTS" = 1 ]; then
  { su tester -c "PATH=$PATH make -k check" 2>&1 | tee /sources/logs/gcc.log; T=${PIPESTATUS[0]}; }
fi
echo "=== OK: GCC build (test=$T) ==="
STEP_END

# ② インストール
step ch08-gcc-install << 'STEP_END'
cd /sources/gcc-16.2.0/build
make install
chown -v -R root:root $(gcc -print-file-name=include){,-fixed}
ln -sfvr /usr/bin/cpp /usr/lib
ln -sfv gcc.1 /usr/share/man/man1/cc.1
ln -sfvr $(gcc -print-prog-name=liblto_plugin.so) /usr/lib/bfd-plugins/
STEP_END

# ③ 正しく動くかの確認
step ch08-gcc << 'STEP_END'
cd /sources/gcc-16.2.0/build
# 動作確認(本の 8.29 の最後)。目で見る代わりに、合わなければ止まるようにした。
echo 'int main(){}' | cc -x c - -v -Wl,--verbose &> dummy.log
readelf -l a.out > readelf.log
grep -q 'Requesting program interpreter: /lib64/ld-linux-x86-64.so.2' readelf.log
grep -q 'attempt to open /usr/lib/libc.so.6 succeeded' dummy.log
rm -v a.out dummy.log readelf.log
mkdir -pv /usr/share/gdb/auto-load/usr/lib
mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
cd /sources
rm -rf gcc-16.2.0
STEP_END

echo "=== ALL OK: base system part 1 (chapter 8) ==="
