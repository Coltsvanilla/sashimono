# Sashimono 0.1 "first-light" リリースノート

Sashimono(指物)の最初の公開版です。LFS 13.1-systemd と BLFS の本をもとに、一から組み立てた日本語のデスクトップ Linux です。

> **試験版です。保証はありません。** インストールすると、選んだディスクの中身は全部消えます。

## ダウンロード

| ファイル | 内容 |
|---|---|
| `sashimono-0.1-x86_64.iso` | ライブ起動とインストールができる ISO(USB メモリや DVD に書いて使う) |
| `SHA256SUMS` | ISO と公開鍵のチェックサム |
| `SHA256SUMS.sig` | `SHA256SUMS` の署名 |
| `sashimono-signing-key.asc` | 署名の公開鍵(指紋 `0293 D61D 0852 7E48 DB7E  36F5 2341 0C61 9AF3 B13F`) |
| `sashimono-0.1-sources-lfs.tar` | 対応するソース(LFS の分)と、ビルドのスクリプト、ソースのチェックサム(`SHA256SUMS`) |
| `sashimono-0.1-sources-blfs.tar` | 対応するソース(BLFS の分。デスクトップなど) |
| `sashimono-0.1-sources-gpu.tar` | 対応するソース(2026-12-12 に足した、GPU のドライバのための LLVM と SPIRV の部品) |
| `sashimono-0.1-sources.sha256` | 上の 3 つの tar のチェックサム |

確かめ方、USB メモリへの書き方、インストールのしかたは、README を見てください。

## 2026-12-12 に、ISO をもう一度差し替えました(画面の描画が重かった不具合と、音)

実機で、画面の描画(ウィンドウの動き、Firefox、VSCodium)が、実用にならないほど重いことがありました。Mesa(画面を描く部品)を、VirtualBox 用のドライバと、CPU で描く予備の仕組み(softpipe)だけで作っていて、実機の GPU のドライバが入っていなかったためです。

- **Intel(iris、crocus)、AMD(radeonsi、r600)、NVIDIA(nouveau)の GPU のドライバを入れました。** GPU が使えないときの予備は、softpipe より速い llvmpipe にしました
- カーネルに、AMD、NVIDIA、新しい Intel の GPU のドライバを足しました。CPU の速さを、必要に応じて変える方式を標準にしました
- GPU のファームウェア(Intel、AMD、NVIDIA の一部)を入れました
- **スピーカーの音がホワイトノイズになる不具合を直しました。** カーネルに、音のチップ(Realtek、HDMI など)のドライバが入っていなかったためです。東芝 dynabook B65/J で、YouTube の音が正しく出ることを確かめました。HDMI の音も出るようになるはずですが、まだ確かめていません

東芝 dynabook B65/J(Intel HD Graphics 620)で、描画が `Mesa Intel(R) HD Graphics 620` の GPU で行われることを確かめました。**AMD と NVIDIA の機械では、まだ確かめていません。** NVIDIA の Turing 以降は、ファームウェアが大きいので入れていません(CPU で描きます)。

**すでにインストールした方**は、`sudo sashimono-update apply` で更新し(約 175 MB。同じ日の昼の更新を受け取ったあとなら、カーネルだけの約 43 MB)、再起動してください。更新で、新しいカーネルと GPU のドライバと音のドライバが入ります。起動できなければ、GRUB の「前のカーネル」で起動できます。

対応するソースは、新しく `sashimono-0.1-sources-gpu.tar`(LLVM と SPIRV の部品)を足しました。

## 2026-12-11 の夜に、ISO をもう一度差し替えました

実機(東芝 dynabook B65/J)で試して見つかった、次の 2 つを直しました。

- **ISO を USB メモリに書いて起動すると、ライブのデスクトップが出ずに止まっていました。** ISO の中の Mac 用の区画にも同じ名前が付いていて、起動の最初の手順がそちらを選んでいたためです(DVD や VM の光学ドライブでは起きません)。
- **ノートパソコンの、明るさや音量の特別なキー(Fn キーとの組み合わせなど)が効かないことがありました。** 東芝、Lenovo、富士通、Panasonic、Sony、Dell、HP、ASUS、Acer、Intel の、キーを受け取るドライバをカーネルに足しました。

更新の置き場には、直したカーネル(linux 7.3.8-2)と sashimono-base(0.1-4)を置きました。**すでにインストールした方**は、`sudo sashimono-update apply` で更新し、再起動すると、キーのドライバが使えるようになります。

## 2026-12-11 に ISO を差し替えました

最初に公開した ISO は、pacman(更新の仕組み)が、パッケージをダウンロードして入れたあと、最後まで終わらずに止まる不具合がありました(curl 8.20 以降と pacman 7.1 の組み合わせで起きる、知られた不具合。Arch Linux と同じ手直しを当てました)。直した ISO に差し替え、更新の置き場にも、直した pacman(7.1.0-2)を置きました。

**差し替える前の ISO をインストールした方**は、最初の 1 回だけ、更新を次の 2 つに分けて行ってください(ダウンロードと、入れることを分けると、止まりません)。

```
sudo pacman -Syuw --noconfirm
sudo pacman -Su --noconfirm
```

これで直った pacman が入り、そのあとは、いつもどおり `sudo sashimono-update apply` で更新できます。

すでに更新が止まってしまった場合は、Ctrl+C で止めてから、次を実行し、そのあとで上の 2 つを行ってください(パッケージ自体は入り終わっていて、止まったのは最後の後片付けです)。

```
sudo rm -f /var/lib/pacman/db.lck
sudo ldconfig
```
差し替えたあとの ISO は、`SHA256SUMS` のチェックサムで見分けられます。

## 主な内容

- デスクトップ: Xfce 4.20、LightDM、日本語の表示、Noto CJK フォント
- 日本語入力: Mozc 3.35(ibus 1.5。「半角/全角」キーで、ひらがなと英数を切り替え)
- キーボード: 日本語配列(JIS)が標準
- ブラウザー: Firefox 153.9.0esr(Mozilla の公式のバイナリを、改変せずに)
- 開発: VSCodium 1.143(日本語の言語パック入り)、Git 2.56、Python 3.14、GCC 16.2、Goose 2026.6、Claude Code を入れる道具
- ネットワーク: NetworkManager 1.58、Wi-Fi(wpa_supplicant 2.12.2。Intel、Atheros、Realtek、MediaTek、Broadcom の機器のファームウェア入り)
- 音: PipeWire 1.6(PulseAudio 向けのアプリも、そのまま鳴る)
- ノートパソコン: 電池の表示、画面の明るさ、スリープ(UPower、xfce4-power-manager)
- 土台: Linux 7.3.8、glibc 2.44、systemd 261.2、Mesa 26.1、X.Org Server 21.1.26
- パッケージ管理: pacman 7.1(署名を確かめる)。更新は `sudo sashimono-update apply`
- インストーラー: `sudo sashimono-install`(UEFI と BIOS の両方で起動できるように入れる)

公開の前に、LFS と BLFS のセキュリティの助言が出ていたパッケージを、全部新しくしました(34 件。カーネルは 7.3 系へ)。

## 動かせる機械

- 64 ビットの PC(x86_64)、UEFI または BIOS
- **Secure Boot はオフ**にしてください
- メモリ 4GB 以上をおすすめします。インストール先のディスクは 16GB 以上

## 分かっている制限

- インストーラーは、ディスク全体を使う形だけです(ほかの OS と並べて入れられません)
- AMD と NVIDIA の GPU は、ドライバを入れましたが、実機では確かめていません(ログイン画面だけ CPU で描くことがあるかもしれません)
- 実機で確かめた機種は、まだ少ないです(東芝 dynabook B65/J で、ライブ起動、Wi-Fi、音、明るさ、電池の表示、インストールとログインを確かめました)
- Secure Boot には対応していません
- 印刷はできません(cups のライブラリだけが入っています)
- 英語配列のキーボードは、Xfce の設定で変えてください

## ライセンスとソース

同梱しているソフトのライセンスの一覧は、システムの中の `/usr/share/doc/sashimono/licenses.md` にあり、各ソフトの文面は `/usr/share/licenses/` にあります。
GPL などのソフトの、対応するソースと、ビルドのスクリプトは、このリリースに一緒に置いています。

## 謝辞

[Linux From Scratch](https://www.linuxfromscratch.org/) と BLFS の本、その日本語訳、そして同梱している各ソフトウェアの作者のみなさんに感謝します。
