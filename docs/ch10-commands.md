# 10章: 起動できるようにする

出典: [LFS 13.1-systemd 10章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter10/introduction.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter10/introduction.html))。コマンドは本の内容(MIT ライセンス)をもとに、値をこの環境に合わせ、設定の確認と VM への移行を足したものです。

本は 10.2 `/etc/fstab`、10.3 カーネル、10.4 GRUB の順ですが、ここでは順番を変えています。カーネルのビルドは重いので WSL2 で行い、実際のディスクが必要な作業は VM で行います。

| 順番 | 内容 | 場所 |
| --- | --- | --- |
| A | 10.3 カーネルのビルド | WSL2(chroot の中) |
| B | VM の LFS ディスクへ移行 | WSL2 → Windows → VM |
| C | 10.2 fstab、10.4 GRUB | VM(chroot の中) |

各枠は丸ごと貼り、`=== OK: 名前 ===` を確認してから次に進みます。

## A. カーネルのビルド(WSL2)

```powershell
wsl -d Debian -u root
```

```bash
lfs-chroot
```

### A-1. ソースを展開して、基本の設定を作る

`mrproper` は残っているファイルを消し、`defconfig` は x86_64 の標準的な設定を作ります。

```bash
cd /sources &&
rm -rf linux-7.1.8 &&
tar -xf linux-7.1.8.tar.xz &&
cd linux-7.1.8 &&
make mrproper &&
make defconfig &&
echo "=== OK: defconfig ==="
```

### A-2. 本と VM に必要な項目を指定する

本では `make menuconfig` の画面で切り替えます。同じ指定を、カーネル付属の `scripts/config` でまとめて行います。`-e` は組み込み、`-m` はモジュール(必要なときに読み込む)、`-d` は無効です。

```bash
cd /sources/linux-7.1.8 &&
scripts/config \
  -d WERROR -e PSI -d PSI_DEFAULT_DISABLED -d IKHEADERS \
  -e CGROUPS -e MEMCG -e CGROUP_SCHED -d RT_GROUP_SCHED -d EXPERT \
  -e RELOCATABLE -e RANDOMIZE_BASE -e STACKPROTECTOR -e STACKPROTECTOR_STRONG \
  -e NET -e INET -e IPV6 \
  -d UEVENT_HELPER -e DEVTMPFS -e DEVTMPFS_MOUNT -d FW_LOADER_USER_HELPER \
  -e DMIID -e SYSFB_SIMPLEFB -e TTY -d LEGACY_TIOCSTI \
  -e DRM -e DRM_PANIC --set-str DRM_PANIC_SCREEN kmsg \
  -e DRM_FBDEV_EMULATION -e DRM_SIMPLEDRM -e FRAMEBUFFER_CONSOLE \
  -e INOTIFY_USER -e TMPFS -e TMPFS_POSIX_ACL \
  -e X86_X2APIC -e PCI -e PCI_MSI -e IOMMU_SUPPORT -e IRQ_REMAP \
  -e USER_NS &&
scripts/config \
  -e ATA -e SATA_AHCI -e SCSI -e BLK_DEV_SD -e EXT4_FS \
  -e E1000 -m DRM_VMWGFX \
  -e USB -e USB_OHCI_HCD -e USB_HID -e HID_GENERIC -e INPUT_EVDEV \
  -e SOUND -m SND -m SND_HDA_INTEL -m SND_HDA_CODEC_SIGMATEL &&
make olddefconfig &&
echo "=== OK: 設定 ==="
```

`USER_NS` は本にない指定です。Firefox などがサンドボックスに使います。

後半は、この VM の機器に合わせた指定です。

| 指定 | VM の機器 |
| --- | --- |
| `SATA_AHCI`、`EXT4_FS` | ディスク(SATA)とファイルシステム。起動に必要なので組み込み |
| `E1000` | 有線 LAN(Intel PRO/1000) |
| `DRM_VMWGFX` | 画面(VMSVGA) |
| `USB_OHCI_HCD`、`USB_HID` | マウス(USB タブレット) |
| `SND_HDA_INTEL`、`SND_HDA_CODEC_SIGMATEL` | 音(HD Audio、STAC9221) |

### A-3. 指定が反映されたか確認する

必要な別の項目が足りないと、指定は黙って消えます。`NG` が出たら先に進まないでください。

```bash
cd /sources/linux-7.1.8 &&
bad=0
for o in PSI CGROUPS MEMCG RELOCATABLE RANDOMIZE_BASE STACKPROTECTOR_STRONG \
         INET IPV6 DEVTMPFS DEVTMPFS_MOUNT DMIID SYSFB_SIMPLEFB DRM DRM_PANIC \
         DRM_FBDEV_EMULATION DRM_SIMPLEDRM FRAMEBUFFER_CONSOLE INOTIFY_USER \
         TMPFS_POSIX_ACL X86_X2APIC PCI_MSI IRQ_REMAP USER_NS \
         SATA_AHCI BLK_DEV_SD EXT4_FS E1000 USB_OHCI_HCD USB_HID INPUT_EVDEV; do
  grep -qx "CONFIG_$o=y" .config || { echo "NG: $o が y ではない"; bad=1; }
done
for o in DRM_VMWGFX SND_HDA_INTEL SND_HDA_CODEC_SIGMATEL; do
  grep -qx "CONFIG_$o=m" .config || { echo "NG: $o が m ではない"; bad=1; }
done
for o in WERROR IKHEADERS RT_GROUP_SCHED EXPERT UEVENT_HELPER FW_LOADER_USER_HELPER; do
  grep -q "^CONFIG_$o=" .config && { echo "NG: $o が有効"; bad=1; }
done
grep -qx 'CONFIG_DRM_PANIC_SCREEN="kmsg"' .config || { echo "NG: DRM_PANIC_SCREEN"; bad=1; }
[ $bad = 0 ] && echo "=== OK: 確認 ==="
```

設定の画面を見てみたい場合は、`make menuconfig` を実行します。矢印キーで移動し、`/` で項目を検索できます。見るだけなら、保存せずに終了してください。

### A-4. ビルドしてインストールする

時間がかかります。ウィンドウを閉じず、PC をスリープさせないでください。

```bash
cd /sources/linux-7.1.8 &&
make &&
make modules_install &&
cp -v arch/x86/boot/bzImage /boot/vmlinuz-7.1.8-lfs-13.1-systemd &&
cp -v System.map /boot/System.map-7.1.8 &&
cp -v .config /boot/config-7.1.8 &&
cp -r Documentation -T /usr/share/doc/linux-7.1.8 &&
chown -R 0:0 . &&
echo "=== OK: カーネル ==="
```

ソースは消さずに残します。起動に失敗したとき、`make mrproper` をせずに設定を直して `make` すれば、短い時間で作り直せます。

## B. VM の LFS ディスクへ移行する

### B-1. ファイルをまとめる(WSL2、chroot の外)

`exit` で chroot を出てから実行します。カーネルのソースは大きいので、移行に含めません。

```bash
mkdir -p /mnt/c/Users/ユーザー名/lfs-transfer &&
tar --numeric-owner --xattrs --acls --one-file-system \
    --exclude=./sources/linux-7.1.8 \
    -C /mnt/lfs -cf /root/backup/lfs-ch10-kernel.tar . &&
cp /root/backup/lfs-ch10-kernel.tar /mnt/c/Users/ユーザー名/lfs-transfer/ &&
cp /mnt/lfs/boot/config-7.1.8 "/mnt/c/Users/ユーザー名/OneDrive/デスクトップ/lfs-distro/config/" &&
sha256sum /root/backup/lfs-ch10-kernel.tar &&
echo "=== OK: まとめ ==="
```

表示された長い英数字(チェックサム)は、B-3 で使います。カーネルの設定は、リポジトリの `config/` にも保存されます。

### B-2. VM の状態を保存して、ファイルを送る(PowerShell)

VM の電源が切れた状態で始めます。`ユーザー名` は、VM の Debian の一般ユーザー名に置き換えます。

```powershell
$vbox = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
& $vbox snapshot lfs-host take before-transfer
& $vbox startvm lfs-host
```

Debian が起動してから実行します。

```powershell
scp -P 2222 C:\Users\ユーザー名\lfs-transfer\lfs-ch10-kernel.tar ユーザー名@127.0.0.1:
```

### B-3. 書き込み先を確認する(VM の Debian)

```powershell
ssh -p 2222 ユーザー名@127.0.0.1
```

`su -` で root になってから実行します。

```bash
LFS=/mnt/lfs
LFS_DISK=/dev/disk/by-id/ata-VBOX_HARDDISK_LFSTARGET
TARFILE=/home/ユーザー名/lfs-ch10-kernel.tar
ROOT_PART=$(blkid -o device -t TYPE=ext4 "$LFS_DISK"-part*)
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS "$LFS_DISK"
echo "書き込み先: $ROOT_PART -> $(readlink -f "$ROOT_PART")"
sha256sum "$TARFILE"
```

次の3つを確認します。1つでも違えば中止してください。

- ディスクの大きさが **100G**
- 書き込み先が1行だけで、100G ディスクの ext4 の区画
- チェックサムが B-1 と同じ

### B-4. 書き込む(VM の Debian)

**LFS の区画を初期化します。** 8.4 までの古い状態は消えます(B-2 のスナップショットには残ります)。`mkfs.ext4` が `Proceed anyway?` と聞くので、`y` を入力します。B-3 と同じ画面で実行してください。

```bash
if [ -b "$ROOT_PART" ] && [ -f "$TARFILE" ]; then
  mountpoint -q $LFS && umount -R $LFS
  FSID=$(blkid -s UUID -o value "$ROOT_PART") &&
  mkfs.ext4 -U "$FSID" "$ROOT_PART" &&
  mkdir -p $LFS &&
  mount "$ROOT_PART" $LFS &&
  tar --numeric-owner --xattrs --xattrs-include='*' --acls -C $LFS -xpf "$TARFILE" &&
  ls $LFS/boot &&
  echo "=== OK: 書き込み ==="
else
  echo "B-3 の変数が正しくありません"
fi
```

区画の識別番号(UUID)は、変えずに作り直しています。Debian の側の設定が壊れないようにするためです。

## C. fstab と GRUB(VM)

### C-1. chroot に入る(VM の Debian の root)

```bash
if mountpoint -q /mnt/lfs; then
  LFS=/mnt/lfs
  mountpoint -q $LFS/dev     || mount -v --bind /dev $LFS/dev
  mountpoint -q $LFS/dev/pts || mount -vt devpts devpts -o gid=5,mode=0620 $LFS/dev/pts
  mountpoint -q $LFS/proc    || mount -vt proc proc $LFS/proc
  mountpoint -q $LFS/sys     || mount -vt sysfs sysfs $LFS/sys
  mountpoint -q $LFS/run     || mount -vt tmpfs tmpfs $LFS/run
  if [ -h $LFS/dev/shm ]; then
    install -v -d -m 1777 $LFS$(realpath /dev/shm)
  else
    mountpoint -q $LFS/dev/shm || mount -vt tmpfs -o nosuid,nodev tmpfs $LFS/dev/shm
  fi
  echo "=== OK: mount ==="
else
  echo "LFS の区画がマウントされていません"
fi
```

次の枠は、これだけを貼ります。

```bash
chroot /mnt/lfs /usr/bin/env -i HOME=/root TERM="$TERM" \
    PS1='(lfs chroot) \u:\w\$ ' PATH=/usr/bin:/usr/sbin /bin/bash --login
```

### C-2. 10.2 `/etc/fstab`

本は `/dev/sda2` のような名前を使います。この VM では名前が入れ替わることがあるので、UUID で指定します。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
LFS_DISK=/dev/disk/by-id/ata-VBOX_HARDDISK_LFSTARGET
ROOT_PART=$(blkid -o device -t TYPE=ext4 "$LFS_DISK"-part*)
SWAP_PART=$(blkid -o device -t TYPE=swap "$LFS_DISK"-part*)
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")
SWAP_UUID=$(blkid -s UUID -o value "$SWAP_PART")
if [ -n "$ROOT_UUID" ] && [ -n "$SWAP_UUID" ]; then
cat > /etc/fstab << EOF
# Begin /etc/fstab

# file system  mount-point  type     options             dump  fsck
#                                                              order

UUID=$ROOT_UUID  /     ext4  defaults  1  1
UUID=$SWAP_UUID  swap  swap  pri=1     0  0

# End /etc/fstab
EOF
cat /etc/fstab
echo "=== OK: fstab ==="
else
  echo "区画が見つかりません: root=$ROOT_PART swap=$SWAP_PART"
fi
else
  echo "chroot の外です"
fi
```

### C-3. 10.4 GRUB

GRUB は **LFS のディスクの先頭だけ**に書き込みます。Debian のディスクは変わりません。

`root=` には区画の識別番号(PARTUUID)を使います。ファイルシステムの UUID は、initramfs がないと使えません。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
LFS_DISK=/dev/disk/by-id/ata-VBOX_HARDDISK_LFSTARGET
ROOT_PART=$(blkid -o device -t TYPE=ext4 "$LFS_DISK"-part*)
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")
ROOT_PARTUUID=$(blkid -s PARTUUID -o value "$ROOT_PART")
if [ -n "$ROOT_UUID" ] && [ -n "$ROOT_PARTUUID" ] &&
   grub-install --target=i386-pc "$(readlink -f "$LFS_DISK")"; then
cat > /boot/grub/grub.cfg << EOF
# Begin /boot/grub/grub.cfg
set default=0
set timeout=5

insmod part_msdos
insmod ext2

search --set=root --fs-uuid $ROOT_UUID
set gfxpayload=1024x768x32

menuentry "GNU/Linux, Linux 7.1.8-lfs-13.1-systemd" {
        linux   /boot/vmlinuz-7.1.8-lfs-13.1-systemd root=PARTUUID=$ROOT_PARTUUID ro
}
EOF
cat /boot/grub/grub.cfg
echo "=== OK: GRUB ==="
else
  echo "GRUB を設定できませんでした"
fi
else
  echo "chroot の外です"
fi
```

## ここで止まる

**まだ再起動しないでください。** 11章(バージョン情報のファイルなど)を済ませてから、LFS のディスクだけで起動します。

起動を確認できたら、`C:\Users\ユーザー名\lfs-transfer\` と VM の `/home/ユーザー名/` にある `lfs-ch10-kernel.tar` は削除できます。

## 考えてみること

- ディスクのドライバーをモジュールにすると、なぜ起動できないのか
- GRUB、カーネル、systemd は、それぞれどの順番で何を読み込むか
