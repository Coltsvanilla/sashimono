#!/bin/bash
# 段階4: 新しいユーザーの標準の設定。起動した LFS でも、chroot の中でも実行できる: sudo bash 12-defaults.sh
#   - Xfce のパネルの標準に、音量プラグインを足す(時計や通知領域の並びに入る)
#   - キーボードの標準を日本語配列(jp106)にする(/etc/X11/xorg.conf.d/00-keyboard.conf)
#   - /etc/skel: 新しく作るユーザーのホームに入るファイル(bash の設定、startx 用の .xinitrc)
# すでにあるユーザーのホームは変わらない。パネルを標準に戻すには、~/.config/xfce4/panel を消して入り直す。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

PANEL=/etc/xdg/xfce4/panel/default.xml
[ -f "$PANEL" ] || { echo "Run 04-3-xfce.sh first"; exit 1; }
[ -e /usr/lib/xfce4/panel/plugins/libpulseaudio-plugin.so ] || { echo "Run 06-2-audio.sh first"; exit 1; }

# 音量プラグイン(plugin-19)を、上のパネル(panel-1)の通知領域(plugin-6)のすぐ後ろに入れる
if ! grep -q 'value="pulseaudio"' "$PANEL"; then
  sed -i '/<property name="panel-1"/,/<\/property>$/ s|^\(\s*\)<value type="int" value="6"/>|&\n\1<value type="int" value="19"/>|' "$PANEL"
  sed -i 's|^\(\s*\)<property name="plugin-10" type="string" value="actions"/>|&\n\1<property name="plugin-19" type="string" value="pulseaudio"/>|' "$PANEL"
  grep -q '<value type="int" value="19"/>' "$PANEL" || { echo "=== NG: could not add the plugin id ==="; exit 1; }
  grep -q 'plugin-19' "$PANEL" || { echo "=== NG: could not add the plugin ==="; exit 1; }
fi

# キーボードは日本語配列(JIS、106/109 キー)を標準にする(2026-12-10)。ログイン画面と Xfce と ibus(システムの配列に従う設定)に効く。
# 英語配列の機械では、Xfce の「設定」→「キーボード」→「レイアウト」で変える
install -dm755 /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/00-keyboard.conf << 'EOF'
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "jp"
    Option "XkbModel" "jp106"
EndSection
EOF
chmod 644 /etc/X11/xorg.conf.d/00-keyboard.conf

install -dm755 /etc/skel
cat > /etc/skel/.bash_profile << 'EOF'
# ログインシェルでも、.bashrc を読む
[ -r ~/.bashrc ] && . ~/.bashrc
EOF
cat > /etc/skel/.bashrc << 'EOF'
# ~/.bashrc
case $- in *i*) ;; *) return ;; esac

PS1='\u@\h:\w\$ '
alias ls='ls --color=auto'
alias ll='ls -lh'
alias grep='grep --color=auto'
EOF
cat > /etc/skel/.xinitrc << 'EOF'
# startx で Xfce を起動する(ログイン画面 LightDM を使うときは使われない)
export LANG=ja_JP.UTF-8
exec dbus-launch --exit-with-x11 startxfce4
EOF
chmod 644 /etc/skel/.bash_profile /etc/skel/.bashrc /etc/skel/.xinitrc

echo "=== ALL OK: defaults (panel volume plugin, /etc/skel) ==="
