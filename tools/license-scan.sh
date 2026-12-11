#!/bin/bash
# 同梱ソフトのライセンスを、ソースの tarball の中の COPYING や LICENSE から調べる。
# WSL2 の Debian で実行する(ビルドしたときのソースが $LFS/sources にある)。
#
#   bash tools/license-scan.sh              # docs/licenses.tsv と docs/licenses.md を作る(数分)
#   bash tools/license-scan.sh --markdown   # docs/licenses.tsv から docs/licenses.md だけ作り直す
#   bash tools/license-scan.sh --collect DIR # 文面のファイルを DIR/名前/ に取り出す(システムに入れるため。
#                                            # scripts/blfs/24-licenses.sh が使う。DIR/名前 がもうあれば、そのままにする)
#
# 判定は、ライセンスの文面を、決まった言い回しで探す簡単なもの(SPDX の識別子で出す)。
# 目安であって、法的な判断ではない。次の限界がある。
#   - 「or later」(その版以降)かどうかは、ソースの各ファイルの表記による。自動判定では区別しない
#   - 1 つのパッケージに複数のライセンスが入っているとき、全部を出す(どれが、どの部分かは分からない)
#   - 文面が見つからない、または言い回しが合わないものは「要確認」にする
#   - 手書きの対応表(manual 関数)は、配布元の説明を元に人が書いたもの。末尾に「(手書き)」と付く
set -uo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
SRCS=${SRCS:-/mnt/lfs-rebuild/sources}
TSV=${TSV:-$HERE/docs/licenses.tsv}
MD=${MD:-$HERE/docs/licenses.md}
JOBS=${JOBS:-$(nproc)}

# 文面から、ライセンスの識別子を、1 行に 1 つ出す(標準入力: ファイルの中身)
# GPL などは、「GNU ... Public License Version N」と続けて書かれた形だけ探す
# (GPL の文面は、他のライセンスの名前にも触れるので、名前だけで判定すると多く出すぎる)
classify() {
  local raw t; raw=$(cat)
  t=$(printf '%s' "$raw" | tr -d ',' | tr -s '[:space:]' ' ' | tr 'A-Z' 'a-z')
  has() { grep -qF -- "$1" <<< "$t"; }
  has "gnu affero general public license version 3" && echo AGPL-3.0
  has "gnu general public license version 3" && echo GPL-3.0
  has "gnu general public license version 2" && echo GPL-2.0
  has "gnu lesser general public license version 3" && echo LGPL-3.0
  has "gnu lesser general public license version 2.1" && echo LGPL-2.1
  has "gnu library general public license version 2" && echo LGPL-2.0
  grep -qE "gnu free documentation license version 1\.[123]" <<< "$t" && echo GFDL
  if has "apache license" && has "version 2.0 january 2004"; then echo Apache-2.0; fi
  has "mozilla public license version 2.0" && echo MPL-2.0
  has "mozilla public license version 1.1" && echo MPL-1.1
  if has "permission is hereby granted free of charge to any person obtaining a copy" || has "the mit license"; then echo MIT; fi
  if has "redistribution and use in source and binary forms"; then
    if has "neither the name"; then echo BSD-3-Clause; else echo BSD-2-Clause; fi
  fi
  if has "permission to use copy modify and/or distribute this software for any purpose with or without fee" \
     || has "permission to use copy modify and distribute this software for any purpose with or without fee"; then echo ISC; fi
  if has "permission to use copy modify distribute and sell this software and its documentation for any purpose is hereby granted without fee" \
     || has "permission to use copy modify and distribute this software and its documentation for any purpose and without fee is hereby granted"; then echo HPND; fi
  has "altered source versions must be plainly marked" && echo Zlib
  has "freetype project license" && echo FTL
  has "sil open font license" && echo OFL-1.1
  has "python software foundation license" && echo PSF-2.0
  has "artistic license" && echo Artistic
  has "this is free and unencumbered software released into the public domain" && echo Unlicense
  has "creative commons zero" && echo CC0-1.0
  has "unicode license" && echo Unicode
  has "the openssl license" && echo OpenSSL
  # 新しいソースは、SPDX の識別子を書いている
  printf '%s' "$raw" | grep -ohE 'SPDX-License-Identifier: *[A-Za-z0-9.+() -]+' 2> /dev/null \
    | sed 's/SPDX-License-Identifier: *//' | tr -s ' ()' '\n' | grep -vxE 'AND|OR|WITH|' | grep -E '^[A-Za-z0-9.+-]+$' | head -n 20
  true
}

# tarball の名前から「名前 版」を出す
name_ver() {
  local f base
  f=$(basename "$1")
  base=${f%.tar.*}; base=${base%.tgz}
  if [[ $base == *.orig ]]; then base=${base%.orig}; base=${base/_/-}; fi   # Debian 形式(fakeroot_1.37.1.1.orig)は、名前-版 の形にそろえる
  if [[ $base =~ ^(.+)-([0-9v][0-9A-Za-z._+~-]*)$ ]]; then echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"; else echo "$base -"; fi
}

# 浅い所(深さ 3 まで)の、ライセンスらしい名前のファイル(標準入力: tarball の中の一覧)
license_files() {
  awk -F/ 'NF<=3' | grep -iE '(^|/)(copying|licen[cs]e|copyright|unlicense|notice)[^/]*$' | grep -v '/$' | head -n 40
}

# 1 つの tarball から、文面のファイル(と LICENSES/ の中)を、DIR/名前/ に取り出す。
# プログラムのソース(license.c など)と画像は除く。DIR/名前 がもうあれば(ビルドで入れたものなど)、何もしない
collect_one() {
  local a=$1 dir=$2 name ver tmp
  read -r name ver <<< "$(name_ver "$a")"
  [ -e "$dir/$name" ] && return 0
  tmp=$(mktemp -d)
  tar -tf "$a" 2> /dev/null > "$tmp/all"
  { license_files < "$tmp/all"; grep -E '^[^/]+/LICENSES/.+[^/]$' "$tmp/all"; } \
    | grep -viE '\.(c|h|cc|cpp|py|pl|pm|js|ts|go|rs|rb|java|sh|am|m4|png|svg)$' | sort -u > "$tmp/list"
  if [ -s "$tmp/list" ]; then
    mkdir -p "$tmp/x"
    tar -xf "$a" -C "$tmp/x" --strip-components=1 --no-same-owner -T "$tmp/list" 2> /dev/null
    # 中身のあるファイルだけ残す(リンクは本体にする)
    if [ -n "$(find "$tmp/x" -type f -size +0 -print -quit)" ]; then
      mkdir -p "$dir/$name"
      cp -rL --no-preserve=ownership "$tmp/x/." "$dir/$name/" 2> /dev/null
      find "$dir/$name" -type d -exec chmod 755 {} + ; find "$dir/$name" -type f -exec chmod 644 {} +
    fi
  fi
  rm -rf "$tmp"
}

# 1 つの tarball を調べて、1 行(TSV)を出す: 名前 版 ライセンス 文面のファイル
scan_one() {
  local a=$1 name ver tmp lic names ids
  read -r name ver <<< "$(name_ver "$a")"
  tmp=$(mktemp -d)
  tar -tf "$a" 2> /dev/null > "$tmp/all"
  license_files < "$tmp/all" > "$tmp/list"
  # LICENSES/ の中のファイル名は、そのまま SPDX の識別子(preferred/ の中も含める)
  ids=$(grep -E '^[^/]+/LICENSES/(preferred/)?[^/]+$' "$tmp/all" | sed -E 's|.*/||; s/\.txt$//' | grep -vE '^(LicenseRef-|README)' | sort -u | tr '\n' ',' | sed 's/,$//')
  if [ -s "$tmp/list" ]; then
    mkdir "$tmp/x"
    tar -xf "$a" -C "$tmp/x" -T "$tmp/list" 2> /dev/null
    names=$(sed 's|^[^/]*/||' "$tmp/list" | tr '\n' ',' | sed 's/,$//')
    lic=$(find "$tmp/x" -type f -print0 | xargs -0 head -q -c 400000 2> /dev/null | tr -d '\0' | classify | sort -u | tr '\n' ',' | sed 's/,$//')
  else
    names=
    lic=
  fi
  [ -n "$ids" ] && lic=${lic:+$lic,}$ids
  rm -rf "$tmp"
  printf '%s\t%s\t%s\t%s\n' "$name" "$ver" "${lic:-要確認}" "${names:--}"
}

# 手書きの対応表: 名前 → ライセンス。先頭が ! のものは、自動判定より優先する(そうでないものは、要確認のときだけ使う)
manual() {
  case $1 in
    '!linux')                  echo "GPL-2.0-only WITH Linux-syscall-note" ;;
    '!firefox')                echo "MPL-2.0(Mozilla の公式バイナリ。第三者の部品は別)" ;;
    '!nspr'|'!nss')            echo "MPL-2.0" ;;   # MPL 2.0 の文面が GPL などの名前を挙げるので、自動では多く出る
    '!mozc')                   echo "BSD-3-Clause AND Apache-2.0 AND BSD-2-Clause AND MIT AND NAIST-2003(部品と辞書のデータごとに違う。ほかに沖縄の辞書と郵便番号のデータ。data/installer/credits_en.html)" ;;
    '!qtbase')                 echo "LGPL-3.0-only OR GPL-2.0-only OR GPL-3.0-only(Qt のオープンソース版。同梱の部品は別。LICENSES/)" ;;
    '!vscodium')               echo "MIT(VSCodium の配布元のバイナリ。Electron、Chromium などの部品は LICENSES.chromium.html と ThirdPartyNotices.txt)" ;;
    '!linux-firmware')         echo "再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は Wi-Fi の分だけを入れる。WHENCE と LICENSES/)" ;;
    '!linux-firmware-gpu')     echo "再配布可のバイナリ(自由なソフトウェアではない。ファイルごとに条件が違う。Sashimono は GPU の分(Intel の i915 と xe、AMD の amdgpu と radeon、NVIDIA の小さいもの)だけを入れる。WHENCE と LICENSES/。LICENSE.i915、LICENSE.xe、LICENSE.amdgpu、LICENSE.radeon、LICENCE.nvidia)" ;;
    '!llvm')                   echo "Apache-2.0 WITH LLVM-exception(Mesa が使う libLLVM だけを入れる。clang、コマンド、ヘッダーは入れない。LICENSE.TXT)" ;;
    '!libnl')                  echo "LGPL-2.1-only" ;;   # COPYING は LGPL 2.1 の文面。その中に GPL の名前が出るので、自動では GPL も出る
    wpa_supplicant)            echo "BSD-3-Clause(COPYING と README)" ;;
    '!goose')                echo "Apache-2.0(同梱の TinyCC は LGPL-2.1-or-later)" ;;
    '!glib')                   echo "LGPL-2.1-or-later" ;;
    '!git-manpages')           echo "GPL-2.0-only(Git の文書から作ったもの。文面は git の tarball の COPYING)" ;;
    '!freetype')               echo "FTL OR GPL-2.0-or-later" ;;
    '!perl')                   echo "Artistic-1.0-Perl OR GPL-1.0-or-later" ;;
    encodings)                 echo "Public-Domain(COPYING)" ;;
    font-adobe-utopia-type1)   echo "Adobe-Utopia(Adobe の著作権表示と、Utopia が Adobe の登録商標である表示を残す)" ;;
    font-alias)                echo "Cronyx(著作権表示と条件を残す)" ;;
    font-ibm-type1)            echo "IBM Courier の許諾(再配布と販売を許す。無保証。COPYING)" ;;
    iana-etc)                  echo "ライセンスの文面なし(IANA が公開している、プロトコルとサービスの番号の登録データ)" ;;
    lua)                       echo "MIT" ;;
    vim)                       echo "Vim" ;;
    tzdata*)                   echo "Public-Domain" ;;
    expect*)                   echo "Public-Domain" ;;
    tcl*)                      echo "TCL(BSD 風)" ;;
    ninja)                     echo "Apache-2.0" ;;
    libdrm)                    echo "MIT" ;;
    mesa)                      echo "MIT(ドライバごとに別の表記もある)" ;;
    pulseaudio)                echo "LGPL-2.1-or-later" ;;
    systemd-man-pages)         echo "LGPL-2.1-or-later" ;;
    libcanberra)               echo "LGPL-2.1-or-later" ;;
    sound-theme-freedesktop)   echo "GPL-2.0-or-later, CC-BY-3.0, CC-BY-SA(音ごとに違う。CREDITS)" ;;
  esac
}
export -f scan_one classify name_ver license_files collect_one

# ソースの tarball の一覧(LFS と BLFS)
tarballs() {
  for d in "$SRCS" "$SRCS/blfs"; do
    [ -d "$d" ] && find "$d" -maxdepth 1 -type f \( -name '*.tar.*' -o -name '*.tgz' \) -printf '%p\n'
  done | sort | grep -vE '/(SPIRV-Headers|SPIRV-LLVM-Translator|libclc)-[0-9]'   # Mesa を作るときだけ使い、できあがりには入れないもの(02-3-llvm-prune.sh)
}

if [ "${1:-}" = --collect ]; then
  dir=${2:?"usage: license-scan.sh --collect DIR"}
  mkdir -p "$dir"
  tarballs | xargs -P "$JOBS" -I{} bash -c 'collect_one "$1" "$2"' _ {} "$dir"
  echo ">>> $(find "$dir" -mindepth 1 -maxdepth 1 -type d | wc -l) directories in $dir"
  exit 0
fi

if [ "${1:-}" != --markdown ]; then
  [ -d "$SRCS" ] || { echo "no sources in $SRCS"; exit 1; }
  echo ">>> scanning (jobs=$JOBS) ..."
  tarballs | xargs -P "$JOBS" -I{} bash -c 'scan_one "$1"' _ {} | sort -u > "$TSV.tmp"
  {
    while IFS=$'\t' read -r name ver lic files; do
      m=$(manual "!$name"); [ -n "$m" ] && { lic="$m (手書き)"; }
      if [ -z "$m" ] && [ "$lic" = 要確認 ]; then
        m=$(manual "$name"); [ -n "$m" ] && lic="$m (手書き)"
      fi
      printf '%s\t%s\t%s\t%s\n' "$name" "$ver" "$lic" "$files"
    done < "$TSV.tmp"
    # tarball ではないもの(フォント、データ)は、配布元の表記を手で書く
    printf 'NotoCJK-fonts\t2.004\tOFL-1.1 (手書き)\t(Noto CJK のフォント。SIL Open Font License)\n'
    printf 'vscode-language-pack-ja\t1.131.0\tMIT (手書き)\t(VSCodium の日本語の言語パック。Open VSX の MS-CEINTL.vscode-language-pack-ja)\n'
    printf 'UCD\t-\tUnicode (手書き)\t(Unicode の文字データ。ibus が使う)\n'
  } | sort -u > "$TSV"
  rm -f "$TSV.tmp"
  echo ">>> $(wc -l < "$TSV") packages -> $TSV"
fi

# --- Markdown -------------------------------------------------------------
[ -s "$TSV" ] || { echo "no $TSV"; exit 1; }
total=$(wc -l < "$TSV")
unknown=$(awk -F'\t' '$3=="要確認"' "$TSV" | wc -l)
{
  echo "# 同梱ソフトのライセンス"
  echo
  echo "\`tools/license-scan.sh\` が、ビルドに使ったソース(LFS と BLFS の tarball)の中の COPYING や LICENSE の文面から、機械的に調べた一覧。"
  echo "**目安であって、法的な判断ではない**(「or later」の区別は、SPDX の識別子があるものだけ。複数のライセンスが入っているときは、全部を並べている)。"
  echo "「(手書き)」は、自動で判定できなかったものを、配布元の説明を元に人が書いたもの。"
  echo "公開する前に、特に「要確認」と、末尾の「個別の注意」を、人が確かめる。"
  echo
  echo "全 $total 件のうち、文面から判定できなかったもの(要確認): $unknown 件。"
  echo
  echo "## ライセンスごとの件数"
  echo
  echo "| ライセンス | 件数 |"
  echo "|---|---|"
  awk -F'\t' '{gsub(/ \(手書き\)/,"",$3); n=split($3,a,","); for(i=1;i<=n;i++) c[a[i]]++} END {for(k in c) printf "| %s | %d |\n", k, c[k]}' "$TSV" | sort -t'|' -k3 -nr
  echo
  echo "## 要確認(文面が見つからない、または判定できない)"
  echo
  awk -F'\t' '$3=="要確認" {printf "- %s %s\n", $1, $2}' "$TSV"
  echo
  echo "## 一覧"
  echo
  echo "| パッケージ | 版 | ライセンス(自動判定) | 見つけた文面 |"
  echo "|---|---|---|---|"
  awk -F'\t' '{printf "| %s | %s | %s | %s |\n", $1, $2, $3, $4}' "$TSV"
  if [ -f "$HERE/docs/licenses-notes.md" ]; then echo; cat "$HERE/docs/licenses-notes.md"; fi
} > "$MD"
echo ">>> $MD"
