# WSL2 でのビルド(8〜10章)

## なぜ WSL2 を使うか

この PC では Windows の仮想化ベースのセキュリティが動いているため、VirtualBox は代替の方式で動き、Glibc のテスト中に何度も数分間止まった。WSL2 は Windows のハイパーバイザー上で直接動くので、保護を有効にしたままビルドできる。

ただし WSL2 は専用のカーネルを使うので、**作った LFS を起動することはできない**。

| 章 | 作業する場所 |
| --- | --- |
| 2〜7章 | VirtualBox の VM(完了) |
| 8〜9章 | WSL2 の Debian |
| 10章のカーネル | WSL2 の Debian |
| 10章の fstab と GRUB、11章 | ファイルを VM の LFS ディスクに戻して作業し、起動を確認する([ch10-commands.md](ch10-commands.md)) |

LFS の本は WSL2 を想定していない。本と違う結果が出た場合は、WSL2 の影響も疑う。

## ビルドを始める手順

Windows のターミナルで、WSL の Debian に root で入る。

```powershell
wsl -d Debian -u root
```

chroot に入る。

```bash
lfs-chroot
```

`lfs-chroot` は [scripts/lfs-chroot.sh](../scripts/lfs-chroot.sh) を `/usr/local/sbin/` に置いたもの。仮想ファイルシステムをつないで chroot に入る。並列数は 8(`JOBS=4 lfs-chroot` で変更できる)。

プロンプトが `(lfs chroot)` になったら、[ch08-commands-1.md](ch08-commands-1.md) の枠を順に貼る。ファイル内の「始める前に」は VM 用なので、WSL2 では不要。

## 注意

- **ビルド中はターミナルのウィンドウを閉じない。** 閉じると WSL が停止し、作業も止まる
- ビルド中は PC をスリープさせない
- LFS のファイルは WSL の中の `/mnt/lfs` にある。`wsl --unregister Debian` を実行するとすべて消える
- 8.23 GMP は、ビルドした PC の CPU に合わせて最適化されている。**別の PC に配る段階では、本の GMP のページにある汎用向けの指定で作り直す**

## 復元

WSL にはスナップショットがないので、区切りのよいところで `tar` にまとめて残す。WSL の Debian に root で入り(chroot の外で)実行する。

```bash
tar --numeric-owner --xattrs --acls --one-file-system -C /mnt/lfs -cf /root/backup/名前.tar .
```

| ファイル(`/root/backup/`) | 状態 |
| --- | --- |
| `lfs-after-8.4.tar` | 8.4 まで |
| `lfs-ch08-part1.tar` | 8.32 まで |
| `lfs-ch08-packages.tar` | 8.82 まで(削除作業の前) |
| `lfs-ch08-done.tar` | 8章の完了 |
| `lfs-ch09-done.tar` | 9章の完了 |
| `lfs-ch10-kernel.tar` | **カーネルのビルドまで**(VM に移行した内容。カーネルのソースは含まない) |
