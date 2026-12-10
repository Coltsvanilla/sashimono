#!/bin/bash
# 同梱ソフトのライセンスの文面と一覧を、システムに入れる(公開するときの条件。docs/publish-plan.md)。
# chroot の中で、ほかの BLFS が全部終わったあと(18-register の前)に実行する(build-all.sh が入る)。
# ビルドに使ったソースの tarball(/sources、/sources/blfs)から、文面を取り出す。
#
#   /usr/share/licenses/名前/        各ソフトのソースにあった COPYING、LICENSE、LICENSES/ など
#                                     (ビルドで入れたもの、例えば vscodium、mozc は、そのまま)
#   /usr/share/licenses/sashimono/   Sashimono 自身(スクリプトや設定)の LICENSE(MIT)
#   /usr/share/doc/sashimono/        同梱ソフトのライセンスの一覧(tools/license-scan.sh が作った licenses.md と .tsv)
#
# 本(LFS、BLFS)にはない。LFS の本は、ライセンスの文面を入れる手順を持たないので、Sashimono で足した。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

D=/sources/distro-docs     # scripts/lfs/lib.sh の sync_scripts がリポジトリから写す
C=/sources/config
for f in license-scan.sh licenses.md licenses.tsv LICENSE; do
  [ -f $D/$f ] || { echo "=== NG: $D/$f is missing (run through build-all.sh) ==="; exit 1; }
done
VER=$(. $C/distro.conf; echo "${DISTRO_VERSION:-0}")

# tarball ではないもの: Noto CJK のフォント(SIL OFL 1.1。フォントと同じ版のタグから)
fetch https://github.com/notofonts/noto-cjk/raw/Sans2.004/LICENSE 55719faa0112708e946b820b24b14097 noto-cjk-Sans2.004-LICENSE

track_begin      # パッケージ記録(docs/stage4-pacman.md)
SRCS=/sources JOBS=$(nproc) bash $D/license-scan.sh --collect /usr/share/licenses
install -Dm644 $SRC/noto-cjk-Sans2.004-LICENSE /usr/share/licenses/noto-cjk-fonts/LICENSE
install -Dm644 $C/licenses/unicode-LICENSE.txt /usr/share/licenses/unicode-ucd/LICENSE.txt
install -Dm644 $C/licenses/vscode-language-pack-ja-LICENSE.md /usr/share/licenses/vscode-language-pack-ja/LICENSE.md
install -Dm644 $D/LICENSE /usr/share/licenses/sashimono/LICENSE
install -Dm644 $D/licenses.md /usr/share/doc/sashimono/licenses.md
install -Dm644 $D/licenses.tsv /usr/share/doc/sashimono/licenses.tsv
track_end "sashimono-licenses-$VER"

n=$(find /usr/share/licenses -mindepth 1 -maxdepth 1 -type d | wc -l)
[ "$n" -gt 250 ] || { echo "=== NG: only $n directories in /usr/share/licenses ==="; exit 1; }
for d in linux glibc gcc bash coreutils noto-cjk-fonts sashimono; do
  [ -n "$(ls -A /usr/share/licenses/$d 2> /dev/null)" ] || { echo "=== NG: no license text for $d ==="; exit 1; }
done
echo "=== ALL OK: license texts for $n packages in /usr/share/licenses, list in /usr/share/doc/sashimono ==="
