# 8章(後半): 基本システムを作る 8.33〜8.85

[前半](ch08-commands-1.md)の続きです。

出典: [LFS 13.1-systemd 8章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter08/introduction.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter08/introduction.html))。コマンドは本の内容(MIT ライセンス)をもとに、展開と片付け、テスト結果の記録を足したものです。

## 始める前に

Windows のターミナルから chroot に入ります([wsl2.md](wsl2.md))。

```powershell
wsl -d Debian -u root
```

```bash
lfs-chroot
```

## 使い方

- 枠を1つずつ、丸ごと貼る。順番は変えない
- 最後に `=== OK: 名前 ===` が出れば成功
- `test=0` 以外でも、次へ進んでかまわない。記録は `/sources/logs/` に残るので、後でまとめて確認する
- `OK` が出ずに止まったら、最初の `error` を確認する(`warning` は無視してよい)

## 本と変えているところ

| 箇所 | 変更 | 理由 |
| --- | --- | --- |
| 8.46 Perl、8.48 Automake、8.49 OpenSSL | テストの並列数を 8 に固定 | WSL2 は CPU が 20 個見えるが、ほかの章と同じ並列数にそろえる |
| 8.51 Libffi | `--with-gcc-arch=native` を `--without-gcc-arch` に | ビルドする環境(WSL2)と起動する環境(VM)が違う。本もこの場合の指定として案内している |
| 8.64 Groff | 用紙サイズを `A4` に | 日本の用紙サイズ |
| 8.65 GRUB | BIOS 用だけを作る | 起動確認に使う VM が BIOS のため |
| 任意の手順 | 古いプログラム向けの作り直し、TeX 用の部品などは省略 | このシステムでは使わない |

## 8.33 Ncurses(文字画面のライブラリ)

```bash
cd /sources &&
rm -rf ncurses-6.6 &&
tar -xf ncurses-6.6.tar.gz &&
cd ncurses-6.6 &&
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --with-shared           \
            --without-debug         \
            --without-normal        \
            --with-cxx-shared       \
            --enable-pc-files       \
            --with-pkg-config-libdir=/usr/lib/pkgconfig &&
make &&
make DESTDIR=$PWD/dest install &&
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i dest/usr/include/curses.h &&
cp --remove-destination -av dest/* / &&
for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
done &&
ln -sfv libncursesw.so /usr/lib/libcurses.so &&
cp -v -R doc -T /usr/share/doc/ncurses-6.6 &&
cd /sources &&
rm -rf ncurses-6.6 &&
echo "=== OK: Ncurses ==="
```

## 8.34 Sed(文字列の置き換え)

```bash
cd /sources &&
rm -rf sed-4.10 &&
tar -xf sed-4.10.tar.xz &&
cd sed-4.10 &&
./configure --prefix=/usr &&
make &&
make html &&
chown -R tester . &&
{ su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/sed.log; T=${PIPESTATUS[0]}; } &&
make install &&
install -vDm644 doc/sed.html -t /usr/share/doc/sed-4.10 &&
cd /sources &&
rm -rf sed-4.10 &&
echo "=== OK: Sed (test=$T) ==="
```

## 8.35 Psmisc(プロセスを調べる道具)

```bash
cd /sources &&
rm -rf psmisc-23.7 &&
tar -xf psmisc-23.7.tar.xz &&
cd psmisc-23.7 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/psmisc.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf psmisc-23.7 &&
echo "=== OK: Psmisc (test=$T) ==="
```

## 8.36 Gettext(メッセージの翻訳)

```bash
cd /sources &&
rm -rf gettext-1.0 &&
tar -xf gettext-1.0.tar.xz &&
cd gettext-1.0 &&
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/gettext-1.0 &&
make &&
{ make check 2>&1 | tee /sources/logs/gettext.log; T=${PIPESTATUS[0]}; } &&
make install &&
chmod -v 0755 /usr/lib/preloadable_libintl.so &&
cd /sources &&
rm -rf gettext-1.0 &&
echo "=== OK: Gettext (test=$T) ==="
```

## 8.37 Bison(構文解析器を作る道具)

```bash
cd /sources &&
rm -rf bison-3.8.2 &&
tar -xf bison-3.8.2.tar.xz &&
cd bison-3.8.2 &&
./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2 &&
make &&
{ make check 2>&1 | tee /sources/logs/bison.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf bison-3.8.2 &&
echo "=== OK: Bison (test=$T) ==="
```

## 8.38 Grep(文字列の検索)

```bash
cd /sources &&
rm -rf grep-3.12 &&
tar -xf grep-3.12.tar.xz &&
cd grep-3.12 &&
sed -i "s/echo/#echo/" src/egrep.sh &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/grep.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf grep-3.12 &&
echo "=== OK: Grep (test=$T) ==="
```

## 8.39 Bash(シェル)

```bash
cd /sources &&
rm -rf bash-5.3 &&
tar -xf bash-5.3.tar.gz &&
cd bash-5.3 &&
./configure --prefix=/usr             \
            --without-bash-malloc     \
            --with-installed-readline \
            --docdir=/usr/share/doc/bash-5.3 &&
make &&
chown -R tester . &&
{ LC_ALL=C.UTF-8 su -s /usr/bin/expect tester << "EOF" 2>&1 | tee /sources/logs/bash.log
set timeout -1
spawn make tests
expect eof
lassign [wait] _ _ _ value
exit $value
EOF
T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf bash-5.3 &&
echo "=== OK: Bash (test=$T) ==="
```

`OK` が出たら、新しく作った Bash に切り替えます。画面はほとんど変わりません。

```bash
exec /usr/bin/bash --login
```

## 8.40 Libtool(ライブラリ作りの補助)

```bash
cd /sources &&
rm -rf libtool-2.6.2 &&
tar -xf libtool-2.6.2.tar.xz &&
cd libtool-2.6.2 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/libtool.log; T=${PIPESTATUS[0]}; } &&
make install &&
rm -fv /usr/lib/libltdl.a &&
cd /sources &&
rm -rf libtool-2.6.2 &&
echo "=== OK: Libtool (test=$T) ==="
```

## 8.41 GDBM(簡単なデータベース)

```bash
cd /sources &&
rm -rf gdbm-1.26 &&
tar -xf gdbm-1.26.tar.gz &&
cd gdbm-1.26 &&
./configure --prefix=/usr    \
            --disable-static \
            --enable-libgdbm-compat &&
make &&
{ make check 2>&1 | tee /sources/logs/gdbm.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf gdbm-1.26 &&
echo "=== OK: GDBM (test=$T) ==="
```

## 8.42 Gperf(ハッシュ関数を作る道具)

```bash
cd /sources &&
rm -rf gperf-3.3 &&
tar -xf gperf-3.3.tar.gz &&
cd gperf-3.3 &&
./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3 &&
make &&
{ make check 2>&1 | tee /sources/logs/gperf.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf gperf-3.3 &&
echo "=== OK: Gperf (test=$T) ==="
```

## 8.43 Expat(XML の読み取り)

```bash
cd /sources &&
rm -rf expat-2.8.3 &&
tar -xf expat-2.8.3.tar.xz &&
cd expat-2.8.3 &&
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/expat-2.8.3 &&
make &&
{ make check 2>&1 | tee /sources/logs/expat.log; T=${PIPESTATUS[0]}; } &&
make install &&
install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.8.3 &&
cd /sources &&
rm -rf expat-2.8.3 &&
echo "=== OK: Expat (test=$T) ==="
```

## 8.44 Inetutils(基本のネットワークコマンド)

```bash
cd /sources &&
rm -rf inetutils-2.8 &&
tar -xf inetutils-2.8.tar.gz &&
cd inetutils-2.8 &&
sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c &&
./configure --prefix=/usr        \
            --bindir=/usr/bin    \
            --localstatedir=/var \
            --disable-logger     \
            --disable-whois      \
            --disable-rcp        \
            --disable-rexec      \
            --disable-rlogin     \
            --disable-rsh        \
            --disable-servers &&
make &&
{ make check 2>&1 | tee /sources/logs/inetutils.log; T=${PIPESTATUS[0]}; } &&
make install &&
mv -v /usr/{,s}bin/ifconfig &&
cd /sources &&
rm -rf inetutils-2.8 &&
echo "=== OK: Inetutils (test=$T) ==="
```

## 8.45 Less(ファイルを1画面ずつ読む)

```bash
cd /sources &&
rm -rf less-704 &&
tar -xf less-704.tar.gz &&
cd less-704 &&
./configure --prefix=/usr --sysconfdir=/etc &&
make &&
{ make check 2>&1 | tee /sources/logs/less.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf less-704 &&
echo "=== OK: Less (test=$T) ==="
```

## 8.46 Perl(プログラミング言語)

テストに少し時間がかかります。

```bash
cd /sources &&
rm -rf perl-5.44.0 &&
tar -xf perl-5.44.0.tar.xz &&
cd perl-5.44.0 &&
export BUILD_ZLIB=False &&
export BUILD_BZIP2=0 &&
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
             -D usethreads &&
make &&
{ TEST_JOBS=8 make test_harness 2>&1 | tee /sources/logs/perl.log; T=${PIPESTATUS[0]}; } &&
make install &&
unset BUILD_ZLIB BUILD_BZIP2 &&
cd /sources &&
rm -rf perl-5.44.0 &&
echo "=== OK: Perl (test=$T) ==="
```

## 8.47 Autoconf(configure を作る道具)

```bash
cd /sources &&
rm -rf autoconf-2.73 &&
tar -xf autoconf-2.73.tar.xz &&
cd autoconf-2.73 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/autoconf.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf autoconf-2.73 &&
echo "=== OK: Autoconf (test=$T) ==="
```

## 8.48 Automake(Makefile を作る道具)

```bash
cd /sources &&
rm -rf automake-1.18.1 &&
tar -xf automake-1.18.1.tar.xz &&
cd automake-1.18.1 &&
./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1 &&
make &&
{ make -j8 check 2>&1 | tee /sources/logs/automake.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf automake-1.18.1 &&
echo "=== OK: Automake (test=$T) ==="
```

## 8.49 OpenSSL(暗号ライブラリ)

`30-test_afalg.t` の失敗は、使っているカーネルの設定によるもので、無視できます。

```bash
cd /sources &&
rm -rf openssl-4.0.1 &&
tar -xf openssl-4.0.1.tar.gz &&
cd openssl-4.0.1 &&
./config --prefix=/usr         \
         --openssldir=/etc/ssl \
         --libdir=lib          \
         shared                \
         zlib-dynamic &&
make &&
{ HARNESS_JOBS=8 make test 2>&1 | tee /sources/logs/openssl.log; T=${PIPESTATUS[0]}; } &&
make INSTALL_LIBS= MANSUFFIX=ssl install &&
mv -v /usr/share/doc/openssl /usr/share/doc/openssl-4.0.1 &&
cp -vfr doc/* /usr/share/doc/openssl-4.0.1 &&
cd /sources &&
rm -rf openssl-4.0.1 &&
echo "=== OK: OpenSSL (test=$T) ==="
```

## 8.50 Libelf(実行ファイル形式を扱うライブラリ)

```bash
cd /sources &&
rm -rf elfutils-0.195 &&
tar -xf elfutils-0.195.tar.bz2 &&
cd elfutils-0.195 &&
./configure --prefix=/usr        \
            --disable-debuginfod \
            --enable-libdebuginfod=dummy &&
make -C lib &&
make -C libelf &&
{ make -k check 2>&1 | tee /sources/logs/libelf.log; T=${PIPESTATUS[0]}; } &&
make -C libelf install &&
install -vm644 config/libelf.pc /usr/lib/pkgconfig &&
rm /usr/lib/libelf.a &&
cd /sources &&
rm -rf elfutils-0.195 &&
echo "=== OK: Libelf (test=$T) ==="
```

## 8.51 Libffi(ほかの言語の関数を呼ぶ仕組み)

```bash
cd /sources &&
rm -rf libffi-3.8.0 &&
tar -xf libffi-3.8.0.tar.gz &&
cd libffi-3.8.0 &&
./configure --prefix=/usr    \
            --disable-static \
            --without-gcc-arch &&
make &&
{ make check 2>&1 | tee /sources/logs/libffi.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf libffi-3.8.0 &&
echo "=== OK: Libffi (test=$T) ==="
```

## 8.52 Sqlite(データベース)

テストはありません。

```bash
cd /sources &&
rm -rf sqlite-autoconf-3530400 &&
tar -xf sqlite-autoconf-3530400.tar.gz &&
cd sqlite-autoconf-3530400 &&
python3 -m zipfile -e ../sqlite-doc-3530400.zip . &&
./configure --prefix=/usr     \
            --disable-static  \
            --enable-fts{4,5} \
            CPPFLAGS="-D SQLITE_ENABLE_COLUMN_METADATA=1 \
                      -D SQLITE_ENABLE_UNLOCK_NOTIFY=1   \
                      -D SQLITE_ENABLE_DBSTAT_VTAB=1     \
                      -D SQLITE_SECURE_DELETE=1" &&
make LDFLAGS.rpath="" &&
make install &&
cp -v -R sqlite-doc-3530400 -T /usr/share/doc/sqlite-3.53.4 &&
cd /sources &&
rm -rf sqlite-autoconf-3530400 &&
echo "=== OK: Sqlite ==="
```

## 8.53 mpdecimal(10進数の計算)

```bash
cd /sources &&
rm -rf mpdecimal-4.0.1 &&
tar -xf mpdecimal-4.0.1.tar.gz &&
cd mpdecimal-4.0.1 &&
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpdecimal-4.0.1 &&
make &&
{ make check_local 2>&1 | tee /sources/logs/mpdecimal.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf mpdecimal-4.0.1 &&
echo "=== OK: mpdecimal (test=$T) ==="
```

## 8.54 Python(プログラミング言語)

ビルドとテストに時間がかかります。`test_urllib2` と `test_urllibnet` の失敗は、名前解決を設定していないためで、本に載っています。

```bash
cd /sources &&
rm -rf Python-3.14.7 &&
tar -xf Python-3.14.7.tar.xz &&
cd Python-3.14.7 &&
patch -Np1 -i ../Python-3.14.7-openssl_4-1.patch &&
./configure --prefix=/usr          \
            --enable-shared        \
            --with-system-expat    \
            --enable-optimizations \
            --without-static-libpython &&
make &&
{ make test TESTOPTS="--timeout 120" 2>&1 | tee /sources/logs/python.log; T=${PIPESTATUS[0]}; } &&
make install &&
cat > /etc/pip.conf << EOF &&
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
install -v -dm755 /usr/share/doc/python-3.14.7/html &&
tar --strip-components=1  \
    --no-same-owner       \
    --no-same-permissions \
    -C /usr/share/doc/python-3.14.7/html \
    -xvf ../python-3.14.7-docs-html.tar.bz2 &&
cd /sources &&
rm -rf Python-3.14.7 &&
echo "=== OK: Python (test=$T) ==="
```

## 8.55 Flit-Core 〜 8.59 Meson(Python のパッケージ作りの道具)

```bash
cd /sources &&
rm -rf flit_core-4.0.2 &&
tar -xf flit_core-4.0.2.tar.gz &&
cd flit_core-4.0.2 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist flit_core &&
cd /sources &&
rm -rf flit_core-4.0.2 &&
echo "=== OK: Flit-Core ==="
```

```bash
cd /sources &&
rm -rf packaging-26.3 &&
tar -xf packaging-26.3.tar.gz &&
cd packaging-26.3 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist packaging &&
cd /sources &&
rm -rf packaging-26.3 &&
echo "=== OK: Packaging ==="
```

```bash
cd /sources &&
rm -rf wheel-0.48.0 &&
tar -xf wheel-0.48.0.tar.gz &&
cd wheel-0.48.0 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist wheel &&
cd /sources &&
rm -rf wheel-0.48.0 &&
echo "=== OK: Wheel ==="
```

```bash
cd /sources &&
rm -rf setuptools-84.0.0 &&
tar -xf setuptools-84.0.0.tar.gz &&
cd setuptools-84.0.0 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist setuptools &&
cd /sources &&
rm -rf setuptools-84.0.0 &&
echo "=== OK: Setuptools ==="
```

```bash
cd /sources &&
rm -rf meson-1.12.0 &&
tar -xf meson-1.12.0.tar.gz &&
cd meson-1.12.0 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist meson &&
install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson &&
install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson &&
cd /sources &&
rm -rf meson-1.12.0 &&
echo "=== OK: Meson ==="
```

## 8.60 Kmod(カーネルモジュールの操作)

テストは、LFS の範囲外のファイルが必要なので実行しません。

```bash
cd /sources &&
rm -rf kmod-34.2 &&
tar -xf kmod-34.2.tar.xz &&
cd kmod-34.2 &&
mkdir -p build &&
cd build &&
meson setup --prefix=/usr ..    \
            --buildtype=release \
            -D manpages=false &&
ninja &&
ninja install &&
cd /sources &&
rm -rf kmod-34.2 &&
echo "=== OK: Kmod ==="
```

## 8.61 Coreutils(ls や cp などの基本コマンド)

テストは2回(root 向けと一般ユーザー向け)あります。

```bash
cd /sources &&
rm -rf coreutils-9.11 &&
tar -xf coreutils-9.11.tar.xz &&
cd coreutils-9.11 &&
patch -Np1 -i ../coreutils-9.11-i18n-1.patch &&
autoreconf -fv &&
automake -af &&
FORCE_UNSAFE_CONFIGURE=1 ./configure \
            --prefix=/usr &&
make &&
{ make NON_ROOT_USERNAME=tester check-root 2>&1 | tee /sources/logs/coreutils-root.log; T1=${PIPESTATUS[0]}; } &&
{ getent group dummy > /dev/null || groupadd -g 102 dummy -U tester; } &&
chown -R tester . &&
{ su tester -c "PATH=$PATH make -k RUN_EXPENSIVE_TESTS=yes check" < /dev/null 2>&1 | tee /sources/logs/coreutils.log; T=${PIPESTATUS[0]}; } &&
groupdel dummy &&
make install &&
mv -v /usr/bin/chroot /usr/sbin &&
mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8 &&
sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8 &&
cd /sources &&
rm -rf coreutils-9.11 &&
echo "=== OK: Coreutils (test=$T1,$T) ==="
```

## 8.62 Diffutils(ファイルの違いを調べる)

```bash
cd /sources &&
rm -rf diffutils-3.12 &&
tar -xf diffutils-3.12.tar.xz &&
cd diffutils-3.12 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/diffutils.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf diffutils-3.12 &&
echo "=== OK: Diffutils (test=$T) ==="
```

## 8.63 Findutils(ファイルを探す)

`test-regex-el` の失敗は本に載っています。

```bash
cd /sources &&
rm -rf findutils-4.11.0 &&
tar -xf findutils-4.11.0.tar.xz &&
cd findutils-4.11.0 &&
./configure --prefix=/usr --localstatedir=/var/lib/locate &&
make &&
chown -R tester . &&
{ su tester -c "PATH=$PATH make check -k" 2>&1 | tee /sources/logs/findutils.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf findutils-4.11.0 &&
echo "=== OK: Findutils (test=$T) ==="
```

## 8.64 Groff(文書の整形)

`neqn-smoke-test.sh` の失敗は本に載っています。

```bash
cd /sources &&
rm -rf groff-1.24.1 &&
tar -xf groff-1.24.1.tar.gz &&
cd groff-1.24.1 &&
PAGE=A4 ./configure --prefix=/usr &&
make -j1 &&
{ make check 2>&1 | tee /sources/logs/groff.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf groff-1.24.1 &&
echo "=== OK: Groff (test=$T) ==="
```

## 8.65 GRUB(ブートローダー)

ここではプログラムを入れるだけです。起動の設定は10章で行います。テストは本が非推奨としているので実行しません。

```bash
cd /sources &&
rm -rf grub-2.14 &&
tar -xf grub-2.14.tar.xz &&
cd grub-2.14 &&
unset {C,CPP,CXX,LD}FLAGS &&
sed 's/--image-base/--nonexist-linker-option/' -i configure &&
./configure --prefix=/usr     \
            --sysconfdir=/etc \
            --disable-efiemu  \
            --disable-werror &&
make &&
make install &&
cd /sources &&
rm -rf grub-2.14 &&
echo "=== OK: GRUB ==="
```

## 8.66 Gzip(圧縮)

```bash
cd /sources &&
rm -rf gzip-1.14 &&
tar -xf gzip-1.14.tar.xz &&
cd gzip-1.14 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/gzip.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf gzip-1.14 &&
echo "=== OK: Gzip (test=$T) ==="
```

## 8.67 IPRoute2(ネットワークの設定)

テストはありません。

```bash
cd /sources &&
rm -rf iproute2-7.1.0 &&
tar -xf iproute2-7.1.0.tar.xz &&
cd iproute2-7.1.0 &&
sed -i /ARPD/d Makefile &&
rm -fv man/man8/arpd.8 &&
make NETNS_RUN_DIR=/run/netns &&
make SBINDIR=/usr/sbin install &&
install -vDm644 COPYING README* -t /usr/share/doc/iproute2-7.1.0 &&
cd /sources &&
rm -rf iproute2-7.1.0 &&
echo "=== OK: IPRoute2 ==="
```

## 8.68 Kbd(キーボードと画面の文字)

```bash
cd /sources &&
rm -rf kbd-2.10.0 &&
tar -xf kbd-2.10.0.tar.xz &&
cd kbd-2.10.0 &&
patch -Np1 -i ../kbd-2.10.0-backspace-1.patch &&
sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure &&
sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in &&
./configure --prefix=/usr --disable-vlock &&
make &&
{ make check 2>&1 | tee /sources/logs/kbd.log; T=${PIPESTATUS[0]}; } &&
make install &&
cp -R -v docs/doc -T /usr/share/doc/kbd-2.10.0 &&
cd /sources &&
rm -rf kbd-2.10.0 &&
echo "=== OK: Kbd (test=$T) ==="
```

## 8.69 Libpipeline(プログラムをつなぐライブラリ)

テストは実行できません。

```bash
cd /sources &&
rm -rf libpipeline-1.5.8 &&
tar -xf libpipeline-1.5.8.tar.gz &&
cd libpipeline-1.5.8 &&
./configure --prefix=/usr &&
make &&
make install &&
cd /sources &&
rm -rf libpipeline-1.5.8 &&
echo "=== OK: Libpipeline ==="
```

## 8.70 Make(ビルドの実行役)

```bash
cd /sources &&
rm -rf make-4.4.1 &&
tar -xf make-4.4.1.tar.gz &&
cd make-4.4.1 &&
./configure --prefix=/usr &&
make &&
chown -R tester . &&
{ su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/make.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf make-4.4.1 &&
echo "=== OK: Make (test=$T) ==="
```

## 8.71 Patch(差分の適用)

```bash
cd /sources &&
rm -rf patch-2.8 &&
tar -xf patch-2.8.tar.xz &&
cd patch-2.8 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/patch.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf patch-2.8 &&
echo "=== OK: Patch (test=$T) ==="
```

## 8.72 Tar(アーカイブ)

`capabilities: binary store/restore` の失敗は本に載っています。

```bash
cd /sources &&
rm -rf tar-1.35 &&
tar -xf tar-1.35.tar.xz &&
cd tar-1.35 &&
patch -Np1 -i ../tar-1.35-acl_fix-1.patch &&
FORCE_UNSAFE_CONFIGURE=1  \
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/tar.log; T=${PIPESTATUS[0]}; } &&
make install &&
make -C doc install-html docdir=/usr/share/doc/tar-1.35 &&
cd /sources &&
rm -rf tar-1.35 &&
echo "=== OK: Tar (test=$T) ==="
```

## 8.73 Texinfo(info 形式の文書)

```bash
cd /sources &&
rm -rf texinfo-7.3 &&
tar -xf texinfo-7.3.tar.xz &&
cd texinfo-7.3 &&
./configure --prefix=/usr &&
make &&
{ make check 2>&1 | tee /sources/logs/texinfo.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf texinfo-7.3 &&
echo "=== OK: Texinfo (test=$T) ==="
```

## 8.74 Vim(テキストエディタ)

テストの出力は画面が乱れるので、ファイルにだけ書きます。**しばらく何も表示されませんが、そのまま待ってください。**

**ターミナルの高さを24行以上(幅は80文字以上)にしてから実行してください。** 小さいと、テストが1件も実行されずに終わります。テストをやり直す場合は、インストール後にできた `/etc/vimrc` が邪魔をして `Test_exrc` で止まるので注意してください。

```bash
cd /sources &&
rm -rf vim-9.2.1025 &&
tar -xf vim-9.2.1025.tar.gz &&
cd vim-9.2.1025 &&
echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h &&
./configure --prefix=/usr &&
make &&
chown -R tester . &&
sed '/test_plugin_glvs/d' -i src/testdir/Make_all.mak &&
{ su tester -c "TERM=xterm-256color LANG=en_US.UTF-8 make -j1 test" &> /sources/logs/vim.log; T=$?; } &&
make install &&
ln -sfv vim /usr/bin/vi &&
for L in  /usr/share/man/{,*/}man1/vim.1; do
    ln -sfv vim.1 $(dirname $L)/vi.1
done &&
ln -sfnv ../vim/vim92/doc /usr/share/doc/vim-9.2.1025 &&
cat > /etc/vimrc << "EOF" &&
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
cd /sources &&
rm -rf vim-9.2.1025 &&
echo "=== OK: Vim (test=$T) ==="
```

## 8.75 MarkupSafe、8.76 Jinja2(systemd のビルドに使う Python の部品)

```bash
cd /sources &&
rm -rf markupsafe-3.0.3 &&
tar -xf markupsafe-3.0.3.tar.gz &&
cd markupsafe-3.0.3 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist Markupsafe &&
cd /sources &&
rm -rf markupsafe-3.0.3 &&
echo "=== OK: MarkupSafe ==="
```

```bash
cd /sources &&
rm -rf jinja2-3.1.6 &&
tar -xf jinja2-3.1.6.tar.gz &&
cd jinja2-3.1.6 &&
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD &&
pip3 install --no-index --find-links dist Jinja2 &&
cd /sources &&
rm -rf jinja2-3.1.6 &&
echo "=== OK: Jinja2 ==="
```

## 8.77 Systemd(システムの起動と管理)

chroot の中では `test-namespace`、`test-chase`、`test-systemd-tmpfiles` が失敗します。カーネルの設定によって、ほかのテストが失敗することもあります。

```bash
cd /sources &&
rm -rf systemd-261.2 &&
tar -xf systemd-261.2.tar.gz &&
cd systemd-261.2 &&
sed -e 's/GROUP="render"/GROUP="video"/' \
    -e 's/GROUP="sgx", //'               \
    -i rules.d/50-udev-default.rules.in &&
mkdir -p build &&
cd build &&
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
      -D docdir=/usr/share/doc/systemd-261.2 &&
ninja &&
echo 'NAME="Linux From Scratch"' > /etc/os-release &&
{ unshare -m ninja test 2>&1 | tee /sources/logs/systemd.log; T=${PIPESTATUS[0]}; } &&
ninja install &&
tar -xf ../../systemd-man-pages-261.2.tar.xz \
    --no-same-owner --strip-components=1     \
    -C /usr/share/man &&
systemd-machine-id-setup &&
systemctl preset-all &&
cd /sources &&
rm -rf systemd-261.2 &&
echo "=== OK: Systemd (test=$T) ==="
```

## 8.78 D-Bus(プログラム同士の連絡役)

```bash
cd /sources &&
rm -rf dbus-1.16.2 &&
tar -xf dbus-1.16.2.tar.xz &&
cd dbus-1.16.2 &&
mkdir -p build &&
cd build &&
meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback .. &&
ninja &&
{ ninja test 2>&1 | tee /sources/logs/dbus.log; T=${PIPESTATUS[0]}; } &&
ninja install &&
ln -sfv /etc/machine-id /var/lib/dbus &&
cd /sources &&
rm -rf dbus-1.16.2 &&
echo "=== OK: D-Bus (test=$T) ==="
```

## 8.79 Man-DB(man コマンド)

```bash
cd /sources &&
rm -rf man-db-2.13.1 &&
tar -xf man-db-2.13.1.tar.xz &&
cd man-db-2.13.1 &&
./configure --prefix=/usr                         \
            --docdir=/usr/share/doc/man-db-2.13.1 \
            --sysconfdir=/etc                     \
            --disable-setuid                      \
            --enable-cache-owner=bin              \
            --with-browser=/usr/bin/lynx          \
            --with-vgrind=/usr/bin/vgrind         \
            --with-grap=/usr/bin/grap &&
make &&
{ make check 2>&1 | tee /sources/logs/man-db.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf man-db-2.13.1 &&
echo "=== OK: Man-DB (test=$T) ==="
```

## 8.80 Procps-ng(ps や top)

```bash
cd /sources &&
rm -rf procps-ng-4.0.7 &&
tar -xf procps-ng-4.0.7.tar.xz &&
cd procps-ng-4.0.7 &&
./configure --prefix=/usr                           \
            --docdir=/usr/share/doc/procps-ng-4.0.7 \
            --disable-static                        \
            --disable-kill                          \
            --enable-watch8bit                      \
            --with-systemd &&
make &&
chown -R tester . &&
{ su tester -c "PATH=$PATH make check" 2>&1 | tee /sources/logs/procps-ng.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf procps-ng-4.0.7 &&
echo "=== OK: Procps-ng (test=$T) ==="
```

## 8.81 Util-linux(ディスクや端末の道具)

テストは必ず一般ユーザー(`tester`)で実行します。root で実行するとシステムを壊すおそれがあります。

```bash
cd /sources &&
rm -rf util-linux-2.42.2 &&
tar -xf util-linux-2.42.2.tar.xz &&
cd util-linux-2.42.2 &&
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
            --docdir=/usr/share/doc/util-linux-2.42.2 &&
make &&
touch /etc/fstab &&
chown -R tester . &&
{ su tester -c "make -k check" 2>&1 | tee /sources/logs/util-linux.log; T=${PIPESTATUS[0]}; } &&
make install &&
cd /sources &&
rm -rf util-linux-2.42.2 &&
echo "=== OK: Util-linux (test=$T) ==="
```

## 8.82 E2fsprogs(ext4 ファイルシステムの道具)

`m_assume_storage_prezeroed` の失敗は本に載っています。

```bash
cd /sources &&
rm -rf e2fsprogs-1.47.4 &&
tar -xf e2fsprogs-1.47.4.tar.gz &&
cd e2fsprogs-1.47.4 &&
mkdir -v build &&
cd build &&
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-elf-shlibs \
             --disable-libblkid  \
             --disable-libuuid   \
             --disable-uuidd     \
             --disable-fsck &&
make &&
{ make check 2>&1 | tee /sources/logs/e2fsprogs.log; T=${PIPESTATUS[0]}; } &&
make install &&
rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a &&
gunzip -v /usr/share/info/libext2fs.info.gz &&
install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info &&
makeinfo -o      doc/com_err.info ../lib/et/com_err.texinfo &&
install -v -m644 doc/com_err.info /usr/share/info &&
install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info &&
cd /sources &&
rm -rf e2fsprogs-1.47.4 &&
echo "=== OK: E2fsprogs (test=$T) ==="
```

---

**ここで一度止まってください。** すべてのパッケージが入ったかと、テストの結果を確認し、次の作業の前に状態を保存します。

## 8.84 Stripping(デバッグ情報の削除、任意)

本では任意の節です。システムが約2GB小さくなりますが、**失敗するとシステムが使えなくなることがある**ので、保存した後に実行します。容量に困っていなければ、飛ばしてもかまいません。

`File format not recognized` という警告がたくさん出ますが、無視できます。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
save_usrlib="$(cd /usr/lib; ls ld-linux*[^g])
             libc.so.6
             libthread_db.so.1
             libquadmath.so.0.0.0
             libstdc++.so.6.0.36
             libitm.so.1.0.0
             libatomic.so.1.2.0"

cd /usr/lib

for LIB in $save_usrlib; do
    objcopy --only-keep-debug --compress-debug-sections=zstd $LIB $LIB.dbg
    cp $LIB /tmp/$LIB
    strip --strip-unneeded /tmp/$LIB
    objcopy --add-gnu-debuglink=$LIB.dbg /tmp/$LIB
    install -vm755 /tmp/$LIB /usr/lib
    rm /tmp/$LIB
done

online_usrbin="bash find strip"
online_usrlib="libbfd-2.47.20260726.so
               libsframe.so.3.0.0
               libhistory.so.8.3
               libncursesw.so.6.6
               libm.so.6
               libreadline.so.8.3
               libz.so.1.3.2
               libzstd.so.1.5.7
               $(cd /usr/lib; find libnss*.so* -type f)"

for BIN in $online_usrbin; do
    cp /usr/bin/$BIN /tmp/$BIN
    strip --strip-unneeded /tmp/$BIN
    install -vm755 /tmp/$BIN /usr/bin
    rm /tmp/$BIN
done

for LIB in $online_usrlib; do
    cp /usr/lib/$LIB /tmp/$LIB
    strip --strip-unneeded /tmp/$LIB
    install -vm755 /tmp/$LIB /usr/lib
    rm /tmp/$LIB
done

for i in $(find /usr/lib -type f -name \*.so* ! -name \*dbg) \
         $(find /usr/lib -type f -name \*.a)                 \
         $(find /usr/{bin,sbin,libexec} -type f); do
    case "$online_usrbin $online_usrlib $save_usrlib" in
        *$(basename $i)* )
            ;;
        * ) strip --strip-unneeded $i
            ;;
    esac
done

unset BIN LIB save_usrlib online_usrbin online_usrlib
echo "=== OK: Stripping ==="
else
  echo "chroot の外です"
fi
```

## 8.85 Cleaning Up(後片付け)

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
  rm -rf /tmp/{*,.*}
  find /usr/lib /usr/libexec -name \*.la -delete
  find /usr -depth -name $(uname -m)-lfs-linux-gnu\* | xargs rm -rf
  userdel -r tester
  echo "=== OK: Cleaning Up ==="
else
  echo "chroot の外です"
fi
```

`userdel` が `tester mail spool ... not found` と表示しても問題ありません。これで8章は終わりです。

## 考えてみること

- 8章で `tester` というユーザーを使ってテストしたのはなぜか
- Systemd を入れた後も、chroot の中では systemd は動いていない。実際に動き出すのはいつか
