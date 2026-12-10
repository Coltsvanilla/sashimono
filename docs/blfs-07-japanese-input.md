# BLFS 段階2の7: 日本語入力 (ibus と Anthy)

起動した LFS (`lfs-boot`) で日本語を入力できるようにする。

> 段階5で、標準のかな漢字変換を Mozc に変えた([stage5-mozc.md](stage5-mozc.md))。Anthy は今も入っていて、ibus の設定から選べる。

## 入れるもの

| 内容 | パッケージ |
| --- | --- |
| ビルドと設定の保存 | Vala、dconf |
| 入力の仕組み | ibus (Unicode の文字データを含む) |
| かな漢字変換 | anthy-unicode、ibus-anthy (本にないので配布元から取得) |

スクリプトは次の設定もする。

- 入力の切り替えは **Ctrl+Space** (Super+Space でもよい)
- Anthy に切り替えると、すぐにひらがなで入力できる
- ログインすると ibus が起動する (`/etc/xdg/autostart/ibus-daemon.desktop`)
- アプリが ibus を使う環境変数を `/etc/environment` に書く

## 実行

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash blfs/07-japanese-input.sh
```

`=== ALL OK: Japanese input ===` が出たら、環境変数を反映させるために再起動する。

```bash
sudo reboot
```

## 使い方

1. ログインすると、パネルの右上にキーボードのアイコンが出る
2. 端末などで **Ctrl+Space** を押して Anthy に切り替える
3. ローマ字で入力する。**Space** で変換、**Enter** で確定
4. もう一度 **Ctrl+Space** で英字入力に戻る

確認の例: `nihongo` と入力して Space を押すと「日本語」になる。

## 後で検討すること

Anthy の変換精度に不満があれば、Mozc を試す。
