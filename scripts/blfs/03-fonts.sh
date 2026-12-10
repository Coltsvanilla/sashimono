#!/bin/bash
# 段階2の3: 日本語フォント。起動した LFS で実行する: sudo bash 03-fonts.sh
# Noto CJK の日本語版(ライセンスは SIL OFL 1.1)を、配布元の固定した版から取得する。
# https://github.com/notofonts/noto-cjk
# 本にチェックサムがないので、取得したときの値で確認する。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

BASE=https://github.com/notofonts/noto-cjk/raw
FONTS=/usr/share/fonts/noto-cjk
track_begin      # パッケージ記録(docs/stage4-pacman.md)
install -d -m755 $FONTS

font() {  # font URL MD5
  fetch "$1" "$2"
  install -m644 "$SRC/${1##*/}" $FONTS/
  echo "=== OK: ${1##*/} ==="
}

font $BASE/Sans2.004/Sans/OTF/Japanese/NotoSansCJKjp-Regular.otf   6d57a40c6695bd46457315e2a9dc757a
font $BASE/Sans2.004/Sans/OTF/Japanese/NotoSansCJKjp-Bold.otf      64d01f4e75814352cc9dea68074f4067
font $BASE/Sans2.004/Sans/Mono/NotoSansMonoCJKjp-Regular.otf       1cec444898d6d6fe161fb2cdadf30c17
font $BASE/Serif2.003/Serif/OTF/Japanese/NotoSerifCJKjp-Regular.otf 94f3af6ea498e890bee3d1c6685d844a
font $BASE/Serif2.003/Serif/OTF/Japanese/NotoSerifCJKjp-Bold.otf    c01bdfa7738595835e500605f80a8d0c

# 英数字は DejaVu、日本語は Noto を使う順番にする
cat > /etc/fonts/local.conf << 'EOF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <alias>
    <family>sans-serif</family>
    <prefer><family>DejaVu Sans</family><family>Noto Sans CJK JP</family></prefer>
  </alias>
  <alias>
    <family>serif</family>
    <prefer><family>DejaVu Serif</family><family>Noto Serif CJK JP</family></prefer>
  </alias>
  <alias>
    <family>monospace</family>
    <prefer><family>DejaVu Sans Mono</family><family>Noto Sans Mono CJK JP</family></prefer>
  </alias>
</fontconfig>
EOF
chmod 644 /etc/fonts/local.conf
fc-cache -f

# 表示を確かめるための文章
install -d -m755 /usr/local/share
cat > /usr/local/share/ja-sample.txt << 'EOF'
日本語の表示テストです。
ひらがな カタカナ 漢字: 直 海 骨 今
英数字と記号: ABC abc 0123456789 !?#
EOF
chmod 644 /usr/local/share/ja-sample.txt

for pair in 'sans-serif:Noto Sans CJK JP' 'serif:Noto Serif CJK JP' 'monospace:Noto Sans Mono CJK JP'; do
  got=$(fc-match -f '%{family}' "${pair%%:*}:lang=ja")
  case $got in
    *"${pair#*:}"*) echo "${pair%%:*} (ja) -> $got" ;;
    *) echo "=== NG: ${pair%%:*} (ja) uses $got ==="; exit 1 ;;
  esac
done

echo
track_end "noto-cjk-fonts-2.004"
echo "=== ALL OK: Japanese fonts ==="
