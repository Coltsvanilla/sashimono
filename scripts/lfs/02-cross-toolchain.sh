#!/bin/bash
# 本の 5章: クロスツールチェイン(ホストの上で、LFS 用のコンパイラとライブラリの入口を作る)。
# lfs ユーザーで実行する(build-all.sh が切り替える)。
#
# 本との違い
#   - 展開と、後片付け(展開したフォルダの削除)を各 step に足した
#   - 5.5 Glibc の確認(コンパイルして、インタープリタの場所を調べる)を、
#     目で見る代わりに、合わなければ止まるようにした
source "$(dirname "$(readlink -f "$0")")/lib.sh" lfs

section "5.2 Binutils pass 1"
step ch05-binutils-pass-1 << 'STEP_END'
cd $LFS/sources
rm -rf binutils-2.47
tar -xf binutils-2.47.tar.xz
cd binutils-2.47
mkdir -v build
cd build
../configure --prefix=$LFS/tools \
             --with-sysroot=$LFS \
             --target=$LFS_TGT   \
             --disable-nls       \
             --enable-gprofng=no \
             --disable-werror    \
             --enable-new-dtags  \
             --enable-default-hash-style=gnu
make
make install
cd $LFS/sources
rm -rf binutils-2.47
STEP_END

section "5.3 GCC pass 1"
step ch05-gcc-pass-1 << 'STEP_END'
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
cd build
../configure                  \
    --target=$LFS_TGT         \
    --prefix=$LFS/tools       \
    --with-glibc-version=2.44 \
    --with-sysroot=$LFS       \
    --with-newlib             \
    --without-headers         \
    --enable-default-pie      \
    --enable-default-ssp      \
    --disable-fixincludes     \
    --disable-nls             \
    --disable-shared          \
    --disable-multilib        \
    --disable-threads         \
    --disable-libatomic       \
    --disable-libgomp         \
    --disable-libquadmath     \
    --disable-libssp          \
    --disable-libvtv          \
    --disable-libstdcxx       \
    --enable-languages=c,c++
make
make install
cd ..
cat gcc/{limitx,glimits,limity}.h > \
  $($LFS_TGT-gcc -print-file-name=include)/limits.h
cd $LFS/sources
rm -rf gcc-16.2.0
STEP_END

section "5.4 Linux API headers"
step ch05-linux-headers << 'STEP_END'
cd $LFS/sources
rm -rf linux-7.3.8
tar -xf linux-7.3.8.tar.xz
cd linux-7.3.8
make mrproper
make headers
find usr/include -type f ! -name '*.h' -delete
cp -rv usr/include $LFS/usr
cd $LFS/sources
rm -rf linux-7.3.8
STEP_END

section "5.5 Glibc"
step ch05-glibc << 'STEP_END'
cd $LFS/sources
rm -rf glibc-2.44
tar -xf glibc-2.44.tar.xz
cd glibc-2.44
case $(uname -m) in
    i?86)   ln -sfv ld-linux.so.2 $LFS/lib/ld-lsb.so.3
    ;;
    x86_64) ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64
            ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64/ld-lsb-x86-64.so.3
    ;;
esac
patch -Np1 -i ../glibc-fhs-1.patch
patch -Np1 -i ../glibc-2.44-upstream_fixes-5.patch
mkdir -v build
cd build
echo "rootsbindir=/usr/sbin" > configparms
../configure                             \
      --prefix=/usr                      \
      --host=$LFS_TGT                    \
      --build=$(../scripts/config.guess) \
      --disable-nscd                     \
      libc_cv_slibdir=/usr/lib           \
      --enable-kernel=5.10
make
make DESTDIR=$LFS install
sed '/RTLDLIST=/s@/usr@@g' -i $LFS/usr/bin/ldd
# 動作確認(本の 5.5 の最後)。コンパイルでき、正しいインタープリタを使うこと。
cd $LFS/sources
echo 'int main(){}' | $LFS_TGT-gcc -x c - -v -Wl,--verbose &> dummy.log
$LFS_TGT-readelf -l a.out > readelf.log
grep -q 'Requesting program interpreter: /lib64/ld-linux-x86-64.so.2' readelf.log
grep -q "^ $LFS/usr/include" dummy.log
grep -q "found" dummy.log
rm -v a.out dummy.log readelf.log
rm -rf glibc-2.44
STEP_END

section "5.6 Libstdc++ (from GCC)"
step ch05-libstdcxx << 'STEP_END'
cd $LFS/sources
rm -rf gcc-16.2.0
tar -xf gcc-16.2.0.tar.xz
cd gcc-16.2.0
mkdir -v build
cd build
../libstdc++-v3/configure      \
    --host=$LFS_TGT            \
    --build=$(../config.guess) \
    CXX=$LFS_TGT-gcc           \
    --prefix=/usr              \
    --disable-multilib         \
    --disable-nls              \
    --disable-libstdcxx-pch    \
    --with-gxx-include-dir=/tools/$LFS_TGT/include/c++/16.2.0
make
make DESTDIR=$LFS install
rm -v $LFS/usr/lib/lib{stdc++{,exp,fs},supc++}.la
cd $LFS/sources
rm -rf gcc-16.2.0
STEP_END

echo "=== ALL OK: cross toolchain (chapter 5) ==="
