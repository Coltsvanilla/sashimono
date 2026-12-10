# 段階4の5: ライブ ISO とインストーラー

USB メモリや DVD から起動して、そのまま試せて(ライブ)、ディスクにインストールできる ISO を作る。
BIOS でも UEFI でも起動できる。

## 全体の流れ

```
build-all.sh 11 まで → システム($LFS)ができる
  13-initramfs.sh        initrd を作る(ライブにも、インストール後にも使う)
  15-installer.sh        sashimono-install を /usr/sbin に入れる
13-iso.sh                $LFS から ISO を作る(WSL の Debian で実行)
   ↓
ISO で起動 → ライブのデスクトップ → sashimono-install → ディスクにインストール → 再起動
```

## ISO の中身(`scripts/lfs/13-iso.sh`)

| ファイル | 内容 |
|---|---|
| `LiveOS/rootfs.squashfs` | `$LFS` の中身そのもの(`/sources`、`/tmp/*`、`resolv.conf` は除く)。zstd で圧縮。インストールされるのも、これ |
| `LiveOS/live-layer.squashfs` | ライブのときだけ重ねる設定: 自動ログイン、パスワード無しの `sudo`、空の `fstab`、「Sashimono をインストール」の起動項目。インストール後のシステムには入らない |
| `boot/vmlinuz`、`boot/initrd.img` | カーネルと initramfs(ISO の中の写し。`rootfs.squashfs` の `/boot` にも、同じ名前のリンクがある) |
| `rootfs.squashfs` の `/var/lib/pacman/local` | 入っているソフト(約 300 個)の記録。`13-iso.sh` が、パッケージとリポジトリを作るときに、リポジトリと同じ版に書き直す: [stage4-updates.md](stage4-updates.md) |
| `boot/grub/grub.cfg` | 起動メニュー。`live=1 isolabel=SASHIMONO_LIVE` をカーネルに渡す |

ISO は `grub-mkrescue`(ホストの Debian の GRUB)で作る。BIOS(El Torito)、UEFI(EFI システム区画の画像)、
USB メモリに `dd` で書いたときのためのハイブリッド MBR が入る。ISO のラベルは `SASHIMONO_LIVE`。

大きさは約 1.5GB。zstd のレベル 15 で、`13-iso.sh` は約 40 秒(WSL、20 コア)。

```
# WSL の Debian の root で(build-all.sh に 13 が入っている)
bash scripts/lfs/build-all.sh 13 13      # 出力: /mnt/lfs-rebuild.iso
```

## ライブ起動のしくみ(initramfs の `init.in`)

`live=1` のとき、`root=` の代わりに次をする。

1. `/dev/disk/by-label/$isolabel`(ISO)を待つ(最大 60 秒。USB や光学ドライブは遅い)
2. ISO を `/run/live/iso` に、`rootfs.squashfs` を `/run/live/squash` に、`live-layer.squashfs` を `/run/live/layer` につなぐ(すべて読み取り専用)
3. メモリ上の tmpfs を書き込み先にして、overlayfs で重ねたものを `/` にする
4. `switch_root`。`/run` ごと移るので、起動後も `/run/live/squash`(土台そのまま)が残る。インストーラーは、ここから写す

そのため、カーネルは squashfs(zstd、xattr あり)と overlayfs と efivarfs を**組み込み**にしてある(`config/config-7.1.8`)。

ライブの書き込みはメモリに入るので、電源を切ると消える。

## インストーラー(`config/installer/sashimono-install`)

```
sudo sashimono-install                          対話で聞く
sudo sashimono-install --disk /dev/sda --yes    聞かずに進める(ディスクの中身は消える)
```

- ディスクの中身を**全部消して**、GPT で次のように区画を切る(BIOS でも UEFI でも起動できる)

  | 区画 | 大きさ | 内容 |
  |---|---|---|
  | 1 | 1MiB | BIOS 起動用(bios_grub) |
  | 2 | 512MiB | EFI システム区画(FAT32) |
  | 3 | メモリ量(1〜4GB) | swap |
  | 4 | 残り | `/`(ext4) |

- `/run/live/squash` から `rsync -aHAX` で写す。fstab は UUID で書く
- GRUB は、BIOS 用と UEFI 用の両方を入れる(UEFI で動いているときは、起動項目も作る。さらに標準の場所 `EFI/BOOT/BOOTX64.EFI` にも入れる)。ディスクを別の機器に移しても起動する
- ホスト名、ユーザー名を聞く(ユーザー名は `usermod` で付け替える)
- パスワード(root と一般ユーザー)は、`passwd` が端末で直接聞く。どこにも保存しない
- `--skip-passwords`: パスワードを設定しない(動作確認用。ログインできないので、あとで設定が要る)
- ライブの媒体のディスクは、選べない。16GB 未満のディスクは断る
- 端末が日本語を出せるとき(LANG が ja、TERM が linux 以外)は日本語、そうでなければ英語で表示する

## 確かめたこと(VirtualBox)

空の 20GB のディスクを付けた VM 2 台で、ISO からライブ起動し、インストールし、ディスクから起動した。

| | BIOS(`lfs-iso-bios`) | UEFI(`lfs-iso-efi`) |
|---|---|---|
| ISO からライブ起動 | 成功(自動ログイン、デスクトップ) | 成功 |
| インストール(約 3 分) | 成功 | 成功(GRUB 3 回とも異常なし) |
| インストール後のディスクから起動 | 成功(greeter、ホスト名 `sashimono`) | 成功(greeter、ホスト名 `sashimono-efi`) |

テストでは `--skip-passwords` を使った。

### まだ確かめていないこと

- パスワードを聞く部分(`passwd` を通す所)と、ディスクを対話で選ぶ部分(`--disk` なしで一覧から選ぶ)
- デスクトップの「Sashimono をインストール」のアイコン(ライブのデスクトップには出なかった。ターミナルから `sudo sashimono-install` で動く。アプリケーションメニューの項目も未確認)
- 実機での起動(USB メモリに `dd` で書いて起動する場合)
- Secure Boot(LFS は対応していないので、オフにする必要がある)
- 日本語キーボードの設定(ライブでの配列)

## つまずいたこと

- **ライブの媒体を先に取り出してはいけない**: ライブのシステムは ISO の squashfs を読み続けるので、取り出すと、まだメモリに読み込まれていないプログラムが `Segmentation fault` で動かなくなる。インストールが終わったら、再起動(リセット)してから取り出す
- BLFS の `mkinitramfs` は、`udevadm trigger` と libkmod の件で修正が要る(docs/stage4-initramfs.md)
- `grub-mkrescue` はホストの Debian の GRUB(2.12)で ISO の起動部分を作る。ISO の中のカーネルと initrd、インストールされる GRUB(2.14)は LFS のもの

## インストール後の GRUB と、カーネルの更新

インストーラーは、`/boot/vmlinuz` と `/boot/initrd.img`(最新のカーネルと initrd へのリンク)を作り、`grub.cfg` はそのリンクを指す。
`sashimono-update` でカーネルが新しくなると、リンクだけが付け替わり、前のカーネルは `/boot/vmlinuz.old` で残る。
`.old` があるときだけ、GRUB の起動メニューに「Sashimono (previous kernel)」が出る([stage4-updates.md](stage4-updates.md))。
