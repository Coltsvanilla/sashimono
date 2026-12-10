# 段階4の1: 名前とロゴ、壁紙

名前は `Sashimono`(指物)です(2026-12-09 に `SOIA` と決め、2026-12-10 に同じ名前の Linux の OS などが見つかったので変えた。[licenses-notes.md](licenses-notes.md))。**名前を変えたくなったら、`config/distro.conf` を書き換えて、下の手順をやり直すだけで全体が変わります。**

## 仕組み

| ファイル | 内容 |
| --- | --- |
| `config/distro.conf` | 名前、ID、版、コードネーム、URL、ロゴの文字 |
| `config/branding/logo.png`、`wallpaper.png` | ロゴ(256x256)と壁紙(1920x1080)。`tools/make-branding.ps1` で作る |
| `scripts/blfs/11-branding.sh` | 上の内容を、システムに入れる |

- 画像は **PNG** です。この LFS には SVG を表示する部品(librsvg)がないためです
- `tools/make-branding.ps1` は Windows の PowerShell で実行します。コメントは ASCII にしてあります(日本語コメントは、Windows PowerShell が cp932 で読むため、次の行を巻き込むことがある)

## 名前を変える手順

```powershell
# 1. config/distro.conf の DISTRO_NAME などを書き換える
# 2. 画像を作り直す(Windows)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/make-branding.ps1
# 3. 動いているシステムに反映する(下の「起動したシステムへの反映」)。作り直すときは、build-all.sh が 11-branding.sh を含めて実行する
```

## 起動したシステムへの反映

PowerShell で、リポジトリのフォルダから実行します(ポートは `lfs-rebuild` の 2224。`lfs-boot` なら 2223)。パスワードは、それぞれ聞かれたときにだけ入力します。

```powershell
ssh -p 2224 user@127.0.0.1 "mkdir -p lfs-distro"
scp -P 2224 -r config scripts user@127.0.0.1:lfs-distro/
ssh -t -p 2224 user@127.0.0.1 "sudo bash lfs-distro/scripts/blfs/11-branding.sh"
```

`=== ALL OK: branding ... ===` が出たら、ログアウトして入り直します。

## 変わるもの

| 場所 | 内容 |
| --- | --- |
| `/etc/os-release`、`/etc/lsb-release` | 名前、版、ロゴ名。`BUILD_ID` に LFS の版を残す |
| `/etc/issue` | コンソールのログイン前の案内 |
| `/etc/hostname` | まだ `lfs` のときだけ、ID に変える(次の起動から) |
| ログイン画面 | 背景の壁紙、ユーザーの標準アイコン |
| Xfce の壁紙 | システム標準の設定。**すでにログインしたことのあるユーザーは、そのユーザーの設定が優先されるので、壁紙は変わらない**(「設定 → デスクトップ」で選ぶか、`~/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml` を消して入り直す) |

`/etc/lfs-release` は変えません。BLFS のスクリプトが、LFS かどうかの判定に使います。

## SOIA から Sashimono に変えた(2026-12-10)

名前だけでなく、コマンド、パッケージ、ファイルの名前も `soia` から `sashimono` に変えた(利用者の判断。`sashimono-update`、`sashimono-install`、`sashimono-base`、pacman のリポジトリ `[sashimono]`)。

| 変えたもの | やり方 |
| --- | --- |
| リポジトリの中(スクリプト、設定、文書、ファイルの名前) | 機械的に置き換えた(`SOIA_EFI` は FAT のラベルの長さの上限 11 文字のため `SASHIMONO`)。前の名前で調べた結果や、前の VM の名前などの記録は、そのまま残した |
| ロゴと壁紙 | `tools/make-branding.ps1` で作り直した |
| 署名の鍵 | 鍵(指紋)は変えずに、名前「Sashimono Package Signing」を足し、前の名前は取り消した。公開鍵は `tools/sign-repo.sh --export` で書き出し直した |
| ビルドのホスト | 鍵の置き場を `/root/.sashimono-keys` に、リリースの置き場を `/mnt/sashimono-releases` に移した |
| ビルドしたツリー | 前の名前のファイル(コマンド、フック、鍵束、壁紙など)を消し、ホスト名を `sashimono` に直し、ステージ 11 と 13 を通した。`efibootmgr` は名前を組み込むので作り直した |

ライブの VM で、`/etc/os-release`(`NAME="Sashimono"`、`ID=sashimono`)、ホスト名、コマンド、`[sashimono]` の設定、鍵束の名前、`pacman -Q sashimono-base` を確かめた。
ディスク(UEFI)にインストールして、ディスクから起動し、ログイン画面に Sashimono の名前とロゴが出ることも確かめた(ラベルは `SASHIMONO`、`sashimono-swap`、`sashimono-root`)。
