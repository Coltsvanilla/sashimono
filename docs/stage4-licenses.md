# 段階4の7: ライセンスの確認と、ソースの提供

ISO を公開する(人に配る)ときの準備。配らず自分で使うだけなら、この段階は急がない。

## 道具

| 道具 | 内容 |
|---|---|
| `tools/license-scan.sh` | ビルドに使った全ソース(LFS と BLFS の tarball、299 件)から、COPYING や LICENSE の文面を取り出して、ライセンスを自動で判定する。`docs/licenses.tsv`(表)と `docs/licenses.md`(読む用)を作る。WSL で数分 |
| `tools/make-source-bundle.sh` | ISO と一緒に公開する「対応するソース」を集める。全 tarball とパッチ(320 ファイル、約 1.2GB)、チェックサム(`SHA256SUMS`)、作ったときのリポジトリのコミット(`repo-commit.txt`)。ハードリンクで集めるので速い。出力は `/mnt/sashimono-sources` |
| `docs/licenses-notes.md` | 自動判定では分からないことのメモ(Firefox の商標、フォントの条件、LFS の本の文章など)。`licenses.md` の末尾に入る |

```
# WSL の Debian の root で
bash tools/license-scan.sh            # ソースを足したり、版を上げたりしたら、もう一度
bash tools/make-source-bundle.sh      # ISO を公開するときに
```

## 結果(2026-12-09)

- 全 299 件のうち、自動で判定できなかったのは 5 件(encodings、font-adobe-utopia-type1、font-alias、font-ibm-type1、iana-etc)。いずれも X.org のフォントやデータで、個別の許諾文がある。公開する前に文面を読む
- 件数の多い順に、MIT 系、GPL-2.0、HPND(X.org 系)、GPL-3.0、LGPL-2.1。ほとんどが、再配布を認める自由なライセンス
- 自動判定の精度は低い(最初は、GPL の文面にある他のライセンス名を拾って、AGPL が 47 件と出た)。今は「GNU … Public License Version N」と続く形と、SPDX の識別子を探す。それでも**目安**で、法的な判断ではない

## 決めたこと(2026-12-09)

1. **このリポジトリのライセンス**: MIT(`LICENSE`)。同梱するソフトは、それぞれのライセンスのまま
2. **Firefox**: ISO に入れる。Mozilla の公式バイナリを**改変せずに**配る。公開する前に、Mozilla の最新の配布の方針を確認する
3. **名前**: `Sashimono`(`config/distro.conf`)。初めは `SOIA` だったが、2026-12-10 にウェブと GitHub で調べて、同じ名前の Linux の OS などが見つかったので変えた([licenses-notes.md](licenses-notes.md))。日本の商標の検索(J-PlatPat)は、まだ

## 公開する前に、まだ残っていること

- ~~判定できなかった 5 件の文面を読む~~(2026-12-10 に読み、手書きの表に足した。「要確認」は 0 件)
- 名前の重複の確認(上の 3。2026-12-10 に Sashimono に変えた。J-PlatPat は利用者が調べる)
- Mozilla の配布の方針の確認(上の 2。返事を待っている)

## システムに入れる文面(2026-12-10)

MIT や BSD などは「著作権表示と許諾文を、配布物に残す」ことを求める。そのため、ビルドの最後に `scripts/blfs/24-licenses.sh` が次を入れる(pacman のパッケージ `sashimono-licenses`)。

- `/usr/share/licenses/名前/`: ビルドに使った各ソースの tarball にある COPYING、LICENSE、LICENSES/ など(`tools/license-scan.sh --collect`)。ビルドのときに入れたもの(vscodium、mozc、linux-firmware、wpa_supplicant、goose など)は、そのまま
- tarball ではないもの: Noto CJK の OFL(配布元のタグから取る)、Unicode のデータと VSCodium の日本語の言語パックの文面(`config/licenses/` に置いた)
- `/usr/share/licenses/sashimono/LICENSE`: このリポジトリの `LICENSE`(LFS と BLFS の本の、命令の部分の著作権表示も入っている)
- `/usr/share/doc/sashimono/licenses.md` と `.tsv`: この一覧

いまのツリーで、320 個のディレクトリ、7.5 MiB(圧縮すると 0.5 MB ほど。ISO の余裕は 26 MB)。

## ソースの提供のしかた

GPL/LGPL のソフトのバイナリを配るときは、対応するソースも提供する(詳しくは `docs/licenses-notes.md` の最後)。
ISO を公開する場所に、次を一緒に置く。

- `/mnt/sashimono-sources` の中身(ソースとパッチ、`SHA256SUMS`)
- このリポジトリの `repo-commit.txt` のコミット(スクリプトとカーネルの設定。GitHub の公開リポジトリのコミットの URL を書けばよい)

## 限界

- 自動判定は、COPYING などが tarball の浅い所にあるものだけを調べる。深い所にある第三者のコード(ソースの中に取り込まれた別のライブラリ)は、見ていない
- Firefox は公式のバイナリなので、ソースは同梱していない(Mozilla が公開している。ESR の版を指定して、URL を書く必要がある)
- バイナリの中に静的に入る部品(コンパイラのランタイムなど)や、ビルドの道具(ホストの Debian)のライセンスは、数えていない
