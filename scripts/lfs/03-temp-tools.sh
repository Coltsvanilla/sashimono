#!/bin/bash
# 本の 6章: 一時ツールのクロスコンパイル。lfs ユーザーで実行する(build-all.sh が切り替える)。
# 5章で作ったコンパイラで、7章の chroot の中で必要になる基本コマンドを $LFS に作る。
#
# このファイルは docs/ch06-commands.md から tools/doc2steps.awk で作った(以後はこのファイルが正)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" lfs

# 6.2 M4(マクロ処理)
step ch06-m4 << 'STEP_END'
cd $LFS/sources
rm -rf m4-1.4.21
tar -xf m4-1.4.21.tar.xz
cd m4-1.4.21
cat > $LFS/usr/share/config.site << EOF
ac_cv_func_posix_spawn_file_actions_addchdir=yes
ac_cv_func_posix_spawn_file_actions_addfchdir=yes
EOF
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf m4-1.4.21
STEP_END

# 6.3 Ncurses(端末の画面制御)
step ch06-ncurses << 'STEP_END'
cd $LFS/sources
rm -rf ncurses-6.6
tar -xf ncurses-6.6.tar.gz
cd ncurses-6.6
mkdir build
pushd build
  ../configure --prefix=$LFS/tools AWK=gawk
  make -C include
  make -C progs tic
  install progs/tic $LFS/tools/bin
popd
./configure --prefix=/usr                \
            --host=$LFS_TGT              \
            --build=$(./config.guess)    \
            --mandir=/usr/share/man      \
            --with-manpage-format=normal \
            --with-shared                \
            --without-normal             \
            --with-cxx-shared            \
            --without-debug              \
            --without-ada                \
            --disable-stripping          \
            AWK=gawk
make
make DESTDIR=$LFS install
ln -sfv libncursesw.so $LFS/usr/lib/libncurses.so
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i $LFS/usr/include/curses.h
cd $LFS/sources
rm -rf ncurses-6.6
STEP_END

# 6.4 Bash(シェル)
step ch06-bash << 'STEP_END'
cd $LFS/sources
rm -rf bash-5.3
tar -xf bash-5.3.tar.gz
cd bash-5.3
./configure --prefix=/usr                      \
            --build=$(sh support/config.guess) \
            --host=$LFS_TGT                    \
            --without-bash-malloc              \
            --docdir=/usr/share/doc/bash-5.3
make
make DESTDIR=$LFS install
ln -sfv bash $LFS/bin/sh
cd $LFS/sources
rm -rf bash-5.3
STEP_END

# 6.5 Coreutils(ls、cp などの基本コマンド)
step ch06-coreutils << 'STEP_END'
cd $LFS/sources
rm -rf coreutils-9.11
tar -xf coreutils-9.11.tar.xz
cd coreutils-9.11
./configure --prefix=/usr                     \
            --host=$LFS_TGT                   \
            --build=$(build-aux/config.guess) \
            --enable-install-program=hostname
make
make DESTDIR=$LFS install
mv -v $LFS/usr/bin/chroot              $LFS/usr/sbin
mkdir -pv $LFS/usr/share/man/man8
mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8
sed -i 's/"1"/"8"/'                    $LFS/usr/share/man/man8/chroot.8
cd $LFS/sources
rm -rf coreutils-9.11
STEP_END

# 6.6 Diffutils(ファイルの比較)
step ch06-diffutils << 'STEP_END'
cd $LFS/sources
rm -rf diffutils-3.12
tar -xf diffutils-3.12.tar.xz
cd diffutils-3.12
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            gl_cv_func_strcasecmp_works=yes \
            --build=$(./build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf diffutils-3.12
STEP_END

# 6.7 File(ファイルの種類の判定)
step ch06-file << 'STEP_END'
cd $LFS/sources
rm -rf file-5.48
tar -xf file-5.48.tar.gz
cd file-5.48
mkdir build
pushd build
  ../configure --disable-bzlib      \
               --disable-libseccomp \
               --disable-xzlib      \
               --disable-zlib
  make
popd
./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess)
make FILE_COMPILE=$(pwd)/build/src/file
make DESTDIR=$LFS install
rm -v $LFS/usr/lib/libmagic.la
cd $LFS/sources
rm -rf file-5.48
STEP_END

# 6.8 Findutils(ファイルの検索)
step ch06-findutils << 'STEP_END'
cd $LFS/sources
rm -rf findutils-4.11.0
tar -xf findutils-4.11.0.tar.xz
cd findutils-4.11.0
./configure --prefix=/usr                   \
            --localstatedir=/var/lib/locate \
            --host=$LFS_TGT                 \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf findutils-4.11.0
STEP_END

# 6.9 Gawk(テキスト処理)
step ch06-gawk << 'STEP_END'
cd $LFS/sources
rm -rf gawk-5.4.1
tar -xf gawk-5.4.1.tar.xz
cd gawk-5.4.1
sed -i 's/extras//' Makefile.in
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf gawk-5.4.1
STEP_END

# 6.10 Grep(文字列の検索)
step ch06-grep << 'STEP_END'
cd $LFS/sources
rm -rf grep-3.12
tar -xf grep-3.12.tar.xz
cd grep-3.12
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf grep-3.12
STEP_END

# 6.11 Gzip(圧縮)
step ch06-gzip << 'STEP_END'
cd $LFS/sources
rm -rf gzip-1.14
tar -xf gzip-1.14.tar.xz
cd gzip-1.14
./configure --prefix=/usr --host=$LFS_TGT
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf gzip-1.14
STEP_END

# 6.12 Make(ビルドの実行役)
step ch06-make << 'STEP_END'
cd $LFS/sources
rm -rf make-4.4.1
tar -xf make-4.4.1.tar.gz
cd make-4.4.1
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf make-4.4.1
STEP_END

# 6.13 Patch(差分の適用)
step ch06-patch << 'STEP_END'
cd $LFS/sources
rm -rf patch-2.8.1
tar -xf patch-2.8.1.tar.xz
cd patch-2.8.1
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf patch-2.8.1
STEP_END

# 6.14 Sed(テキストの置換)
step ch06-sed << 'STEP_END'
cd $LFS/sources
rm -rf sed-4.10
tar -xf sed-4.10.tar.xz
cd sed-4.10
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf sed-4.10
STEP_END

# 6.15 Tar(アーカイブ)
step ch06-tar << 'STEP_END'
cd $LFS/sources
rm -rf tar-1.35
tar -xf tar-1.35.tar.xz
cd tar-1.35
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)
make
make DESTDIR=$LFS install
cd $LFS/sources
rm -rf tar-1.35
STEP_END

# 6.16 Xz(圧縮)
step ch06-xz << 'STEP_END'
cd $LFS/sources
rm -rf xz-5.8.4
tar -xf xz-5.8.4.tar.xz
cd xz-5.8.4
./configure --prefix=/usr                     \
            --host=$LFS_TGT                   \
            --build=$(build-aux/config.guess) \
            --disable-static                  \
            --docdir=/usr/share/doc/xz-5.8.4
make
make DESTDIR=$LFS install
rm -v $LFS/usr/lib/liblzma.la
cd $LFS/sources
rm -rf xz-5.8.4
STEP_END

# 6.17 Binutils(2回目)
step ch06-binutils-pass-2 << 'STEP_END'
cd $LFS/sources
rm -rf binutils-2.47
tar -xf binutils-2.47.tar.xz
cd binutils-2.47
sed '6031s/$add_dir//' -i ltmain.sh
mkdir -v build
cd       build
../configure                   \
    --prefix=/usr              \
    --build=$(../config.guess) \
    --host=$LFS_TGT            \
    --disable-nls              \
    --enable-shared            \
    --enable-gprofng=no        \
    --disable-werror           \
    --enable-64-bit-bfd        \
    --enable-new-dtags         \
    --enable-default-hash-style=gnu
make
make DESTDIR=$LFS install
rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
cd $LFS/sources
rm -rf binutils-2.47
STEP_END

# 6.18 GCC(2回目)
step ch06-gcc-pass-2 << 'STEP_END'
cd $LFS/sources
rm -rf gcc-16.2.0
tar -xf gcc-16.2.0.tar.xz
cd gcc-16.2.0
tar -xf ../mpfr-4.2.2.tar.xz
mv -v mpfr-4.2.2 mpfr
tar -xf ../gmp-6.3.0.tar.xz
mv -v gmp-6.3.0 gmp
tar -xf ../mpc-1.4.1.tar.xz
mv -v mpc-1.4.1 mpc
case $(uname -m) in
  x86_64)
    sed -e '/m64=/s/lib64/lib/' \
        -i.orig gcc/config/i386/t-linux64
  ;;
esac
mkdir -v build
cd       build
../configure                   \
    --build=$(../config.guess) \
    --host=$LFS_TGT            \
    --target=$LFS_TGT          \
    --prefix=/usr              \
    --with-build-sysroot=$LFS  \
    --enable-default-pie       \
    --enable-default-ssp       \
    --disable-fixincludes      \
    --disable-nls              \
    --disable-multilib         \
    --disable-libatomic        \
    --disable-libgomp          \
    --disable-libquadmath      \
    --disable-libsanitizer     \
    --disable-libssp           \
    --disable-libvtv           \
    --enable-languages=c,c++   \
    CXX_FOR_TARGET="$LFS_TGT-gcc -nostdinc++" \
    LDFLAGS_FOR_TARGET=-L$PWD/$LFS_TGT/libgcc \
    target_configargs=gcc_cv_target_thread_file=posix
make
make DESTDIR=$LFS install
ln -sfv gcc $LFS/usr/bin/cc
cd $LFS/sources
rm -rf gcc-16.2.0
STEP_END

echo "=== ALL OK: temporary tools (chapter 6) ==="
