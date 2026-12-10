#!/bin/bash
# 署名の鍵(/root/.sashimono-keys)を、パスワードで暗号化して、バックアップのファイルにする。WSL2 の Debian の root で実行する。
# パスワードは、この端末で、作るとき(と、その確かめ)と、最後の確かめのときに入力する。チャットやファイルには書かない。
#
#   bash tools/backup-keys.sh 出力先のフォルダ
#
# 出力先には、次の 3 つができる。これを USB メモリ 2 本に写し、別々の場所に保管する(docs/stage4-pacman.md の「鍵のバックアップ」)。
#   sashimono-keys-日付.tar.gpg      署名の鍵(gnupg/)と、前の仕組みの鍵(update.key)。AES256 で暗号化
#   sashimono-revoke-日付.asc.gpg    失効の証明書(鍵が漏れたときに、その鍵を使えなくする宣言)。同じく暗号化
#   README-sashimono-keys.txt        鍵の指紋と、戻し方(秘密ではない)
#
# USB メモリを WSL から使うには、例えば E: なら: mkdir -p /mnt/e && mount -t drvfs E: /mnt/e
# OneDrive の中(このリポジトリの場所など)には、出力しないこと(クラウドに上がる)。
set -eu
KEYS=${SASHIMONO_KEYS:-/root/.sashimono-keys}
OUT=${1:?usage: backup-keys.sh 出力先のフォルダ}
case "$(readlink -f "$OUT")" in *OneDrive*) echo "OneDrive の中には出力しません: $OUT"; exit 1;; esac
[ -d "$KEYS/gnupg" ] || { echo "鍵がありません: $KEYS/gnupg"; exit 1; }
mkdir -p "$OUT"
D=$(date +%Y%m%d)
export GNUPGHOME=$KEYS/gnupg
FPR=$(gpg --with-colons --list-secret-keys | awk -F: '/^fpr/{print $10; exit}')
[ -n "$FPR" ] || { echo "秘密鍵が見つかりません"; exit 1; }

# 暗号化は、鍵の束とは別の、一時的な gnupg の場所で行う(パスワードを、鍵の束の agent に覚えさせない)
TMPG=$(mktemp -d); chmod 700 $TMPG
trap 'gpgconf --homedir $TMPG --kill all 2>/dev/null; rm -rf $TMPG' EXIT
PASS_OPT=(--pinentry-mode loopback)
[ -n "${SASHIMONO_BACKUP_PASSFILE:-}" ] && PASS_OPT+=(--passphrase-file "$SASHIMONO_BACKUP_PASSFILE")   # 試験用だけ
enc() { gpg --homedir $TMPG --batch --yes "${PASS_OPT[@]}" --symmetric --cipher-algo AES256 -o "$2" "$1"; }

echo ">>> 署名の鍵を暗号化します。パスワードを決めて、入力してください(確かめのため、もう一度聞かれることがある)"
tar -C "$KEYS" --exclude='S.*' --exclude='*.lock' --exclude='random_seed' -cf $TMPG/keys.tar .
if [ -n "${SASHIMONO_BACKUP_PASSFILE:-}" ]; then
  enc $TMPG/keys.tar "$OUT/sashimono-keys-$D.tar.gpg"
else
  gpg --homedir $TMPG --yes --pinentry-mode loopback --symmetric --cipher-algo AES256 -o "$OUT/sashimono-keys-$D.tar.gpg" $TMPG/keys.tar
fi
REV=$KEYS/gnupg/openpgp-revocs.d/$FPR.rev
if [ -f "$REV" ]; then
  echo ">>> 失効の証明書を暗号化します(同じパスワードでよい)"
  if [ -n "${SASHIMONO_BACKUP_PASSFILE:-}" ]; then enc "$REV" "$OUT/sashimono-revoke-$D.asc.gpg"
  else gpg --homedir $TMPG --yes --pinentry-mode loopback --symmetric --cipher-algo AES256 -o "$OUT/sashimono-revoke-$D.asc.gpg" "$REV"; fi
fi
rm -f $TMPG/keys.tar

cat > "$OUT/README-sashimono-keys.txt" << EOF
Sashimono の署名の鍵のバックアップ($D に作成)

鍵の指紋: $FPR
  (Sashimono に入っている公開鍵 config/pacman/keyring/sashimono-trusted と同じであること)

ファイル
  sashimono-keys-$D.tar.gpg     /root/.sashimono-keys の中身(gnupg/ と update.key)。パスワードで暗号化
  sashimono-revoke-$D.asc.gpg   失効の証明書。パスワードで暗号化

戻し方(WSL2 の Debian の root で)
  gpg --pinentry-mode loopback -d sashimono-keys-$D.tar.gpg > /tmp/k.tar
  mkdir -p /root/.sashimono-keys && tar -C /root/.sashimono-keys -xf /tmp/k.tar && rm /tmp/k.tar
  chmod 700 /root/.sashimono-keys /root/.sashimono-keys/gnupg
  GNUPGHOME=/root/.sashimono-keys/gnupg gpg --list-secret-keys     (指紋が上と同じか確かめる)

鍵が漏れたときは、失効の証明書を使って、新しい鍵に取り替える(docs/stage4-pacman.md)。
EOF

echo ">>> 確かめ: 暗号化したファイルを、もう一度パスワードを入れて開けます(覚えているかの確認)"
if [ -n "${SASHIMONO_BACKUP_PASSFILE:-}" ]; then
  gpg --homedir $TMPG --batch "${PASS_OPT[@]}" -d "$OUT/sashimono-keys-$D.tar.gpg" 2>/dev/null > $TMPG/check.tar
else
  gpgconf --homedir $TMPG --kill all 2>/dev/null   # 覚えたパスワードを忘れさせてから開ける
  gpg --homedir $TMPG --pinentry-mode loopback -d "$OUT/sashimono-keys-$D.tar.gpg" 2>/dev/null > $TMPG/check.tar
fi
mkdir $TMPG/check && tar -C $TMPG/check -xf $TMPG/check.tar
GOT=$(GNUPGHOME=$TMPG/check/gnupg gpg --with-colons --list-secret-keys 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')
gpgconf --homedir $TMPG/check/gnupg --kill all 2>/dev/null || true
if [ "$GOT" = "$FPR" ]; then
  echo "=== OK: バックアップを作り、開けて、秘密鍵が入っていることを確かめました ($FPR) ==="
else
  echo "=== NG: 開けたバックアップに、秘密鍵が見つかりません ==="; exit 1
fi
ls -l "$OUT"
echo "このフォルダの 3 つのファイルを、USB メモリ 2 本に写してください。パスワードは、鍵とは別の場所に控えてください。"
