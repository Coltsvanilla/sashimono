#!/bin/bash
# 段階2の2-3(中): Mesa の GPU ドライバのための LLVM と、その周りの部品。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 02-3-llvm.sh (先に 02-3-cmake)
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/ の次のページ
#   general/llvm、general/spirv-headers、general/spirv-tools、general/spirv-llvm-translator、general/libclc
#
# なぜ要るか(2026-12-12): 0.1 の Mesa は VirtualBox 用の svga と、予備の softpipe だけだった。
# 実機の Intel や AMD の GPU には、対応するドライバがなく、画面の描画が全部 CPU の softpipe になって、実用にならないほど重かった。
#   - radeonsi(AMD)と llvmpipe(GPU がないときの予備)は LLVM が要る
#   - iris(Intel の第 8 世代以降)は、SPIRV-LLVM-Translator と libclc(と、Clang)が要る
#
# 本と違うところ:
# - compiler-rt は作らない(サニタイザーの実行時ライブラリで、Mesa には要らない。時間と大きさが減る)
# - リンクの並列は 2 つ、コンパイルの並列は 8 つまでにする(libLLVM と clang のリンクは 1 つで数 GB、clang のコンパイルは 1 つで約 1 GB のメモリを使う。
#   制限しないと、メモリ 16 GB で 20 並列にしたとき、OOM で止まった。2026-12-12)
# - テスト、例、文書は作らない
# - LLVM_TARGETS_TO_BUILD は本の通り host;AMDGPU(radeonsi が AMDGPU を使う)
# - libclc は、LLVM と同じソースの tar から作る。同じファイルを 2 回ダウンロードしないよう、
#   ハードリンクで 2 つ目の名前にする(ソースの束も、同じ中身を 2 回は持たない)
# - SPIRV の 3 つ(Headers、Tools、LLVM-Translator)は、ライブラリは共有にする(本の通り)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

command -v cmake > /dev/null || { echo "=== NG: cmake is missing (run 02-3-cmake.sh first) ==="; exit 1; }

LLVM_URL=https://github.com/llvm/llvm-project/releases/download/llvmorg-22.1.8/llvm-project-22.1.8.src.tar.xz
LLVM_MD5=69065494ebcb1150b2a329c1b3db7584

# LLVM のバグ(条件によって誤ったコードを作る)の修正。本に必須とある
fetch https://www.linuxfromscratch.org/patches/blfs/13.1/llvm-22.1.8-upstream_fix-1.patch 9149a344a225b5a6ee626ed2d3b23c4b

# clang と clang++ に、GCC と同じく SSP を標準で付ける設定(本の通り、作る前に置く)
mkdir -p /etc/clang
for i in clang clang++; do
  echo -fstack-protector-strong > /etc/clang/$i.cfg
done

pkg $LLVM_URL $LLVM_MD5 llvm-22.1.8.tar.xz << 'EOF'
patch -Np1 -i /sources/blfs/llvm-22.1.8-upstream_fix-1.patch
grep -rl '#!.*python$' | xargs sed -i '1s/python$/python3/'
mkdir -v llvm/build
cd       llvm/build
CC=gcc CXX=g++                               \
cmake -D CMAKE_INSTALL_PREFIX=/usr           \
      -D CMAKE_SKIP_INSTALL_RPATH=ON         \
      -D LLVM_ENABLE_FFI=ON                  \
      -D CMAKE_BUILD_TYPE=Release            \
      -D LLVM_BUILD_LLVM_DYLIB=ON            \
      -D LLVM_LINK_LLVM_DYLIB=ON             \
      -D LLVM_ENABLE_RTTI=ON                 \
      -D LLVM_TARGETS_TO_BUILD="host;AMDGPU" \
      -D LLVM_ENABLE_PROJECTS=clang          \
      -D LLVM_BINUTILS_INCDIR=/usr/include   \
      -D LLVM_INCLUDE_BENCHMARKS=OFF         \
      -D LLVM_INCLUDE_TESTS=OFF              \
      -D LLVM_INCLUDE_EXAMPLES=OFF           \
      -D LLVM_INCLUDE_DOCS=OFF               \
      -D LLVM_PARALLEL_LINK_JOBS=2           \
      -D LLVM_PARALLEL_COMPILE_JOBS=8        \
      -D CLANG_DEFAULT_PIE_ON_LINUX=ON       \
      -D CLANG_CONFIG_FILE_SYSTEM_DIR=/etc/clang \
      -W no-author -G Ninja ..
ninja
ninja install
EOF

pkg https://github.com/KhronosGroup/SPIRV-Headers/archive/vulkan-sdk-1.4.357.0/SPIRV-Headers-vulkan-sdk-1.4.357.0.tar.gz 085dd07d487c165c0ca7713d726eb6de SPIRV-Headers-1.4.357.0.tar.gz << 'EOF'
mkdir build
cd    build
cmake -D CMAKE_INSTALL_PREFIX=/usr -G Ninja ..
ninja
ninja install
EOF

pkg https://github.com/KhronosGroup/SPIRV-Tools/archive/vulkan-sdk-1.4.357.0/SPIRV-Tools-vulkan-sdk-1.4.357.0.tar.gz c357eec1e33bc95e650aa4c8efdd3b13 SPIRV-Tools-1.4.357.0.tar.gz << 'EOF'
mkdir build
cd    build
cmake -D CMAKE_INSTALL_PREFIX=/usr     \
      -D CMAKE_BUILD_TYPE=Release      \
      -D SPIRV_WERROR=OFF              \
      -D BUILD_SHARED_LIBS=ON          \
      -D SPIRV_TOOLS_BUILD_STATIC=OFF  \
      -D SPIRV-Headers_SOURCE_DIR=/usr \
      -G Ninja ..
ninja
ninja install
EOF

pkg https://github.com/KhronosGroup/SPIRV-LLVM-Translator/archive/v22.1.5/SPIRV-LLVM-Translator-22.1.5.tar.gz 8bdf03a2f7d90da52e358ac78b3e9959 << 'EOF'
mkdir build
cd    build
cmake -D CMAKE_INSTALL_PREFIX=/usr                   \
      -D CMAKE_BUILD_TYPE=Release                    \
      -D BUILD_SHARED_LIBS=ON                        \
      -D CMAKE_SKIP_INSTALL_RPATH=ON                 \
      -D LLVM_EXTERNAL_SPIRV_HEADERS_SOURCE_DIR=/usr \
      -G Ninja ..
ninja
ninja install
EOF

# libclc は LLVM と同じ tar。ハードリンクで、2 つ目の名前にする(ダウンロードとソースの束で、2 回持たない)
[ -e $SRC/libclc-22.1.8.tar.xz ] || [ ! -e $SRC/llvm-22.1.8.tar.xz ] || ln $SRC/llvm-22.1.8.tar.xz $SRC/libclc-22.1.8.tar.xz
pkg $LLVM_URL $LLVM_MD5 libclc-22.1.8.tar.xz << 'EOF'
mkdir libclc/build
cd    libclc/build
cmake -D CMAKE_INSTALL_PREFIX=/usr \
      -D CMAKE_BUILD_TYPE=Release  \
      -G Ninja ..
ninja
ninja install
EOF

for f in /usr/bin/llvm-config /usr/bin/clang /usr/bin/llvm-spirv /usr/lib/libLLVM.so /usr/share/clc; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
echo "LLVM $(llvm-config --version)"

echo
echo "=== ALL OK: LLVM ==="
