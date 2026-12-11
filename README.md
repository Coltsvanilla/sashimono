# Sashimono(指物)

[Linux From Scratch](https://www.linuxfromscratch.org/)(LFS)と BLFS の本をもとに、一から組み立てた、日本語のデスクトップ Linux です。
名前の「指物」は、釘を使わずに木を組み合わせて家具や道具を作る、日本の木工の技です。

> **試験版(0.1 "first-light")です。** 個人が学びながら作ったもので、**保証はありません**。
> 大切なデータのある機械には入れないでください。インストールすると、選んだディスクの中身は**全部消えます**。

[English summary below](#english)

## 入っているもの

- デスクトップ: Xfce(LightDM でログイン)
- 日本語: 表示は日本語、日本語配列のキーボード、Noto CJK フォント、日本語入力は Mozc(ibus。**半角/全角** キーで、ひらがなと英数を切り替え)
- ブラウザー: Firefox ESR(Mozilla の公式のバイナリを、そのまま)
- 開発: VSCodium(日本語の言語パック入り)、Git、Python、GCC、[Goose 言語](https://github.com/aardappel/goose)、Claude Code を入れる道具
- ノートパソコン: Wi-Fi(NetworkManager)、音、画面の明るさ、電池の表示
- 更新: パッケージ管理は pacman。`sashimono-update` で、署名を確かめてから更新します

## 動かせる機械

- 64 ビットの PC(x86_64)。UEFI と、古い BIOS の両方で起動できます
- **Secure Boot はオフにしてください**(署名した起動の仕組みに、まだ対応していません)
- メモリ: 4GB 以上をおすすめします(ライブ起動では、変更がメモリに入ります)
- インストール先のディスク: 16GB 以上

## 試す・インストールする

1. [Releases](https://github.com/Coltsvanilla/sashimono/releases) から、ISO と `SHA256SUMS`、`SHA256SUMS.sig` をダウンロードします
2. 壊れていないか、本物かを確かめます(下の「ダウンロードを確かめる」)
3. ISO を USB メモリに書きます。中身は消えます
   - Windows: [Rufus](https://rufus.ie/) で ISO を選び、聞かれたら **DD イメージモード** で書きます
   - Linux: `sudo dd if=sashimono-0.1-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync`(`/dev/sdX` は USB メモリ。間違えると別のディスクが消えます)
4. USB メモリから起動すると、パスワードなしで、そのままデスクトップが出ます(ライブ起動。電源を切ると変更は消えます)
5. インストールするときは、端末で `sudo sashimono-install` を実行します。ディスク、ホスト名、ユーザー名、パスワードを聞かれます
6. 終わったら電源を切り、USB メモリを抜いてから起動します

**インストールが終わるまで、USB メモリを抜かないでください**(ライブのシステムは、USB メモリを読み続けています)。

## ダウンロードを確かめる

```
sha256sum -c SHA256SUMS --ignore-missing
gpg --import sashimono-signing-key.asc
gpg --verify SHA256SUMS.sig SHA256SUMS
```

署名の鍵の指紋は `0293 D61D 0852 7E48 DB7E  36F5 2341 0C61 9AF3 B13F`(Sashimono Package Signing)です。
同じ鍵で、更新のパッケージにも署名しています。

## 更新

```
sudo sashimono-update check    # 更新できるものを表示する(何も入れない)
sudo sashimono-update apply    # 全部を新しくする
```

LFS と BLFS のセキュリティの助言を、**月に 1 回ほど**確かめ、直せるものは更新を出します。できる範囲で行うもので、約束はできません。

## 分かっている制限

- 試験版です。インストーラーは、ディスク全体を使う形だけです(ほかの OS と並べて入れることはできません)
- キーボードは、日本語配列(JIS)が既定です。英語配列(US)の機械では、Xfce の「設定」→「キーボード」→「レイアウト」で英語に変えてください
- AMD と NVIDIA の GPU は、ドライバを入れましたが、実機では確かめていません。Intel は確かめました
- 実機で確かめた機種は、まだ少ないです。動いた機種・動かなかった機種を、[Issues](https://github.com/Coltsvanilla/sashimono/issues) で教えてもらえると助かります
- Wi-Fi の機器のファームウェア(linux-firmware の一部)は、ソースが公開されていないバイナリです

## ソースとライセンス

- このリポジトリのスクリプト、設定、文書: [MIT ライセンス](LICENSE)。LFS と BLFS の本から取った手順(命令の部分)も MIT です
- 同梱しているソフトウェアは、それぞれのライセンスに従います。一覧は [docs/licenses.md](docs/licenses.md)、システムの中では `/usr/share/doc/sashimono/licenses.md` と `/usr/share/licenses/` にあります
- GPL などのソフトの、対応するソースは、Releases に ISO と一緒に置いています
- 「Firefox」の名前とロゴは Mozilla Foundation の商標です。Sashimono は Mozilla の公式のバイナリを、改変せずに入れています
- 作り方(ビルドの手順)は `scripts/` と `docs/` にあります。WSL2 の Debian の上で、`scripts/lfs/build-all.sh` が一から組み立てます

---

## English

**Sashimono** is a Japanese-language desktop Linux distribution built from scratch with the [Linux From Scratch](https://www.linuxfromscratch.org/) and BLFS books.
The name comes from *sashimono*, a Japanese woodworking craft that joins wood without nails.

- **This is a test release (0.1 "first-light") made by one person while learning. There is NO WARRANTY.** Installing erases the whole target disk.
- Desktop: Xfce, Japanese UI, Japanese (JIS) keyboard layout by default, Mozc input (toggle with the Hankaku/Zenkaku key), Firefox ESR (unmodified official binary), VSCodium, Git.
- Runs on 64-bit PCs (x86_64) with UEFI or BIOS. **Turn Secure Boot off.** 4 GB RAM or more is recommended; installing needs a 16 GB or larger disk.
- Write the ISO to a USB stick (Rufus in DD mode, or `dd`), boot it to try the live desktop, then run `sudo sashimono-install` to install.
- Verify downloads with `SHA256SUMS` and its signature (key fingerprint `0293D61D08527E48DB7E36F523410C619AF3B13F`).
- Update with `sudo sashimono-update apply`. Security advisories are checked about once a month, on a best-effort basis.
- Scripts and docs are under the [MIT License](LICENSE). Bundled software keeps its own licenses ([docs/licenses.md](docs/licenses.md)); corresponding source code is published with each release.
