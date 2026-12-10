# 段階4の2: 標準ソフトと初期設定

方針: **標準で入れるソフトは増やさず**(端末、ファイルマネージャー、Firefox、日本語入力のまま)、新しいユーザーでも同じ見た目になるようにします。ソフトを増やすとビルド時間と更新の手間が増えるため、足すのは必要になってからにします。

## `scripts/blfs/12-defaults.sh`

| 内容 | 場所 |
| --- | --- |
| パネルに音量プラグインを足す(上のパネルの、通知領域の後ろ) | `/etc/xdg/xfce4/panel/default.xml`(新しいユーザーが最初にログインしたときに使われる標準) |
| bash の設定(プロンプト、`ls` の色) | `/etc/skel/.bashrc`、`.bash_profile` |
| `startx` 用の設定(日本語、Xfce) | `/etc/skel/.xinitrc` |

名前とロゴ、壁紙は [stage4-branding.md](stage4-branding.md) です。

`build-all.sh` の 11 が、`11-branding.sh` に続けて実行します。

## 起動したシステムへの反映

[stage4-branding.md](stage4-branding.md) と同じ手順で、ファイルを送ってから実行します。

```powershell
scp -P 2224 -r config scripts user@127.0.0.1:lfs-distro/
ssh -t -p 2224 user@127.0.0.1 "sudo bash lfs-distro/scripts/blfs/12-defaults.sh"
```

**すでにあるユーザーのホームは変わりません。** パネルを標準にして確かめるには、そのユーザーの画面の端末で、次の4行を**1行ずつ**実行します(ログアウトは不要です)。

```bash
xfce4-panel -q
xfconf-query -c xfce4-panel -r -R -p /
mv ~/.config/xfce4/panel ~/.config/xfce4/panel.old
xfce4-panel &
```

パネルの設定は、**起動ボタンのファイル(`~/.config/xfce4/panel`)と、xfconf の `xfce4-panel` の2か所**にあります。片方だけを消す・戻すと食い違い、ドックのアイコンが歯車になります(2026-12-09 に実際に起きた)。必ず両方を一緒に初期化してください。

## 今回は決めなかったもの

- 標準のテーマ、アイコン、フォントの変更(今は Adwaita と nuoveXT2 のまま)
- テキストエディタや画像ビューアなどの追加ソフト

## キーボードを日本語配列に(2026-12-10)

利用者が決めた。日本で売られているノートパソコンの多くが日本語配列(JIS)なので、標準を英語配列から変えた。

| 場所 | 設定 |
|---|---|
| コンソール(`scripts/lfs/08-config.sh`) | `/etc/vconsole.conf` の `KEYMAP=jp106` |
| X(ログイン画面と Xfce。`scripts/blfs/12-defaults.sh`) | `/etc/X11/xorg.conf.d/00-keyboard.conf` の `XkbLayout "jp"`、`XkbModel "jp106"` |
| ibus(`07-japanese-input.sh`、`21-mozc.sh`) | 標準の入力を `['xkb:jp::jpn', 'mozc-jp']`。ibus は「システムのキーボードの配列を使う」設定なので、X の配列に従う |

Xfce のキーボードの設定は、標準では「システムの標準を使う」なので、X の設定が効く。英語配列の機械では、Xfce の「設定」→「キーボード」→「レイアウト」で変える。
