# 段階3: 空のディスクから同じ環境を作り直す

段階1〜2で手作業で作ったものを、スクリプトだけで再現します。**ゴールは「空のフォルダから、`lfs-boot` と同じデスクトップが起動するイメージができる」ことです。**

## 全体の流れ

WSL2 の Debian(root)で、`build-all.sh` を1回実行します。途中で止まっても、同じコマンドで続きから進みます。

```bash
cd scripts/lfs
sudo bash build-all.sh              # 最初から最後まで
sudo bash build-all.sh --list       # 段階の一覧
sudo bash build-all.sh 05 07        # 05 から 07 までだけ
```

| 段階 | スクリプト | 実行する場所 | 内容(本の章) |
| --- | --- | --- | --- |
| 00 | `00-host.sh` | Debian の root | ビルド用パッケージ、`/bin/sh` を bash に、`lfs` ユーザー、フォルダの骨組み(2〜4章) |
| 01 | `01-sources.sh` | Debian の root | ソースの取得とチェックサムの確認(3章) |
| 02 | `02-cross-toolchain.sh` | `lfs` ユーザー | クロスコンパイラ(5章) |
| 03 | `03-temp-tools.sh` | `lfs` ユーザー | 一時ツール(6章) |
| 04 | `04-chroot-prep.sh` | Debian の root | 持ち主を root に(7.2) |
| 05 | `05-chroot-temp.sh` | chroot の root | フォルダ、基本ファイル、残りの一時ツール(7章) |
| 06〜07 | `06-system-1.sh`、`07-system-2.sh` | chroot の root | 基本システム(8章) |
| 08 | `08-config.sh` | chroot の root | 後片付け、設定、バージョン情報(8.85、9章、11.1) |
| 09 | `09-kernel.sh` | chroot の root | カーネル(10.3) |
| 10 | `10-blfs-prep.sh` | Debian の root | wget ができるまでに必要なソースの取得 |
| 11 | `11-blfs.sh` | chroot の root | デスクトップ環境(`scripts/blfs/` を順に実行。`16-updater.sh` が更新の道具を、`17-gnupg.sh` が署名の道具を、`17-pacman.sh` が `pacman` を、`18-register.sh` が入れたソフトの `pacman` への登録を行い(ビルドの記録は `scripts/lfs/track.sh`: [stage4-pacman.md](stage4-pacman.md))、最後の `13-initramfs.sh` が、initrd を作る: [stage4-initramfs.md](stage4-initramfs.md)) |
| 12 | `12-image.sh` | Debian の root | ディスクイメージ、fstab、GRUB、パスワード(10.2、10.4) |
| 13 | `13-iso.sh` | Debian の root | ライブ ISO(BIOS と UEFI で起動。[stage4-iso.md](stage4-iso.md))。更新の目録も、ここで作る([stage4-updates.md](stage4-updates.md)) |

## 設定(環境変数)

| 名前 | 既定 | 意味 |
| --- | --- | --- |
| `LFS` | `/mnt/lfs-rebuild` | 作る場所。今の `/mnt/lfs` とは別 |
| `JOBS` | CPU の数 | 並列数 |
| `RUN_TESTS` | `0` | `1` で8章のテストも実行する(数時間かかる) |
| `DISTRO_USER` | `user` | 作る一般ユーザーの名前 |
| `IMG`、`IMG_SIZE`、`SWAP_SIZE` | `$LFS.img`、60G、4G | ディスクイメージ(12 のみ) |

## しくみ

- **step**: `lib.sh` の `step 名前 << 'STEP_END' ... STEP_END` が、中身を独立したシェルで `set -e` つきで実行します。失敗したらそこで全体が止まり、ログの末尾を表示します
  - 終わった印は `$LFS/sources/.done/名前`。やり直したい step は、この印を消します
  - ログは `$LFS/sources/logs/名前.log`、実際に実行した内容は `名前.sh`
- **ソースの一覧**: `wget-list` と `md5sums` は本の 13.1-systemd のもの。`01-sources.sh` が、足りないものだけを取り、**md5 が合わなければ止まります**。BLFS のソースは、`scripts/blfs/` の各 `pkg` の行(URL と md5)が一覧を兼ねます
- **変換**: 6〜8章のスクリプトは、`docs/ch*-commands*.md`(動作確認済みの手順)から `tools/doc2steps.awk` で作りました。以後はスクリプトのほうが正です。テストの行は `RUN_TESTS=1` のときだけ動きます
- **パスワード**: スクリプトにも、チャットにも書きません。最後の `12-image.sh` が、端末から実行したときだけ、root と一般ユーザーの分を対話で聞きます

## イメージを VirtualBox で起動する

`12-image.sh` が、生のディスクイメージ(`/mnt/lfs-rebuild.img`、疎なファイル)を作ります。PowerShell で VDI に変換します。

```powershell
$img = "\\wsl.localhost\Debian\mnt\lfs-rebuild.img"
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" convertfromraw $img "$env:USERPROFILE\VirtualBox VMs\lfs-rebuild\lfs.vdi" --format VDI
```

新しい VM `lfs-rebuild` を、`lfs-boot` と同じ設定(8GB、4CPU、VMSVGA 3D、E1000 NAT、HDA 音)で作り、このディスクをつなぎます。

## 本との違い、段階2との違い

- 8.84 の Stripping は行いません
- ネットワークは、systemd-networkd の設定を作ったうえで、すぐ NetworkManager に切り替えます(`scripts/blfs/10-services.sh`)
- カーネルは、`config/config-7.1.8`(USER_NS 入り)から直接作ります。`7.1.8-userns` を別に作る必要はありません
- `scripts/blfs/00-user.sh`、`01-tools.sh`、`01-2-openssh.sh`、`10-services.sh` は、段階2で手作業だった部分をスクリプトにしたものです

## まだ再現できないもの

- Xfce のパネルの音量プラグインの追加(手作業)
- 音、再起動、シャットダウンのボタンの確認(`lfs-rebuild` では未確認)
- 一般ユーザーの個人設定(ホームフォルダの中身)

## 実測(WSL2、20 コア、テストなし)

空の `/mnt/lfs-rebuild` から、ソースの取得も含めて通しで実行した結果です。

| 段階 | 時間の目安 |
| --- | --- |
| 01 ソース取得 | ミラーの応答しだい(数分〜) |
| 02〜03(5〜6章) | 約10分 |
| 05〜08(7章〜設定) | 約30分 |
| 09 カーネル | 約2分 |
| 10〜11(デスクトップ環境) | 約28分 |
| 12 イメージ | 約30秒(VDI への変換に約3分) |

`RUN_TESTS=1` を付けると、8章のテストの分だけ増えます。

## つまずいた点

- 3章のソース取得: `download.savannah.gnu.org` が応答しなくなることがある。タイムアウトと、ミラーでの再試行を足した
- テストを省いたとき、テスト用の手順(GMP の結果の数え上げ、Coreutils の `groupdel dummy`)が `set -e` で失敗した。テストをしないときでも失敗しない形に直した
- WSL の `rsync` は `--numeric-owner` を受け付けない(`--numeric-ids` を使う)
