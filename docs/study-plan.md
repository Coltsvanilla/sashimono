# 学習ノート: LFS でデスクトップ向けディストリビューションを作る

作成: 2026-12-08

## 目標と方針

- **目標**: LFS を土台に、日本語が使えるデスクトップ向けディストリビューションを作る
- **本**: LFS 13.1 systemd 版 + BLFS 13.1 systemd 版
- **環境**: VirtualBox 上の Debian 13 をホストにしてビルドする
- **デスクトップ**: Xfce(KDE や GNOME より依存が少なく、最初の1つに向く)
- **進め方**: 最初から作る。1周目は手で打ち、2周目でスクリプトにする

## 教材

| 本 | 日本語訳 | 英語原文 |
| --- | --- | --- |
| LFS 13.1 systemd | [日本語](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/index.html) | [English](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/) |
| BLFS 13.1 systemd | 暫定公開の古い版(2023年)のみ。使わない | [English](https://www.linuxfromscratch.org/blfs/view/stable-systemd/) |

## 全体の流れ

| 段階 | 内容 | 完了の目安 |
| --- | --- | --- |
| 0 | 基礎の復習とビルド環境づくり | `version-check.sh` がすべて OK |
| 1 | LFS を手でビルドする | LFS が単体で起動する |
| 2 | BLFS でデスクトップを載せる | Xfce で日本語の閲覧と入力ができる |
| 3 | スクリプト化して作り直す | 空のディスクから同じ環境を再現できる |
| 4 | ディストリビューションにする | 他の VM にインストールできる |
| 5 | 機能を増やす | 公開する前に、使う人に要るものをそろえる |

## 段階0: 準備

### 基礎の復習

次の項目を自分の言葉で説明できれば、先に進めます。

- [ ] シェル: 環境変数、`PATH`、リダイレクト、パイプ
- [ ] 権限: root と一般ユーザー、`chmod`、`chown`
- [ ] ディスク: パーティション、ファイルシステム、`mount`、`/etc/fstab`
- [ ] ビルド: `tar`、`patch`、`configure`、`make`、`make install`
- [ ] 起動の順番: ファームウェア、GRUB、カーネル、systemd

### VM を作る

| 項目 | 設定 |
| --- | --- |
| CPU | 8コア |
| メモリ | 16GB |
| ディスク1 | 30GB(Debian 用) |
| ディスク2 | 100GB、可変サイズ(LFS 用。デスクトップは容量を使う) |
| 起動方式 | BIOS(EFI は無効) |
| グラフィック | VMSVGA |

- ディスクイメージは OneDrive の外に置く
- Debian 13 はデスクトップなしで入れ、SSH サーバーを有効にする
- ネットワークが NAT なら、ポートフォワーディング(ホスト 2222 → ゲスト 22)を設定する。Windows から `ssh -p 2222 ユーザー名@127.0.0.1` で接続すると、本のコマンドを貼り付けやすい

### ホストの設定

root で実行します(`su -`)。

```bash
apt install build-essential bison gawk texinfo m4 patch python3 xz-utils wget
ln -sf bash /bin/sh    # Debian の sh は dash なので Bash に変える
```

その後、本の 2.2 章の `version-check.sh` を実行します。

### LFS 用ディスクの区画

**`/dev/sda` や `/dev/sdb` という名前は固定ではありません。** この VM では、起動のたびに LFS 用と Debian の名前が入れ替わることがありました。作業には、変わらない次の名前を使います。

```bash
LFS_DISK=/dev/disk/by-id/ata-VBOX_HARDDISK_LFSTARGET   # lfs-host の 100GB ディスク
lsblk "$LFS_DISK"    # 100G と表示されることを毎回確認する
```

区画を作った後は `${LFS_DISK}-part1` のように指定します。`LFSTARGET` は VM に指定したシリアル番号なので、VM を作り直した場合は次のコマンドを(電源を切った状態で、PowerShell から)実行します。

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" setextradata lfs-host "VBoxInternal/Devices/ahci/0/Config/Port1/SerialNumber" "LFSTARGET"
```

- パーティションテーブルは MBR(dos)にする。BIOS 起動では GPT より簡単
- ルート: 残り全部(ext4)
- スワップ: 4GB

## 段階1: LFS をビルドする

読む時間を含めて 20〜40 時間ほどの見込みです(大まかな見積もり)。

| 章 | 内容 | 考えること | スナップショット |
| --- | --- | --- | --- |
| 2〜4 | 区画、ソース取得、`lfs` ユーザー | なぜ専用ユーザーを使うのか | `ch04-ready` |
| 5〜6 | クロスツールチェーン、一時ツール | なぜホストのコンパイラをそのまま使わないのか | `ch06-temp-tools` |
| 7 | chroot に入る | chroot で何が切り替わり、何が共有されるのか | `ch07-chroot` |
| 8 | 基本システム | 各パッケージの役割と、ビルドの順番の理由 | `ch08-system` |
| 9〜11 | 設定、カーネル、GRUB | 電源投入からログインまでに何が起きるか | `ch11-boot` |

- 5章を始める前に、「ツールチェーンの技術的ノート」を読む
- 8章を始める前に、8章内の「パッケージ管理」の節を読む(段階4で必要になる)
- スナップショットは VM の電源を切ってから取る

### 10章のカーネル設定(VirtualBox 向け)

本の指定に加えて、次を有効にしておくと後の作り直しを減らせます。

| 用途 | 設定 |
| --- | --- |
| 画面 | `CONFIG_DRM_VMWGFX` |
| 有線 LAN(VM のアダプターが Intel PRO/1000 の場合) | `CONFIG_E1000` |
| ディスク(SATA) | `CONFIG_SATA_AHCI`(`m` ではなく `y`) |
| 音(VM の音声が Intel HD Audio の場合) | `CONFIG_SND_HDA_INTEL` |

設定した `.config` は `config/` に保存します。

### 再起動する前に

LFS の基本システムには、`wget` や SSH など、ソースを取得したり外から接続したりする道具が足りません。BLFS の `make-ca`、`wget`、`OpenSSH` を依存関係ごと chroot 内で入れておくか、Debian 側でソースを取得して LFS のディスクに置きます。

## 段階2: デスクトップを載せる

BLFS は上から順に読む本ではありません。入れたいパッケージのページを開き、必須の依存を先にたどります。**数週間かかることもあります。**

| 順番 | 入れるもの | 確認すること |
| --- | --- | --- |
| 1 | `sudo`、`make-ca`、`wget`、`OpenSSH` | 外から SSH で入れる |
| 2 | Xorg、Mesa(`svga` ドライバー)、入力ドライバー | `startx` で画面が出る |
| 3 | 日本語フォント(Noto CJK など)、Fontconfig の設定 | 日本語が文字化けしない |
| 4 | Xfce | デスクトップが起動する |
| 5 | LightDM | 画面からログインできる |
| 6 | NetworkManager、PipeWire | ネットワーク接続と音の再生 |
| 7 | ibus と日本語変換エンジン(Anthy か Mozc) | 日本語を入力できる |
| 8 | Firefox | Web を閲覧できる |

- ibus は BLFS にある。日本語変換エンジンが BLFS にあるかは未確認で、なければ配布元の手順で入れる
- Firefox はビルドが重いので最後に回す

## 段階3: スクリプトにする

手順と結果は [stage3-rebuild.md](stage3-rebuild.md)。

- [x] 1パッケージにつき1スクリプトにして、`scripts/` に置く(まとまりごとの step に変更。`scripts/lfs/`、`scripts/blfs/`)
- [x] 取得するソースの版とチェックサムを一覧にする(`wget-list`、`md5sums`、各 `pkg` の行)
- [x] 途中で失敗したら止まるようにする(`set -e -o pipefail`)
- [x] ログをパッケージごとに残す
- [x] 空のディスクから通しで実行して、再現できることを確認する(2026-12-09。空の `/mnt/lfs-rebuild` から約70分で作り、新しい VM でログイン、Xfce、日本語入力、Firefox を確認)

## 段階4: ディストリビューションにする

決めることと作るものです。

- [x] 名前とロゴ(`/etc/os-release`): [stage4-branding.md](stage4-branding.md)。名前は `Sashimono`(指物。2026-12-09 に `SOIA` と決め、2026-12-10 に変えた。`config/distro.conf` で変えられる)
- [ ] パッケージ管理: **A 案(`pacman` の移植)で進めている**: [stage4-pacman.md](stage4-pacman.md)(第 1 段階 = `pacman` 7.1.0 と `makepkg`。第 2 段階 = ビルドのときにソフトごとのファイルを記録して、300 個を `pacman` の記録に登録した(`pacman -Q`、`-Qk`、`-Qo`、置き換え、削除を試験)。第 3 段階 = 署名(gnupg と gpgme を入れ、パッケージとデータベースの署名を必須にした。すり替え、署名なし、知らない鍵を拒否することを試験)、第 4 段階 = `pacman` に一本化した(基本システムのパッケージ化、`sashimono-update` の作り直し)。リポジトリの公開は未)
- [x] 標準で入れるソフトと、初期設定(テーマ、壁紙、日本語環境): [stage4-defaults.md](stage4-defaults.md)(ソフトは増やさず、音量プラグインと `/etc/skel` を整えた。`lfs-rebuild` のパネルに音量アイコンが出るのを確認)
- [x] initramfs(いろいろな機器で起動するために必要): [stage4-initramfs.md](stage4-initramfs.md)(NVMe などを module にして、`13-initramfs.sh` が `/boot/initrd.img-7.1.8` を作る。VirtualBox の NVMe コントローラで起動を確認。実機は未確認)
- [x] インストール用の ISO とインストーラー: [stage4-iso.md](stage4-iso.md)(BIOS と UEFI の両方で起動できるライブ ISO(約 1.5GB)と、`sashimono-install`。VirtualBox の VM で、ライブ起動、インストール、インストール後の起動を確認。パスワードを聞く部分と実機は未確認)
- [x] 更新とセキュリティ修正の配り方: [stage4-updates.md](stage4-updates.md)(助言を、入っているパッケージと突き合わせる道具と、`pacman` に一本化した更新(基本システムを約 300 個の署名つきパッケージにして、`sashimono-update` は `pacman -Syu` の入り口。カーネル更新のフックつき)。空の場所に全パッケージを入れてツリーと一致すること、更新、カーネル更新を、ツリーの複製で試した。まだ公開していない。VM ではインストールしたシステムでの更新と、カーネルの更新のあとの再起動、「前のカーネル」からの起動まで確認した(実機は未))
- [x] 公開する場合は、同梱ソフトのライセンスを確認し、ソースを提供できるようにする: [stage4-licenses.md](stage4-licenses.md)(299 件を自動判定して一覧にし、対応するソースを集める道具を作った。リポジトリは MIT、Firefox は ISO に入れる、名前は Sashimono と決めた。公開の前に、名前の重複と Mozilla の方針を確認する)

## 段階5: 機能を増やす

公開までに、2026-12-10 に選んだ機能を順に足していきます。

- [x] ノートパソコン向け(電池の残量、明るさ、スリープ、通知): [stage5-laptop.md](stage5-laptop.md)(UPower、xfce4-power-manager、xfce4-notifyd。VM のライブで確認。本物の電池とスリープは実機で確かめる)
- [x] 日本語入力を Mozc にする: [stage5-mozc.md](stage5-mozc.md)(Mozc 3.35.6354 を Bazel で作り、ibus の標準を Mozc に。Anthy は残す。Qt 6 の qtbase も作り、設定の画面と Mozc の候補の窓も入れた)
- [x] Claude Code と VS Code: [stage5-devtools.md](stage5-devtools.md)(VSCodium を同梱する。Claude Code は同梱せず、公式のインストーラーを実行する道具 `sashimono-install-claude-code` を入れる。2026-12-10 に決定。VSCodium の日本語の言語パックも入れた)
- [x] インストールしてすぐ Wi-Fi を使う: [stage5-wifi.md](stage5-wifi.md)(カーネルの無線 LAN のドライバー、linux-firmware の無線 LAN の分、wireless-regdb、libnl、wpa_supplicant。VM では試験用のドライバーで親機と子機をつないで確認。本物の機器は実機で確かめる)
- [x] Goose 言語の開発環境: [stage5-goose.md](stage5-goose.md)(Goose 2026.6 のコンパイラと、VSCodium の拡張機能。VM で実行、ビルド、言語サーバーを確認)

## 段階6: 公開する

名前を `Sashimono` に変えた(2026-12-10)。公開までの計画は [publish-plan.md](publish-plan.md)。決めることと、公開の前にすることを、順に並べてある。

## つまずきやすい点

| 症状・場面 | 対処 |
| --- | --- |
| 再起動後に作業を再開する | `$LFS` と `umask` を設定し、`$LFS` をマウントし直す。7章以降は仮想ファイルシステムのマウントと chroot もやり直す |
| ディスク名を間違える | 本の例の `/dev/sda` などをそのまま打たない。「LFS 用ディスクの区画」の `$LFS_DISK` を使う |
| LFS のディスクだけで起動すると失敗する | ディスク名が構成や起動のたびに変わりうるため。`grub.cfg` のカーネル引数は `root=PARTUUID=...`、`/etc/fstab` は `UUID=...` で指定する |
| ビルドが失敗する | 手順の飛ばし、実行ユーザー、chroot の内外を確認する。直らなければソースを展開し直して最初からビルドする |
| VM が遅い | Windows の Hyper-V 系の機能が有効だと、VirtualBox が遅くなることがある |

## 作業ログの書き方

`docs/log/` に日付ごとのファイルを作り、次の形で残します。

```markdown
# 2026-12-10

## やったこと
## 分かったこと(何をするものか、なぜ必要か)
## 詰まった点と解決方法
## 次にやること
```
