#!/bin/bash
# 段階2の2-3(後半): Mesa を作り終えたあと、LLVM と SPIRV の「作るときだけ要るもの」を消す。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 02-3-llvm-prune.sh (先に 02-3-mesa)
#
# なぜ(2026-12-12): Mesa の GPU ドライバ(libgallium)が実行のときに使うのは、libLLVM.so.22.1 と libSPIRV-Tools.so だけ。
# clang、llvm のコマンド、静的ライブラリ(約 460 MB)、ヘッダー、CMake の設定、libclc、SPIRV-Headers、SPIRV-LLVM-Translator は、
# Mesa を作るときだけ要る。ISO と、更新で配るパッケージが大きくなるので、残さない。
#
# 残すもの(llvm と SPIRV-Tools のパッケージ):
#   /usr/lib/libLLVM.so*、/usr/lib/libLLVM-22.so   LLVM の共有ライブラリ(約 130 MB)
#   /usr/lib/libSPIRV-Tools*.so*                    SPIRV-Tools の共有ライブラリ
# 消すもの: 上の 2 つ以外の、llvm、SPIRV-Tools の全部と、SPIRV-Headers、SPIRV-LLVM-Translator、libclc の全部
#
# パッケージの記録(/var/lib/sashimono/track/*.list)も、消したファイルを外す(消したあとの状態のとおりに登録するため)。
# 消したあとで Mesa を作り直すときは、先にこの 5 つの完了の印(/var/lib/blfs-built/llvm-*、SPIRV-*、libclc-*)を消して、
# 02-3-llvm.sh から作り直す(Mesa を 02-3-mesa.sh だけでやり直すことはできない)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

T=/var/lib/sashimono/track
if [ -e "$DONE/llvm-prune" ]; then
  echo "--- skip: llvm-prune"
  exit 0
fi
[ -e "$DONE/mesa-26.1.7" ] || { echo "=== NG: build Mesa first (02-3-mesa.sh) ==="; exit 1; }
# Mesa が、残すライブラリだけで動くことを、消す前に確かめる(消したあとの検査は、下)
ldd /usr/lib/libgallium-*.so | grep -q "not found" && { echo "=== NG: libgallium has missing libraries before pruning ==="; exit 1; }

# prune 記録の名前の部分 残すファイルの正規表現(空なら、全部消す)
prune() {
  local name=$1 keep=$2 list p type
  list=$(ls $T/*-$name-*.list 2> /dev/null | head -n 1)
  [ -n "$list" ] || { echo "--- no track list for $name"; return 0; }
  while read -r type p; do
    case $type in
      f|l) if [ -z "$keep" ] || ! [[ "/$p" =~ $keep ]]; then rm -f "/$p"; fi ;;
    esac
  done < "$list"
  # 空になったフォルダーを、深いほうから消す
  grep '^d ' "$list" | cut -d' ' -f2- | awk '{print length($0) " " $0}' | sort -rn | cut -d' ' -f2- |
    while read -r p; do rmdir "/$p" 2> /dev/null || true; done
  # 残ったものだけを、記録に書き直す
  while read -r type p; do
    if [ -e "/$p" ] || [ -L "/$p" ]; then echo "$type $p"; fi
  done < "$list" > "$list.new"
  if grep -q '^[fl] ' "$list.new"; then mv "$list.new" "$list"; echo "--- pruned $name: $(grep -c '^[fl] ' "$list") files left"
  else rm -f "$list" "$list.new"; echo "--- removed $name"; fi
}

prune llvm '^/usr/lib/libLLVM(\.so.*|-22\.so)$'
prune SPIRV-Tools '^/usr/lib/libSPIRV-Tools[^/]*\.so[^/]*$'
prune SPIRV-Headers ''
prune SPIRV-LLVM-Translator ''
prune libclc ''
rm -rf /etc/clang

# 消したあとも、Mesa が動くこと
ldd /usr/lib/libgallium-*.so | grep -q "not found" && { echo "=== NG: libgallium lost a library by pruning ==="; exit 1; }
[ -e /usr/lib/libLLVM.so.22.1 ] || { echo "=== NG: libLLVM is gone ==="; exit 1; }
[ ! -e /usr/bin/clang ] || { echo "=== NG: clang is still there ==="; exit 1; }

touch "$DONE/llvm-prune"
echo
echo "=== ALL OK: LLVM pruned ==="
