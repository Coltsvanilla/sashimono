# 段階5の5: Goose 言語の開発環境

Goose(https://github.com/aardappel/goose)は、Wouter van Oortmerssen さんが作っている、システムプログラミング向けの言語。
ソースを C に変換し、同梱の TinyCC でその場で実行するか、gcc で実行ファイルを作る。
スクリプトは `scripts/blfs/23-goose.sh`。`11-blfs.sh` の一覧で `22-wifi` の後ろに入れてあるので、通しのビルドで一緒に作られる。

## 作り方

Goose は BLFS にないので、配布元の説明(`README.md` と `docs/editors.md`)に従う。

- ソース: `https://github.com/aardappel/goose/archive/refs/tags/v2026.6.tar.gz`(`goose-2026.6.tar.gz` として保存)
- 必要なもの: CMake 3.27 以上(Sashimono は 4.4.2)、C++20 の使えるコンパイラ(GCC)、Ninja。TinyCC はソースに入っている
- 標準ライブラリと TinyCC の部品の場所を、入れる先に決めて作る(`-DGOOSE_STDLIB_PATH=/usr/share/goose/stdlib -DGOOSE_TCC_LIB_PATH=/usr/lib/goose/tcclib`)。決めないと、ビルドしたソースの場所を探してしまう
- CMake にインストールの規則がないので、配布元の配布物を作るスクリプト(`scripts/package_release.py`)と同じもの(`goose`、`tcclib/`、`stdlib/`)を手で置く
- 追加のパッケージ(`GOOSE_BUILTIN_LIBS`)は組み込まない。使うときに、使う人の `~/.goose` に作られる
- ビルドのあとで、`hello.goose` をその場で実行することと、`goose build` で実行ファイルを作れることを確かめる

## 入るもの

| ファイル | 役目 |
| --- | --- |
| `/usr/bin/goose` | コンパイラ。`goose ファイル.goose` でその場で実行、`goose build` で実行ファイルを作る、`goose lsp` で言語サーバー |
| `/usr/share/man/man1/goose.1` | 説明書(`man goose`。`goose help --man` で作る) |
| `/usr/share/goose/stdlib` | 標準ライブラリ |
| `/usr/lib/goose/tcclib` | TinyCC の部品 |
| `/usr/share/goose/vscode/goose-language.vsix` | VSCodium の拡張機能(色分け、補完、エラーの表示) |
| `/etc/skel/.vscode-oss/extensions/` | 拡張機能を入れておく。新しく作るユーザーは、初めから使える |
| `/usr/share/doc/goose-2026.6/` | 配布元の説明(`docs`)と見本(`samples`) |

## 使い方

```bash
cat > hello.goose << 'EOF'
fn main() { print("Hello, World!"); }
EOF
goose hello.goose          # その場で実行する
goose build hello.goose    # 実行ファイル hello を作る(gcc を使う)
./hello
```

VSCodium で `.goose` のファイルを開くと、拡張機能が `goose lsp` を起動して、補完やエラーの表示をする。

## ライセンス

Goose は Apache-2.0。同梱の TinyCC は LGPL-2.1-or-later。どちらも `/usr/share/licenses/goose/` に入れた。
`tools/license-scan.sh` には手で書いた。

## 確認した結果(2026-12-10)

ライブの VM(`soia-laptop-test`)で次を確かめた。

| 確認すること | 結果 |
| --- | --- |
| `goose --version` | `goose v2026.6 (runtime 7dae532b125a)` |
| `goose hello.goose` | `Hello, World!` |
| `goose build hello.goose` のあと `./hello` | 「compiling the runtime for gcc 16.2.0」「built hello」のあと、`Hello, World!` |
| `man -w goose` | `/usr/share/man/man1/goose.1` |
| `ls ~/.vscode-oss/extensions` | `aardappel.goose-language-0.4.0` |
| `codium hello.goose` | 色が付き、右下の言語が「Goose」、上の並び(パンくず)に関数 `main` が出る(言語サーバーが動いている) |

気づいたこと:

- 配布元の CMake にはインストールの規則がなく、初めは `goose` がどこにも入らなかった。配布物と同じものを手で置くようにした
- tarball には git の情報がないので、そのままだと版が `unknown` になる。`-DGOOSE_VERSION=v2026.6` を渡した
- VSCodium の初めての起動は英語の画面になる(段階5の devtools と同じ。2 回目から日本語)
