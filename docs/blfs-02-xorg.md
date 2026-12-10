# 段階2の2: Xorg と Mesa

画面表示の土台を入れます。パッケージが多いので、まとまりごとのスクリプトで進めます。

| まとまり | 内容 | スクリプト |
| --- | --- | --- |
| 2-1 | X のライブラリ群(49個) | [02-1-xlibs.sh](../scripts/blfs/02-1-xlibs.sh) |
| 2-2 | ログインの仕組み(PAM)。`shadow` と `systemd` を作り直す | [02-2-pam.sh](../scripts/blfs/02-2-pam.sh) |
| 2-3 | 画面の描画(Mesa)。VirtualBox 向けの `svga` と予備の `softpipe` のみ | [02-3-mesa.sh](../scripts/blfs/02-3-mesa.sh) |
| 2-4 | X サーバー、入力ドライバー、`startx` | [02-4-xserver.sh](../scripts/blfs/02-4-xserver.sh) |

出典: [BLFS 13.1-systemd の Xorg](https://www.linuxfromscratch.org/blfs/view/13.1-systemd/x/xorg7.html)。コマンドは本の内容(MIT ライセンス)をもとにしています。

## 実行する

PowerShell を、このリポジトリのフォルダーで開いて送ります。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

LFS に接続した画面で実行します。

```bash
sudo bash blfs/02-1-xlibs.sh
```

- 最後に `=== ALL OK: ... ===` が出れば成功
- 途中で止まったら `=== NG: 名前 ===` と、ログの最後が表示される
- もう一度実行すると、済んだものは飛ばして続きから始まる(接続が切れた場合も同じ)

## 2-2(PAM)の注意

- **実行前にスナップショットを取る**(VM の電源を切ってから)
- `sshd` と `sudo` は PAM なしで作ってあるので、失敗しても SSH と `sudo` で直せる
- 成功したら、その接続を残したまま `su -` で root のパスワードが通ることを確認してから、`sudo reboot` する

```bash
sudo bash blfs/02-2-pam.sh
```

## 2-3(Mesa)

```bash
sudo bash blfs/02-3-mesa.sh
```

LLVM を使わない構成にした。`svga` を使うには、VM の「3D アクセラレーション」を有効にする(2-4 で行う)。もし予備の `softpipe` で画面を出すことになり、`couldn't get an RGB, Double-buffered visual` というエラーが出たら、カーネルの `CONFIG_DRM_VGEM` を有効にして作り直す。

## 2-4(X サーバー)と `startx`

```bash
sudo bash blfs/02-4-xserver.sh
```

成功したら VM の電源を切り、3D アクセラレーションを有効にして起動する(PowerShell)。

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" modifyvm lfs-boot --accelerate-3d on
```

`startx` は SSH ではなく、**VM の画面**で一般ユーザーとしてログインして実行する。

- 小さな端末が3つと時計が開く。「login」と書かれた端末で `exit` すると、X が終了する
- 描画の確認は、X の端末で `glxinfo -B`。`renderer` が `SVGA3D` なら VM の 3D 機能を使っている
- 失敗した場合のログは `~/.local/share/xorg/Xorg.0.log`

## 仕組み

[lib.sh](../scripts/blfs/lib.sh) の `pkg` が、1つのパッケージにつき次の順で処理します。

1. 済んでいれば飛ばす(`/var/lib/blfs-built/` に記録がある)
2. ソースを取得して、チェックサムを確認する
3. 展開して、本のコマンドを実行する(ログは `/sources/blfs/logs/`)

## 考えてみること

- X のライブラリは、なぜ決まった順番でビルドする必要があるのか
