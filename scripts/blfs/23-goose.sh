#!/bin/bash
# Goose 言語の開発環境: コンパイラ(goose)、標準ライブラリ、VSCodium の拡張機能(言語サーバーは goose lsp)。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 23-goose.sh (先に 20-devtools)
# 手順: 配布元の説明(https://github.com/aardappel/goose の README.md と docs/editors.md)。Goose は BLFS にない
#
# 本(配布元の説明)と違うところ:
# - 標準ライブラリと TinyCC の部品の場所を、入れる先(/usr/share/goose/stdlib、/usr/lib/goose/tcclib)に
#   決めて作る(配布元の説明のままだと、ビルドしたソースの場所を探す)
# - 版の番号(GOOSE_VERSION)を、配布元の配布物と同じくタグの名前にする(tarball には git の情報がないので、そのままだと unknown)
# - CMake にインストールの規則がないので、配布元の作る配布物(scripts/package_release.py)と同じものを手で置く
# - 追加のパッケージ(GOOSE_BUILTIN_LIBS)は組み込まない。使うときに、使う人の ~/.goose に作られる
# - VSCodium の拡張機能は、ソースに入っている vscode/goose-language.vsix を、/etc/skel と、もういるユーザーに入れる
source "$(dirname "$(readlink -f "$0")")/lib.sh"

pkg https://github.com/aardappel/goose/archive/refs/tags/v2026.6.tar.gz d2f2fd19e406b0c42d73168d4ca871de goose-2026.6.tar.gz << 'EOF'
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DGOOSE_VERSION=v2026.6 \
      -DGOOSE_STDLIB_PATH=/usr/share/goose/stdlib -DGOOSE_TCC_LIB_PATH=/usr/lib/goose/tcclib
cmake --build build
# CMake にインストールの規則はない。配布元の scripts/package_release.py と同じものを、決めた場所に置く
install -Dm755 build/goose /usr/bin/goose
install -dm755 /usr/lib/goose /usr/share/goose
rm -rf /usr/lib/goose/tcclib /usr/share/goose/stdlib
cp -r build/tcclib /usr/lib/goose/tcclib
cp -r stdlib /usr/share/goose/stdlib
install -dm755 /usr/share/man/man1
build/goose help --man > /usr/share/man/man1/goose.1
install -Dm644 vscode/goose-language.vsix /usr/share/goose/vscode/goose-language.vsix
install -Dm644 LICENSE /usr/share/licenses/goose/LICENSE
install -Dm644 third_party/tinycc/COPYING /usr/share/licenses/goose/tinycc-COPYING
install -dm755 /usr/share/doc/goose-2026.6
cp -r docs samples /usr/share/doc/goose-2026.6/
EOF

# --- 動くことを確かめる(作業場所は /tmp。使う人の ~/.goose は汚さない)
t=$(mktemp -d)
cat > $t/hello.goose << 'EOF'
fn main() { print("Hello, World!"); }
EOF
out=$(cd $t && GOOSE_HOME=$t/home goose hello.goose 2>&1) || { echo "$out"; echo "=== NG: goose cannot run hello.goose ==="; exit 1; }
echo "$out" | grep -q "Hello, World!" || { echo "$out"; echo "=== NG: unexpected output ==="; exit 1; }
(cd $t && GOOSE_HOME=$t/home goose build hello.goose > /dev/null 2>&1) || { echo "=== NG: goose build ==="; exit 1; }
[ "$($t/hello)" = "Hello, World!" ] || { echo "=== NG: the built program ==="; exit 1; }
rm -rf $t

# --- VSCodium の拡張機能(Goose の色分け、補完、エラーの表示。中で goose lsp を使う)
VSIX=/usr/share/goose/vscode/goose-language.vsix
install_vsix() {  # install_vsix 拡張機能の場所
  local tmpd; tmpd=$(mktemp -d)
  DONT_PROMPT_WSL_INSTALL=1 codium --install-extension $VSIX --extensions-dir "$1" --user-data-dir "$tmpd" \
    --no-sandbox --force > /dev/null 2>&1 < /dev/null
  rm -rf "$tmpd"
}
install_vsix /etc/skel/.vscode-oss/extensions
ls -d /etc/skel/.vscode-oss/extensions/*goose* > /dev/null 2>&1 || { echo "=== NG: Goose extension for VSCodium ==="; exit 1; }
for h in /home/*; do
  [ -d "$h/.vscode-oss/extensions" ] || continue
  install_vsix "$h/.vscode-oss/extensions"
  chown -R --reference="$h" "$h/.vscode-oss"
done

for f in /usr/bin/goose /usr/share/goose/stdlib /usr/lib/goose/tcclib; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
echo "=== ALL OK: Goose 2026.6 ($(goose --version 2>/dev/null | head -n 1)) ==="
