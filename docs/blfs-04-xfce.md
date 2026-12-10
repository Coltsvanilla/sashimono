# BLFS 段階2の4: Xfce (デスクトップ環境)

起動した LFS (`lfs-boot`) に Xfce を入れて、画面を日本語にする。

## まとまり

| スクリプト | 内容 |
| --- | --- |
| `04-1-base.sh` | libxml2、GLib、D-Bus、CMake、libjpeg-turbo など |
| `04-2-gtk.sh` | cairo、Pango、gdk-pixbuf、GTK 3、アイコン |
| `04-3-xfce.sh` | 端末の部品 (GnuTLS、VTE)、Xfce 本体、xfce4-terminal、起動の設定 |

## 本と違うところ

- Rust のビルドに時間がかかるので、Rust が必要な glycin と librsvg は入れない。このため SVG 形式の画像は表示できず、**壁紙は黒一色**になる
- gdk-pixbuf の PNG/JPEG/GIF の読み込みを有効にし、アイコンは PNG 形式の lxde-icon-theme を使う
- 通知、電源管理、サムネイル、自動マウントは後で入れる
- マニュアルページと API 文書は作らない

細かい違いは各スクリプトの先頭に書いてある。

## 実行

始める前に、VM の電源を切ってスナップショットを取っておくと戻せる。

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で、3つを続けて実行する (パスワードの入力は1回)。

```bash
sudo bash -c 'bash blfs/04-1-base.sh && bash blfs/04-2-gtk.sh && bash blfs/04-3-xfce.sh'
```

最後に `=== ALL OK: Xfce ===` が出れば完了。途中で `=== NG: ... ===` が出たら、その行の前後を確認する。直した後に同じコマンドを実行すると、済んだところは飛ばして続きから進む。

実行中は SSH の画面を閉じない。

## 起動

D-Bus を作り直しているので、一度再起動する。

```bash
sudo reboot
```

VM の画面のコンソールに一般ユーザーでログインして `startx` する。

スクリプトは `~/.xinitrc` がないときだけ、次の内容で作る。

```bash
export LANG=ja_JP.UTF-8
exec dbus-launch --exit-with-x11 startxfce4
```

## 今の時点でできないこと

- 日本語の入力 (ibus と変換エンジンは後で入れる)
- Web ブラウザー (ドックの地球のアイコンは、Firefox を入れるまで使えない)
- メニューからの再起動と電源オフは、polkit がないので使えない可能性がある。そのときは端末で `sudo reboot` や `sudo poweroff` を使う
