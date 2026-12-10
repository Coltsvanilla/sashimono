#!/bin/bash
# ISO と一緒に公開する「対応するソース」を集める(GPL などで、バイナリを配るときに要る。docs/licenses.md の末尾)。
# WSL2 の Debian で実行する(ビルドしたときのソースが $LFS/sources にある)。
#
#   bash tools/make-source-bundle.sh              # /mnt/sashimono-sources に集める
#   OUT=/mnt/foo bash tools/make-source-bundle.sh
#
# 集めるもの
#   - LFS と BLFS で取得した tarball とパッチ(ビルドに使ったものそのまま)
#   - フォントなどの配布ファイル(.otf、.zip)
#   - repo-commit.txt: ISO を作ったときの、このリポジトリのコミット
#   - sashimono-build-scripts.tar.gz: スクリプトと設定そのもの(scripts、config、tools、docs)
#   - SHA256SUMS: 全ファイルのチェックサム
# 同じファイルシステムなら、ハードリンクで集めるので、容量も時間もほとんどかからない。
set -euo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
SRCS=${SRCS:-/mnt/lfs-rebuild/sources}
OUT=${OUT:-/mnt/sashimono-sources}
[ -d "$SRCS" ] || { echo "no sources in $SRCS"; exit 1; }

rm -rf "$OUT"
mkdir -p "$OUT/lfs" "$OUT/blfs"
for pair in "$SRCS:$OUT/lfs" "$SRCS/blfs:$OUT/blfs"; do
  from=${pair%%:*}; to=${pair#*:}
  find "$from" -maxdepth 1 -type f \( -name '*.tar.*' -o -name '*.tgz' -o -name '*.patch' -o -name '*.otf' -o -name '*.zip' \) -print0 \
    | while IFS= read -r -d '' f; do ln "$f" "$to/" 2> /dev/null || cp "$f" "$to/"; done
done

# コミット ID は、git が無くても読めるように、.git から直接取る(WSL の Debian には git を入れていない)。
# 未コミットの変更があるかは、ここでは分からない。公開の前に、Windows 側で git status を確かめる。
head=$(cat "$HERE/.git/HEAD" 2> /dev/null || true)
if [[ $head == ref:* ]]; then
  ref=${head#ref: }
  commit=$(cat "$HERE/.git/$ref" 2> /dev/null || grep " $ref\$" "$HERE/.git/packed-refs" 2> /dev/null | cut -d' ' -f1)
else
  commit=$head
fi
[ -n "$commit" ] || { echo "=== NG: could not read the commit of $HERE ==="; exit 1; }
echo "$commit" > "$OUT/repo-commit.txt"
cp "$HERE/docs/licenses.md" "$OUT/" 2> /dev/null || true
# スクリプトと設定そのもの(公開用のリポジトリは履歴を新しくするので、コミット ID だけでは辿れない)
tar --sort=name --owner=0 --group=0 --numeric-owner -czf "$OUT/sashimono-build-scripts.tar.gz" \
    -C "$HERE" --exclude=.git scripts config tools docs LICENSE README.md
( cd "$OUT" && find lfs blfs sashimono-build-scripts.tar.gz -type f -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS )

echo ">>> $(find "$OUT/lfs" "$OUT/blfs" -type f | wc -l) files, $(du -shL "$OUT" | cut -f1) -> $OUT"
echo ">>> repo commit: $(head -n 1 "$OUT/repo-commit.txt")"
