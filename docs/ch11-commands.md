# 11章: 仕上げと最初の起動

出典: [LFS 13.1-systemd 11章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter11/theend.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter11/theend.html))。コマンドは本の内容(MIT ライセンス)をもとに、安全のための判定と、起動用の VM を作る手順を足したものです。

11.2「ユーザー登録」は任意なので省いています。

## 11.1 バージョン情報(VM の chroot の中)

`first-boot` はこのシステムの開発名です。好きな名前に変えてかまいません。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
echo 13.1-systemd > /etc/lfs-release

cat > /etc/lsb-release << "EOF"
DISTRIB_ID="Linux From Scratch"
DISTRIB_RELEASE="13.1-systemd"
DISTRIB_CODENAME="first-boot"
DISTRIB_DESCRIPTION="Linux From Scratch"
EOF

cat > /etc/os-release << "EOF"
NAME="Linux From Scratch"
VERSION="13.1-systemd"
ID=lfs
PRETTY_NAME="Linux From Scratch 13.1-systemd"
VERSION_CODENAME="first-boot"
HOME_URL="https://www.linuxfromscratch.org/lfs/"
RELEASE_TYPE="stable"
EOF
echo "=== OK: 11.1 ==="
else
  echo "chroot の外です"
fi
```

## 11.3 取り外して電源を切る

chroot を出ます。

```bash
logout
```

VM の Debian の root で実行します。

```bash
LFS=/mnt/lfs
umount -v $LFS/dev/pts
mountpoint -q $LFS/dev/shm && umount -v $LFS/dev/shm
umount -v $LFS/dev
umount -v $LFS/run
umount -v $LFS/proc
umount -v $LFS/sys
umount -v $LFS && echo "=== OK: 取り外し ==="
```

```bash
shutdown -h now
```

## 起動用の VM を作る(PowerShell)

LFS のディスクだけをつないだ VM `lfs-boot` を作ります。ディスクはコピーするので、`lfs-host` は変わりません。`lfs-host` の電源が切れた状態で実行します。

```powershell
$vbox = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$disk = "C:\Users\ユーザー名\VirtualBox VMs\lfs-boot\lfs.vdi"
$id = ((& $vbox showvminfo lfs-host --machinereadable | Select-String '"SATA-ImageUUID-1-0"').Line -split '"')[3]
& $vbox createvm --name lfs-boot --ostype Linux_64 --register
& $vbox modifyvm lfs-boot --memory 8192 --cpus 4 --ioapic on --rtc-use-utc on --graphicscontroller vmsvga --vram 128 --nic1 nat --nic-type1 82540EM --mouse usbtablet --usb-ohci on --audio-enabled on --audio-controller hda
& $vbox storagectl lfs-boot --name SATA --add sata --controller IntelAhci --portcount 1
& $vbox clonemedium disk $id $disk
& $vbox storageattach lfs-boot --storagectl SATA --port 0 --device 0 --type hdd --medium $disk
& $vbox startvm lfs-boot
```

## 起動の確認

`lfs login:` が出たら、`root` と、8章で決めたパスワードでログインします。

```bash
cat /etc/os-release
systemctl --failed
ip -brief address
ping -c 3 www.linuxfromscratch.org
```

- `systemctl --failed` の一覧が空なら、起動時に失敗したサービスはない
- `ip` の表示で、`en` で始まる接続にアドレス(`10.0.2.15` など)があれば、ネットワークは動いている

電源を切るには `shutdown -h now` を実行します。

## SSH で接続できるようにする

VM の画面には貼り付けができないので、OpenSSH を入れて PowerShell から接続します。LFS にはソースを取得する道具がないため、次の方法を使いました。

1. Windows で OpenSSH と BLFS Systemd Units のソースを取得し、チェックサムを確認する
2. ソースと [scripts/blfs-openssh.sh](../scripts/blfs-openssh.sh) を `tar` にまとめ、`VBoxManage convertfromraw` で追加ディスクにする
3. `lfs-boot` につなぎ、`--natpf1 "ssh,tcp,127.0.0.1,2223,,22"` でポートを転送する
4. LFS に root でログインし、`tar -xf /dev/sdb` の後に `bash blfs-openssh.sh ユーザー名` を実行する

接続は次のとおりです。root では直接ログインできないので、必要なときは `su -` を使います。

```powershell
ssh -p 2223 ユーザー名@127.0.0.1
```

## 考えてみること

- ここまでで、電源投入からログインまでに何が起きているか説明できるか
