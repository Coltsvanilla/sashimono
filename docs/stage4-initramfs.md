# 段階4の4: initramfs(実機で起動できるようにする)

VirtualBox の仮想機器だけなら、ディスクのドライバをカーネルに組み込んでおけば足りる。
実機では、NVMe の SSD、SD/eMMC、USB の外付けディスク(UAS)、Intel VMD などがある。
すべてをカーネルに組み込むと大きくなるので、**必要な部品を module にして、起動の最初に initramfs から読み込む**。

## 仕組み

1. GRUB が、カーネル(`vmlinuz-…`)と initramfs(`initrd.img-7.1.8`)をメモリに読む
2. カーネルが initramfs の `/init`(`config/initramfs/init.in`)を動かす
3. `/init` は、systemd-udevd を起動して、`udevadm trigger` で機器を調べる。機器に合った module(nvme など)が、udev の規則で読み込まれる
4. `root=PARTUUID=…` に当たるデバイス(`/dev/disk/by-partuuid/…`)が現れるのを、最大 30 秒待つ
5. ルートのファイルシステムをつないで、`switch_root` で本物の `/sbin/init`(systemd)に引き継ぐ

## 部品

| ファイル | 内容 |
|---|---|
| `config/config-7.1.8` | 実機用に、NVMe、MMC/SD(SDHCI)、USB UAS、Intel VMD を module(`=m`)で足した。SATA(AHCI)、virtio、USB、ext4 は、これまでどおり組み込み(initramfs が無くても VirtualBox で起動できる) |
| `config/initramfs/mkinitramfs` | initramfs を作るスクリプト。BLFS「About initramfs」が元(変更点は先頭のコメント) |
| `config/initramfs/init.in` | initramfs の `/init`。BLFS が元。デバイスを待つ処理を足した |
| `scripts/blfs/13-initramfs.sh` | cpio を入れて、mkinitramfs を入れて、`/boot/initrd.img-<バージョン>` を作り、中身(init、udevd、nvme.ko など)を確かめる |
| `scripts/lfs/12-image.sh` | grub.cfg に `initrd /boot/initrd.img-7.1.8` の行を書く |

BLFS 13.1 には dracut のページが無い(404)ので、BLFS が載せている mkinitramfs を使った。

## 作り直すとき

カーネルを作り直したり、`/etc/udev/rules.d` を変えたりしたら、起動した LFS の中で次を実行する。

```
sudo bash 13-initramfs.sh
```

すでにあるシステムに initrd を使わせるには、`/boot/grub/grub.cfg` の `linux` の行の下に
`initrd  /boot/initrd.img-7.1.8` を足す。

## 確かめ方

- 中身: `zcat /boot/initrd.img-7.1.8 | cpio -it | less`
- 動作: VirtualBox で、ディスクを **NVMe コントローラ**につないだ VM を作って起動する。
  NVMe は module なので、initramfs が読み込まないと起動できない(結果は下)。

## 結果

`lfs-nvme` という確認用の VM で確かめた。

- VirtualBox の BIOS は NVMe から起動できないので、ディスクを 2 つつないだ
  - 起動用の SATA ディスク: GRUB と、カーネル、initrd だけに使う。ディスクの識別子(`sfdisk --disk-id`)を変えてあるので、`root=PARTUUID=…` の指す区画は、ここには無い
  - NVMe ディスク: 本物のルート。`root=PARTUUID=…` は、この区画にしか当たらない
- NVMe は module(`nvme.ko`、`nvme_core.ko`)なので、initramfs が読み込まない限り起動できない
- 結果: greeter(ログイン画面。Sashimono の背景とロゴ入り)まで起動した

initrd の大きさは約 22MB(gzip)。

### 途中でつまずいたこと

BLFS の mkinitramfs をそのまま使うと、この環境(systemd 261)では起動できなかった。次の 3 つを直した。

1. **`udevadm trigger` の動作**: 今の udevadm は、既定が `change`。`80-drivers.rules` は `add` のときだけ module を読み込むので、`--action=add` にする(`init.in`)
2. **libkmod が入っていない**: systemd-udevd は libkmod を `dlopen` で読むので、`ldd` を元にライブラリを集める方法では見つからない。無いと、udev のログに `Failed to initialize libkmod context` が出て、module が読み込まれない。ディスクが現れず、緊急シェルに落ちる(`mkinitramfs` で足した)
3. **グループの名前が引けない**: initramfs に `/etc/group` が無く、udev の規則(`disk`、`kvm`)で、NSS の失敗が何十行も出て遅くなる。`/etc/passwd`、`/etc/group`、`nsswitch.conf`(files だけ)を入れた

調べ方のメモ: 緊急シェルには、`VBoxManage controlvm <VM> keyboardputstring '…'` と
`keyboardputscancode 1c 9c`(Enter)でコマンドを送れる。initramfs には `grep`、`head` などが無いので、`sed -n` を使う。
udevd を `--debug 2>/run/udev.log` で起動し直して、ログの `Failed` の行を見ると、3 の原因がわかる。

### まだ確かめていないこと

- 実機そのもの。VirtualBox の NVMe コントローラで確かめた範囲では、module を読む仕組みは動く
- SD/eMMC(`mmc_block`)、Intel VMD、USB UAS の module は、initramfs に入っているが、実機が無いので動作は未確認
- ファームウェア(`/usr/lib/firmware`)は、2026-12-10 に Wi-Fi の機器の分を入れた([stage5-wifi.md](stage5-wifi.md))。BLFS の mkinitramfs は `/usr/lib/firmware` を全部 initramfs に写すので、initramfs が 267 MB になった。initramfs に入れたモジュールが求めるファームウェアと、電波の規則のデータベース(`regulatory.db`。カーネルに組み込みの cfg80211 が、起動のすぐあとに読む)だけを入れるように直した(22 MB)
