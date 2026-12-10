#!/bin/bash
# リポジトリの中の、パッケージとデータベースに、分離署名(.sig)をつける。ビルド用のホスト(WSL2 の Debian)で動かす。
# 署名の鍵(秘密鍵)は、ホストの /root/.sashimono-keys/gnupg だけにあり、ISO にもリポジトリにも入れない。
# 鍵がなければ、作る(パスワードなし。ホストの root だけが読める)。配るのは公開鍵(config/pacman/keyring/)だけ。
#
#   bash tools/sign-repo.sh /path/to/repo      (repo の中の *.pkg.tar.zst と sashimono.db / sashimono.files に署名する)
#   bash tools/sign-repo.sh --export           (公開鍵と信頼の一覧を config/pacman/keyring/ に書き出す)
set -eu
export GNUPGHOME=${SASHIMONO_GNUPGHOME:-/root/.sashimono-keys/gnupg}
HERE=$(dirname "$(readlink -f "$0")")
UID_NAME="Sashimono Package Signing <packages@sashimono.invalid>"

command -v gpg > /dev/null || { echo "gpg がありません (apt-get install gnupg)"; exit 1; }
mkdir -p "$GNUPGHOME"; chmod 700 "$GNUPGHOME"
if ! gpg --list-secret-keys "$UID_NAME" > /dev/null 2>&1; then
  echo "--- 署名の鍵を新しく作ります"
  gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "$UID_NAME" ed25519 sign never
fi
FPR=$(gpg --with-colons --list-secret-keys "$UID_NAME" | awk -F: '/^fpr/{print $10; exit}')

if [ "${1:-}" = "--export" ]; then
  K="$HERE/../config/pacman/keyring"; mkdir -p "$K"
  gpg --export "$FPR" > "$K/sashimono.gpg"
  echo "$FPR:4:" > "$K/sashimono-trusted"
  : > "$K/sashimono-revoked"
  echo "公開鍵を書き出しました: $FPR"
  exit 0
fi

REPO=${1:?usage: sign-repo.sh REPO_DIR | --export}
cd "$REPO"
sign() { rm -f "$1.sig"; gpg --batch --quiet --pinentry-mode loopback --passphrase '' --detach-sign --no-armor -u "$FPR" -o "$1.sig" "$1"; }
n=0
for f in *.pkg.tar.zst; do [ -e "$f" ] || continue; sign "$f"; n=$((n+1)); done
for f in sashimono.db.tar.zst sashimono.files.tar.zst; do [ -e "$f" ] || continue; sign "$f"; done
# pacman は sashimono.db / sashimono.files(.sig)という名前でも探す
[ -e sashimono.db.tar.zst ]    && { ln -sf sashimono.db.tar.zst sashimono.db; ln -sf sashimono.db.tar.zst.sig sashimono.db.sig; }
[ -e sashimono.files.tar.zst ] && { ln -sf sashimono.files.tar.zst sashimono.files; ln -sf sashimono.files.tar.zst.sig sashimono.files.sig; }
echo "署名しました: パッケージ $n 個とデータベース ($FPR)"
