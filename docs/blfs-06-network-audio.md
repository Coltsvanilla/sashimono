# BLFS 段階2の6: ネットワークと音

起動した LFS (`lfs-boot`) に NetworkManager と PipeWire を入れる。

## まとまり

| スクリプト | 内容 |
| --- | --- |
| `06-1-network.sh` | NetworkManager と、パネルに出る操作画面 (nm-applet)。入れるだけで切り替えない |
| `06-2-audio.sh` | ALSA、PipeWire、WirePlumber、パネルの音量調節 |
| `06-3-switch-network.sh` | ネットワークの管理を systemd-networkd から NetworkManager に切り替える |

本と違うところは各スクリプトの先頭に書いてある。

## 準備 (VirtualBox)

`lfs-boot` は音の出力が無効になっている。VM の電源を切ってから有効にして、スナップショットも取る (Windows の PowerShell)。

```powershell
$vb = "$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe"
& $vb modifyvm lfs-boot --audio-out on
& $vb snapshot lfs-boot take before-network
```

## インストール

PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash -c 'bash blfs/06-1-network.sh && bash blfs/06-2-audio.sh'
```

`=== ALL OK: audio ===` が出たら完了。

## ネットワークの切り替え

**VM の画面の Xfce** で端末を開いて実行する (SSH で実行すると、途中で切れることがある)。

```bash
sudo bash blfs/06-3-switch-network.sh
```

`=== ALL OK: NetworkManager is now managing the network ===` が出れば完了。60秒以内に HTTPS でつながらないときは、自動で元の systemd-networkd に戻る。

終わったら再起動する。

```bash
sudo reboot
```

## 確認

ログインして、次を確かめる。

1. パネルの右上に、ネットワークのアイコンが出る
2. 端末で音を鳴らす。Windows 側で音が聞こえればよい

   ```bash
   speaker-test -t sine -f 440 -l 1
   ```

3. SSH で接続できる

音量のアイコンは自動では出ない。パネルを右クリックして「パネル」→「新しいアイテムを追加」から「PulseAudio プラグイン」を追加する。

## 後で入れるもの

- Wi-Fi (wpa_supplicant、カーネルの設定とファームウェア)
- Wi-Fi のパスワードを保管する gnome-keyring
