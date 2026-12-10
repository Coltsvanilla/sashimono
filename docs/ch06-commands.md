# 6章: 一時ツールのクロスコンパイル(コマンド集)

5章で作ったコンパイラを使って、7章の chroot の中で必要になる基本コマンドを作り、`$LFS` に入れます。

出典: [LFS 13.1-systemd 6章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter06/introduction.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter06/introduction.html))。コマンドは本の内容(MIT ライセンス)をもとに、`&&` でつないで展開と片付けを足したものです。

## 使い方

始める前に、`lfs` ユーザーであることを確認します。

```bash
whoami                 # lfs
echo $LFS $LFS_TGT     # /mnt/lfs x86_64-lfs-linux-gnu
echo $MAKEFLAGS        # -j8
```

- **枠を1つずつ**、丸ごと貼り付ける。順番は変えない
- 最後に `=== OK: 名前 ===` と出れば成功。次の枠に進む
- `OK` が出ないままプロンプトが戻ったら失敗。画面をさかのぼり、最初の `error` の行を確認する
- 失敗した枠は、原因を直したら最初から貼り直せる
- `warning` は出ても問題ない

## 6.2 M4(マクロ処理)

```bash
cd $LFS/sources &&
rm -rf m4-1.4.21 &&
tar -xf m4-1.4.21.tar.xz &&
cd m4-1.4.21 &&
cat > $LFS/usr/share/config.site << EOF &&
ac_cv_func_posix_spawn_file_actions_addchdir=yes
ac_cv_func_posix_spawn_file_actions_addfchdir=yes
EOF
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf m4-1.4.21 &&
echo "=== OK: M4 ==="
```

## 6.3 Ncurses(端末の画面制御)

```bash
cd $LFS/sources &&
rm -rf ncurses-6.6 &&
tar -xf ncurses-6.6.tar.gz &&
cd ncurses-6.6 &&
mkdir build &&
pushd build &&
  ../configure --prefix=$LFS/tools AWK=gawk &&
  make -C include &&
  make -C progs tic &&
  install progs/tic $LFS/tools/bin &&
popd &&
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
            AWK=gawk &&
make &&
make DESTDIR=$LFS install &&
ln -sfv libncursesw.so $LFS/usr/lib/libncurses.so &&
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i $LFS/usr/include/curses.h &&
cd $LFS/sources &&
rm -rf ncurses-6.6 &&
echo "=== OK: Ncurses ==="
```

## 6.4 Bash(シェル)

```bash
cd $LFS/sources &&
rm -rf bash-5.3 &&
tar -xf bash-5.3.tar.gz &&
cd bash-5.3 &&
./configure --prefix=/usr                      \
            --build=$(sh support/config.guess) \
            --host=$LFS_TGT                    \
            --without-bash-malloc              \
            --docdir=/usr/share/doc/bash-5.3 &&
make &&
make DESTDIR=$LFS install &&
ln -sfv bash $LFS/bin/sh &&
cd $LFS/sources &&
rm -rf bash-5.3 &&
echo "=== OK: Bash ==="
```

## 6.5 Coreutils(ls、cp などの基本コマンド)

```bash
cd $LFS/sources &&
rm -rf coreutils-9.11 &&
tar -xf coreutils-9.11.tar.xz &&
cd coreutils-9.11 &&
./configure --prefix=/usr                     \
            --host=$LFS_TGT                   \
            --build=$(build-aux/config.guess) \
            --enable-install-program=hostname &&
make &&
make DESTDIR=$LFS install &&
mv -v $LFS/usr/bin/chroot              $LFS/usr/sbin &&
mkdir -pv $LFS/usr/share/man/man8 &&
mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8 &&
sed -i 's/"1"/"8"/'                    $LFS/usr/share/man/man8/chroot.8 &&
cd $LFS/sources &&
rm -rf coreutils-9.11 &&
echo "=== OK: Coreutils ==="
```

## 6.6 Diffutils(ファイルの比較)

```bash
cd $LFS/sources &&
rm -rf diffutils-3.12 &&
tar -xf diffutils-3.12.tar.xz &&
cd diffutils-3.12 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            gl_cv_func_strcasecmp_works=yes \
            --build=$(./build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf diffutils-3.12 &&
echo "=== OK: Diffutils ==="
```

## 6.7 File(ファイルの種類の判定)

```bash
cd $LFS/sources &&
rm -rf file-5.48 &&
tar -xf file-5.48.tar.gz &&
cd file-5.48 &&
mkdir build &&
pushd build &&
  ../configure --disable-bzlib      \
               --disable-libseccomp \
               --disable-xzlib      \
               --disable-zlib &&
  make &&
popd &&
./configure --prefix=/usr --host=$LFS_TGT --build=$(./config.guess) &&
make FILE_COMPILE=$(pwd)/build/src/file &&
make DESTDIR=$LFS install &&
rm -v $LFS/usr/lib/libmagic.la &&
cd $LFS/sources &&
rm -rf file-5.48 &&
echo "=== OK: File ==="
```

## 6.8 Findutils(ファイルの検索)

```bash
cd $LFS/sources &&
rm -rf findutils-4.11.0 &&
tar -xf findutils-4.11.0.tar.xz &&
cd findutils-4.11.0 &&
./configure --prefix=/usr                   \
            --localstatedir=/var/lib/locate \
            --host=$LFS_TGT                 \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf findutils-4.11.0 &&
echo "=== OK: Findutils ==="
```

## 6.9 Gawk(テキスト処理)

```bash
cd $LFS/sources &&
rm -rf gawk-5.4.1 &&
tar -xf gawk-5.4.1.tar.xz &&
cd gawk-5.4.1 &&
sed -i 's/extras//' Makefile.in &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf gawk-5.4.1 &&
echo "=== OK: Gawk ==="
```

## 6.10 Grep(文字列の検索)

```bash
cd $LFS/sources &&
rm -rf grep-3.12 &&
tar -xf grep-3.12.tar.xz &&
cd grep-3.12 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf grep-3.12 &&
echo "=== OK: Grep ==="
```

## 6.11 Gzip(圧縮)

```bash
cd $LFS/sources &&
rm -rf gzip-1.14 &&
tar -xf gzip-1.14.tar.xz &&
cd gzip-1.14 &&
./configure --prefix=/usr --host=$LFS_TGT &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf gzip-1.14 &&
echo "=== OK: Gzip ==="
```

## 6.12 Make(ビルドの実行役)

```bash
cd $LFS/sources &&
rm -rf make-4.4.1 &&
tar -xf make-4.4.1.tar.gz &&
cd make-4.4.1 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf make-4.4.1 &&
echo "=== OK: Make ==="
```

## 6.13 Patch(差分の適用)

```bash
cd $LFS/sources &&
rm -rf patch-2.8 &&
tar -xf patch-2.8.tar.xz &&
cd patch-2.8 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf patch-2.8 &&
echo "=== OK: Patch ==="
```

## 6.14 Sed(テキストの置換)

```bash
cd $LFS/sources &&
rm -rf sed-4.10 &&
tar -xf sed-4.10.tar.xz &&
cd sed-4.10 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf sed-4.10 &&
echo "=== OK: Sed ==="
```

## 6.15 Tar(アーカイブ)

```bash
cd $LFS/sources &&
rm -rf tar-1.35 &&
tar -xf tar-1.35.tar.xz &&
cd tar-1.35 &&
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess) &&
make &&
make DESTDIR=$LFS install &&
cd $LFS/sources &&
rm -rf tar-1.35 &&
echo "=== OK: Tar ==="
```

## 6.16 Xz(圧縮)

```bash
cd $LFS/sources &&
rm -rf xz-5.8.3 &&
tar -xf xz-5.8.3.tar.xz &&
cd xz-5.8.3 &&
./configure --prefix=/usr                     \
            --host=$LFS_TGT                   \
            --build=$(build-aux/config.guess) \
            --disable-static                  \
            --docdir=/usr/share/doc/xz-5.8.3 &&
make &&
make DESTDIR=$LFS install &&
rm -v $LFS/usr/lib/liblzma.la &&
cd $LFS/sources &&
rm -rf xz-5.8.3 &&
echo "=== OK: Xz ==="
```

## 6.17 Binutils(2回目)

今度は、LFS の中で動くアセンブラとリンカを作ります。

```bash
cd $LFS/sources &&
rm -rf binutils-2.47 &&
tar -xf binutils-2.47.tar.xz &&
cd binutils-2.47 &&
sed '6031s/$add_dir//' -i ltmain.sh &&
mkdir -v build &&
cd       build &&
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
    --enable-default-hash-style=gnu &&
make &&
make DESTDIR=$LFS install &&
rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la} &&
cd $LFS/sources &&
rm -rf binutils-2.47 &&
echo "=== OK: Binutils pass 2 ==="
```

## 6.18 GCC(2回目)

LFS の中で動くコンパイラを作ります。6章で一番時間がかかります。

```bash
cd $LFS/sources &&
rm -rf gcc-16.2.0 &&
tar -xf gcc-16.2.0.tar.xz &&
cd gcc-16.2.0 &&
tar -xf ../mpfr-4.2.2.tar.xz &&
mv -v mpfr-4.2.2 mpfr &&
tar -xf ../gmp-6.3.0.tar.xz &&
mv -v gmp-6.3.0 gmp &&
tar -xf ../mpc-1.4.1.tar.xz &&
mv -v mpc-1.4.1 mpc &&
case $(uname -m) in
  x86_64)
    sed -e '/m64=/s/lib64/lib/' \
        -i.orig gcc/config/i386/t-linux64
  ;;
esac &&
mkdir -v build &&
cd       build &&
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
    target_configargs=gcc_cv_target_thread_file=posix &&
make &&
make DESTDIR=$LFS install &&
ln -sfv gcc $LFS/usr/bin/cc &&
cd $LFS/sources &&
rm -rf gcc-16.2.0 &&
echo "=== OK: GCC pass 2 ==="
```

## 終わったら

- 6章の成果を確認してから、VM の電源を切ってスナップショット `ch06-temp-tools` を取る
- 考えてみること: 5章と6章は、どちらも同じようなパッケージを作る。作ったプログラムが「どこで動くか」はどう違うか
