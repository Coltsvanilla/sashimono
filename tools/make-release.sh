#!/bin/bash
# 公開する ISO と、その確かめ方のファイルを作る(docs/publish-plan.md の段階 3)。ビルド用のホスト(WSL2 の Debian)の root で動かす。
#
#   bash tools/make-release.sh ISO OUTDIR
#
# OUTDIR に次を作る(README の「ダウンロードを確かめる」と同じ名前)
#   sashimono-<版>-x86_64.iso      ISO(名前を付けて写す)
#   SHA256SUMS                     ISO と公開鍵の sha256
#   SHA256SUMS.sig                 SHA256SUMS の分離署名(パッケージと同じ鍵。tools/sign-repo.sh)
#   sashimono-signing-key.asc      署名の公開鍵(ASCII)
# 最後に、公開鍵だけを入れた空の鍵束で、使う人と同じ手順で確かめる。
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
ISO=${1:?usage: make-release.sh ISO OUTDIR}
OUT=${2:?usage: make-release.sh ISO OUTDIR}
export GNUPGHOME=${SASHIMONO_GNUPGHOME:-/root/.sashimono-keys/gnupg}
UID_NAME="Sashimono Package Signing <packages@sashimono.invalid>"

[ -f "$ISO" ] || { echo "=== NG: no ISO: $ISO ==="; exit 1; }
gpg --list-secret-keys "$UID_NAME" > /dev/null 2>&1 || { echo "=== NG: the signing key is not in $GNUPGHOME ==="; exit 1; }
FPR=$(gpg --with-colons --list-secret-keys "$UID_NAME" | awk -F: '/^fpr/{print $10; exit}')
VER=$(. "$HERE/config/distro.conf"; echo "$DISTRO_VERSION")
NAME=sashimono-$VER-x86_64.iso

mkdir -p "$OUT"
cd "$OUT"
rm -f "$NAME" SHA256SUMS SHA256SUMS.sig sashimono-signing-key.asc
cp "$ISO" "$NAME"
gpg --armor --export "$FPR" > sashimono-signing-key.asc
sha256sum "$NAME" sashimono-signing-key.asc > SHA256SUMS
gpg --batch --quiet --pinentry-mode loopback --passphrase '' --detach-sign --no-armor -u "$FPR" -o SHA256SUMS.sig SHA256SUMS

# 使う人と同じ手順で確かめる(公開鍵だけの、空の鍵束)
t=$(mktemp -d)
GNUPGHOME=$t gpg --batch --quiet --import sashimono-signing-key.asc
GNUPGHOME=$t gpg --batch --status-fd 1 --verify SHA256SUMS.sig SHA256SUMS 2> /dev/null | grep -q "VALIDSIG $FPR" \
  || { rm -rf "$t"; echo "=== NG: the signature does not verify ==="; exit 1; }
rm -rf "$t"
sha256sum -c SHA256SUMS > /dev/null || { echo "=== NG: SHA256SUMS does not match ==="; exit 1; }
echo "=== OK: $OUT/$NAME ($(stat -c %s "$NAME") bytes), SHA256SUMS signed by $FPR ==="
