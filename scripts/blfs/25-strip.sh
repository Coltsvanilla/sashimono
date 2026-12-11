#!/bin/bash
# BLFS で作ったプログラムとライブラリから、デバッグ情報を取り除く(BLFS の「Stripping One More Time」)。
# chroot の中で、ほかの BLFS が全部終わったあと(13-initramfs と 18-register の前)に実行する(build-all.sh が入る)。
#
# LFS の 8 章の終わりでは取り除くが、そのあとの BLFS のものは、デバッグ情報が付いたまま入る。
# 2026-12-10 に数えたら 2,896 個、合わせて 2.9GB あり、ISO が GitHub の上限(2GiB)を超えた。使う人には要らない。
#
# 元のファイルには、決して書き込まない。
# 最初の版は、取り除いた結果を「cat 一時ファイル > 元のファイル」で書き戻していた。
# この方法では、/usr/bin/cat 自身を処理した時点で、シェルが cat を空にしてから起動する。
# 空の cat は何もせずに成功を返すので、そのあとのファイルが次々と空になった(開発用のツリーで 192 個が壊れた)。
#
# 今の方法:
# - 取り除いた結果を、同じフォルダーの一時ファイルに作る
# - 中身が空でないこと、ELF であることを確かめる。違えば、その場で止める
# - 持ち主と権限(setuid を含む)を元から写し、mv(rename)で入れ替える。入れ替えは一瞬なので、
#   途中で使われている道具やライブラリも、壊れたり、半分だけの状態になったりしない
# - ハードリンク(Git は 1 つの中身に 150 個の名前)は、同じ中身を指す名前を全部探して、全部を新しい中身に付け替える。
#   名前が全部見つからないとき(探す範囲の外にもあるとき)は、触らない
# - 拡張属性(ケーパビリティなど)が付いたものは、写し損ねないように触らない
# - 次も触らない: 配布元のバイナリ(Firefox の /opt/firefox-*、VSCodium)、カーネルのモジュールとファームウェア、
#   チェックサムのファイル(.chk)を持つ NSS のライブラリ(書き換えると、自分の検査に通らなくなる)
# - デバッグ情報(.debug_info)が付いているものだけを扱う(LFS で取り除いたものは触らない)
# - 記録(track)は取らない(取り除いたファイルの持ち主を、変えないため)
#
# STRIP_DIRS で、探すフォルダーを変えられる(試験用。ふだんは指定しない)。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

DIRS=${STRIP_DIRS:-/usr/bin /usr/sbin /usr/lib /usr/libexec /opt}
for t in strip readelf getfattr od; do
  command -v $t > /dev/null || { echo "=== NG: $t is not installed ==="; exit 1; }
done

is_elf() { [ -s "$1" ] && [ "$(head -c 4 "$1" 2> /dev/null | od -An -tx1 | tr -d ' \n')" = 7f454c46 ]; }

# 一時ファイル $1 を、名前 $2 に置く(同じフォルダーの中で rename するので、一瞬で入れ替わる)
put() {
  local link
  link=$(mktemp "$(dirname "$2")/.sashimono-strip-link.XXXXXX") || return 1
  ln -f "$1" "$link" && mv -f "$link" "$2" || { rm -f "$link"; return 1; }
}

before=$(du -smc $DIRS 2> /dev/null | tail -n 1 | cut -f 1) || true
n=0; skipped=0
while IFS= read -r -d '' f; do
  [ -L "$f" ] && continue
  is_elf "$f" || continue
  # パイプにしない: grep -q が先に終わると readelf が SIGPIPE で終わり、pipefail のために
  # 「デバッグ情報なし」と見なされて、たまに取り除かれないファイルが出ていた
  grep -q '\.debug_info' <(readelf -S "$f" 2> /dev/null) || continue
  case $f in *.chk) continue ;; esac
  [ -e "${f%.so*}.chk" ] && continue
  if [ -n "$(getfattr --absolute-names -d -m - "$f" 2> /dev/null)" ]; then
    echo "skip (extended attributes): $f"; skipped=$((skipped + 1)); continue
  fi
  case $f in
    *.a|*.o)     mode=--strip-debug ;;
    *.so|*.so.*) mode=--strip-unneeded ;;
    *)           mode=--strip-all ;;
  esac

  # 同じ中身を指す名前を、全部集める
  links=$(stat -c %h "$f")
  names=()
  if [ "$links" -gt 1 ]; then
    while IFS= read -r -d '' g; do names+=("$g"); done < <(find $DIRS -xdev -samefile "$f" -print0 2> /dev/null | sort -z -u)
    if [ "${#names[@]}" -ne "$links" ]; then
      echo "skip (only ${#names[@]} of $links hard links found): $f"; skipped=$((skipped + 1)); continue
    fi
  else
    names=("$f")
  fi

  tmp=$(mktemp "$(dirname "$f")/.sashimono-strip.XXXXXX") || { echo "=== NG: mktemp failed next to $f ==="; exit 1; }
  if ! strip $mode -o "$tmp" "$f" 2> /dev/null; then
    rm -f "$tmp"; echo "skip (strip failed): $f"; skipped=$((skipped + 1)); continue
  fi
  is_elf "$tmp" || { rm -f "$tmp"; echo "=== NG: stripped copy of $f is empty or not ELF ==="; exit 1; }
  # chown は setuid を消すので、先に chown、あとで chmod
  chown --reference="$f" "$tmp" && chmod --reference="$f" "$tmp" && touch --reference="$f" "$tmp" \
    || { rm -f "$tmp"; echo "=== NG: could not copy owner/mode of $f ==="; exit 1; }
  for g in "${names[@]}"; do
    put "$tmp" "$g" || { rm -f "$tmp"; echo "=== NG: could not replace $g ==="; exit 1; }
  done
  rm -f "$tmp"
  is_elf "$f" || { echo "=== NG: $f is empty or not ELF after replacing ==="; exit 1; }
  [ "$(stat -c %h "$f")" -eq "$links" ] || { echo "=== NG: $f has $(stat -c %h "$f") links, expected $links ==="; exit 1; }
  n=$((n + 1))
done < <(find $DIRS -xdev \
           \( -path '/opt/firefox*' -o -path /usr/lib/vscodium \
              -o -path /usr/lib/modules -o -path /usr/lib/firmware \) -prune -o -type f -print0 2> /dev/null \
         | sort -z -u)
after=$(du -smc $DIRS 2> /dev/null | tail -n 1 | cut -f 1) || true

# 一時ファイルが残っていないこと
left=$(find $DIRS -xdev -name '.sashimono-strip*' 2> /dev/null | head -n 3) || true
[ -z "$left" ] || { echo "=== NG: temporary files left: $left ==="; exit 1; }

# 取り除いたあとも動くこと
if [ -z "$STRIP_DIRS" ]; then
  for c in "git --version" "python3 -c 'import ssl, sqlite3'" "gpg --version" "pacman --version" "curl --version" \
           "cat /dev/null" "grep -q x <<< x" "find /usr/bin -maxdepth 0"; do
    bash -c "$c" > /dev/null 2>&1 || { echo "=== NG: '$c' does not run after stripping ==="; exit 1; }
  done
fi
echo "=== ALL OK: stripped $n files (skipped $skipped), ${before}MB -> ${after}MB ==="
