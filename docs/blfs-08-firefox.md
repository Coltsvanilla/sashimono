# BLFS 段階2の8: Firefox (Web ブラウザー)

起動した LFS (`lfs-boot`) に Firefox ESR (長期サポート版) の日本語版を入れる。

## 本と違うところ

本はソースからビルドする (Rust、LLVM などが必要で何時間もかかる)。ここでは [Mozilla の公式バイナリ](https://releases.mozilla.org/pub/firefox/releases/) を入れる。ソースからのビルドは段階3で検討する。

## 実行

Windows の PowerShell で、リポジトリのフォルダから実行する。

```powershell
scp -P 2223 -r scripts/blfs ユーザー名@127.0.0.1:
ssh -p 2223 ユーザー名@127.0.0.1
```

接続した先で実行する。

```bash
sudo bash blfs/08-firefox.sh
```

`=== ALL OK: Firefox ===` が出れば完了。再起動は要らない。

## 使い方

ドックの地球のアイコン、またはメニューの「インターネット」から起動する。最初の起動では利用規約の確認画面が出る。診断情報の送信は、同じ画面の「診断情報と対話データを管理する」で変えられる。

## 更新

Firefox のフォルダーの中は、公式のまま変えない(2026-12-10 まで、自動更新を止める設定のファイルを足していたが、やめた。[licenses-notes.md](licenses-notes.md))。`/opt` は root の場所なので、Firefox は自分を書き換えられず、新しい版があると知らせるだけ。セキュリティの修正を取り込むには、[08-firefox.sh](../scripts/blfs/08-firefox.sh) の `VERSION` と `SHA256` を新しい版に書き換えて、実行し直す(配るときは、パッケージにして `sashimono-update` で届ける)。

## 今の制限

- カーネルで `CONFIG_USER_NS` が無効なので、Firefox の保護機能 (サンドボックス) の一部が使えない。カーネルを作り直すときに有効にする
- H.264 など一部の形式の動画は、FFmpeg を入れるまで再生できない可能性がある
