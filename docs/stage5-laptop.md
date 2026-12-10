# 段階5の1: ノートパソコン向け(電源の管理と通知)

電池の残量、画面の明るさ、スリープなどの電源の管理と、デスクトップの通知を入れる。
スクリプトは `scripts/blfs/19-laptop.sh`。`11-blfs.sh` の一覧で `17-pacman` の後ろに入れてあるので、通しのビルドで一緒に作られる。

## 入れるもの

| パッケージ | 役目 |
| --- | --- |
| libusb 1.0.30 | UPower が USB の機器(UPS など)を見るのに使う |
| UPower 1.91.3 | 電池や AC 電源の状態を集めて、D-Bus で知らせる(`upowerd`) |
| libnotify 0.8.8 | 通知を出す側のライブラリと `notify-send` |
| libogg 1.3.6、libvorbis 1.3.7 | 効果音(Ogg Vorbis)を読む |
| libcanberra 0.30 | イベントの効果音を鳴らす。xfce4-notifyd が使う |
| sound-theme-freedesktop 0.8 | 標準の効果音 |
| xfce4-notifyd 0.9.7 | 通知を画面の右上に出す |
| xfce4-power-manager 4.20.1 | 電源の管理(電池の残量の表示、明るさ、画面を消す時間、スリープ)と、パネルのプラグイン |

本と違うところはスクリプトの先頭に書いてある。主なもの:

- libnotify は GTK 4 がないので、試験を作らない(`-D tests=false`)
- 電源管理のプラグインを、上のパネルの音量のすぐ後ろに入れる(`/etc/xdg/xfce4/panel/default.xml` の `plugin-20`)
- 蓋を閉じたときや電源ボタンの動作は、systemd-logind の既定のまま。電源の管理の設定画面から変えられる

## 一緒に直したもの

- `config/pacman/sashimono-register.py`: UPower のソースの名前が `upower-v1.91.3` なので、版の先頭の `v` を外す(`1.91.3-1` になる)
- `tools/license-scan.sh`: 自動で判定できない libcanberra(LGPL-2.1-or-later)と sound-theme-freedesktop(GPL-2.0-or-later と CC-BY 系。音ごとに違う)を手で書いた。`docs/licenses.md` と `licenses.tsv` は作り直した(315 件)

## 確認した結果(2026-12-10)

ステージ 11 を作り直し、パッケージを登録して(309 個。新しく作ったのは 13 個)、ISO を作り直した。
ディスクのない VM(`soia-laptop-test`、メモリ 3 GB)でライブ起動して、次を確かめた。

| 確認すること | 結果 |
| --- | --- |
| パネルに電源のアイコンが出る | 音量の右にコンセントのアイコンが出る |
| `systemctl is-active upower` | `active` |
| `upower -e` | `line_power_AC` と `DisplayDevice` が見える。AC の `online: yes` |
| `pgrep -a xfce4-power-manager`、`pgrep -a xfce4-notifyd` | どちらも自動で起動している |
| `notify-send "Sashimono test" "notification OK"` | 画面の右上に通知が出る |
| `xfce4-power-manager-settings` | 設定画面が日本語で開く(一般、システム、ディスプレイ、デバイス) |

確かめていないこと:

- 本物の電池と画面の明るさ。VirtualBox の VM には電池と明るさの調整がないので、実機で確かめる
- 蓋を閉じたときのスリープと復帰。これも実機で確かめる

## 気づいたこと

- 設定画面を端末から開くと、GTK が「テーマの画像(pixbuf)を読めない」という警告を出す。SVG を読む librsvg を入れていないため(Rust が要るので、段階2の [blfs-04-xfce.md](blfs-04-xfce.md) で見送ったもの)。今回の変更とは関係なく、画面は正しく出る
- `VBoxManage controlvm ... keyboardputstring` では日本語の文字を送れない(空の文字列になる)。VM に打ち込む試験は英字で書く
