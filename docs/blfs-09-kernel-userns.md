# カーネルの作り直し: ユーザー名前空間を有効にする

Firefox などのサンドボックス (保護機能) はユーザー名前空間を使う。10章で作ったカーネルは `CONFIG_USER_NS` が無効だったので、有効にしたカーネルを追加する。

## やり方

- ビルドは WSL2 の LFS (`/mnt/lfs`) で行う。残してある 10章のソースで `scripts/config -e USER_NS` を指定し、`make LOCALVERSION=-userns` で作る
- できたファイルは `C:\Users\ユーザー名\lfs-transfer\kernel-7.1.8-userns.tar` にまとめる
- 名前を `7.1.8-userns` にするので、今のカーネルとモジュールは変わらない

リポジトリの `config/config-7.1.8` と [10章の手順](ch10-commands.md) も、有効にした内容に直してある。

## 実機に入れる

VM の電源を切ってスナップショットを取ってから始める。

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
scp -P 2223 C:\Users\ユーザー名\lfs-transfer\kernel-7.1.8-userns.tar ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash blfs/09-kernel-userns.sh kernel-7.1.8-userns.tar
```

`=== ALL OK: kernel 7.1.8-userns installed ===` が出たら再起動する。GRUB のメニューは、新しいカーネルが自動で選ばれる。

```bash
sudo reboot
```

## 確認

```bash
uname -r ; unshare --user true && echo userns OK
```

`7.1.8-userns` と `userns OK` が出ればよい。

## 起動できないとき

再起動して、GRUB のメニュー (5秒間表示される) で「Linux 7.1.8-lfs-13.1-systemd」を選ぶと、元のカーネルで起動する。起動した後で次を実行すると、GRUB の設定が元に戻る。

```bash
sudo cp /boot/grub/grub.cfg.before-userns /boot/grub/grub.cfg
```
