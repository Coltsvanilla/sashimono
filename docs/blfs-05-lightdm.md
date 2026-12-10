# BLFS 段階2の5: LightDM (ログイン画面)

起動した LFS (`lfs-boot`) にログイン画面を入れて、`startx` なしで Xfce に入れるようにする。

## 入れるもの

| 内容 | パッケージ |
| --- | --- |
| LightDM が使う部品 | libgpg-error、libgcrypt、Perl モジュール4つ、intltool、iso-codes、libxklavier |
| 権限の仕組み (メニューからの再起動、電源オフ) | duktape、polkit |
| ログイン画面 | LightDM、lightdm-gtk-greeter、lightdm.service |

本と違うところはスクリプトの先頭に書いてある。

## 実行

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash blfs/05-lightdm.sh
```

`=== ALL OK: LightDM ===` が出たら、再起動する。この時点ではまだ自動起動しないので、コンソールの画面に戻る。

```bash
sudo reboot
```

## 試してから自動起動にする

1. SSH で接続し直して、手で起動する。

   ```bash
   sudo systemctl start lightdm
   ```

2. VM の画面にログイン画面が出る。作ったユーザーでログインして、Xfce が表示されることを確かめる。
3. 確認できたら、SSH の画面で自動起動にする。

   ```bash
   sudo systemctl enable lightdm
   ```

次の起動から、ログイン画面が出る。

## うまくいかないとき

SSH は LightDM と関係なく使える。

```bash
sudo systemctl stop lightdm      # ログイン画面を止める
sudo systemctl disable lightdm   # 自動起動をやめる
```

ログは `/var/log/lightdm/` にある (`sudo` が必要)。
