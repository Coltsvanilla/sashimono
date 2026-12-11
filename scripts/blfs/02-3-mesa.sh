#!/bin/bash
# 段階2の2-3: 画面の描画(Mesa)。起動した LFS で実行する: sudo bash 02-3-mesa.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/x/mesa.html
#
# 本は全ドライバーを作る。ここでは、実機と VM で使うものだけにする(2026-12-12 に、実機向けを足した):
#   iris(Intel の第 8 世代以降)、crocus(Intel の第 4〜7 世代)、radeonsi(AMD の HD 7000 以降)、r600(AMD の HD 2000〜6000)、
#   nouveau(NVIDIA)、llvmpipe(GPU が使えないときの予備。softpipe よりずっと速い)、svga(VirtualBox、VMware)、virgl(QEMU)
# 0.1 は svga と softpipe だけで(LLVM を避けるため)、実機では描画が全部 CPU の softpipe になり、実用にならないほど重かった。
# 前に 02-3-llvm.sh で LLVM と SPIRV の部品を入れておく。Wayland と Vulkan は使わない。
# 動画の符号(video-codecs)は、本の通り、特許のないものだけ(標準)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

export XORG_PREFIX=/usr
PY=https://files.pythonhosted.org/packages/source

pkg https://dri.freedesktop.org/libdrm/libdrm-2.4.134.tar.xz 0e70607bb5c2f7ecbc411e6a2fab8b22 << 'EOF'
mkdir build
cd build
meson setup --prefix=$XORG_PREFIX --buildtype=release -D udev=true -D valgrind=disabled ..
ninja
ninja install
EOF

# --- Mesa のビルドに使う Python の部品
pkg $PY/M/Mako/mako-1.4.1.tar.gz 9c09a897c23a34df7ba614ec2d7229e1 << 'EOF'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links=dist --no-cache-dir --no-user Mako
EOF

pkg $PY/P/PyYAML/pyyaml-6.0.3.tar.gz dbc6f815cd75160ccf12e470be1c8d6e << 'EOF'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links=dist --no-cache-dir --no-user PyYAML
EOF

# --- Mesa(glxinfo と glxgears を追加するパッチ付き)
# パッチは本にチェックサムがないので、取得したときの値で確認する
fetch https://www.linuxfromscratch.org/patches/blfs/13.1/mesa-add_xdemos-5.patch 03458f7d5bd20fe185a1c62ec122ca10

pkg https://mesa.freedesktop.org/archive/mesa-26.1.7.tar.xz 1a3ea044abc823e2db8c6041e5adcc4f << 'EOF'
patch -Np1 -i /sources/blfs/mesa-add_xdemos-5.patch
mkdir build
cd build
meson setup ..                              \
      --prefix=$XORG_PREFIX                 \
      --buildtype=release                   \
      -D platforms=x11                      \
      -D gallium-drivers=iris,crocus,radeonsi,r600,nouveau,llvmpipe,svga,virgl \
      -D vulkan-drivers=""                  \
      -D llvm=enabled                       \
      -D valgrind=disabled                  \
      -D libunwind=disabled
ninja
ninja install
EOF

for f in /usr/lib/libGL.so /usr/lib/libEGL.so /usr/lib/libgbm.so /usr/bin/glxinfo; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done

# 実機のドライバが入ったことを確かめる(入っていないと、描画が全部 CPU になって重い)
for d in iris crocus radeonsi nouveau llvmpipe svga virgl; do
  grep -aq "$d" /usr/lib/libgallium-*.so || { echo "=== NG: Mesa has no $d driver ==="; exit 1; }
done

echo
echo "=== ALL OK: Mesa ==="
