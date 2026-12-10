# BLFS 段階2の3: 日本語フォント

起動した LFS (`lfs-boot`) に日本語フォントを入れる。

## 入れるもの

[Noto CJK](https://github.com/notofonts/noto-cjk) の日本語版 (ライセンスは SIL OFL 1.1)。

| 用途 | フォント | 版 |
| --- | --- | --- |
| ゴシック体 (sans-serif) | Noto Sans CJK JP (Regular, Bold) | Sans2.004 |
| 明朝体 (serif) | Noto Serif CJK JP (Regular, Bold) | Serif2.003 |
| 等幅 (monospace) | Noto Sans Mono CJK JP (Regular) | Sans2.004 |

スクリプトは次の設定もする。

- `/usr/share/fonts/noto-cjk/` にフォントを置く
- `/etc/fonts/local.conf` で、英数字は DejaVu、日本語は Noto の順にする
- 表示確認用の `/usr/local/share/ja-sample.txt` を作る

Fontconfig 本体は 2-1 の X ライブラリで導入済み。

## 実行

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash blfs/03-fonts.sh
```

最後に `=== ALL OK: Japanese fonts ===` が出れば完了。

## 表示の確認

VM の画面のコンソールにログインして `startx` し、xterm で実行する。フォントを入れる前から X を起動していた場合は、いったん終了して `startx` し直す(起動中の xterm には反映されず、日本語が四角になる)。

```bash
cat /usr/local/share/ja-sample.txt
```

日本語の3行が読めればよい。コンソール (X の外) では日本語は表示できない。

日本語の入力はまだできない (ibus と変換エンジンは後で入れる)。
