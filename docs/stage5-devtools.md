# 段階5の2: 開発の道具(VSCodium と Claude Code)

コードエディターの VSCodium と、Claude Code を入れる道具を足す。
スクリプトは `scripts/blfs/20-devtools.sh`。`11-blfs.sh` の一覧で `19-laptop` の後ろに入れてあるので、通しのビルドで一緒に作られる。

## 配り方を決めた理由(2026-12-10)

| ソフト | 決めたこと | 理由 |
| --- | --- | --- |
| VS Code | **VSCodium を同梱する** | Microsoft が配る VS Code は、Microsoft 独自のライセンスで、自由に配り直せない。VSCodium は同じソースを MIT ライセンスでビルドしたもの |
| Claude Code | **同梱しない。公式のインストーラーを実行する道具だけを入れる** | Claude Code を製品に入れて配るには、Anthropic の商用の規約に同意する必要がある(バイナリを変えない、使う人が自分でログインする、Sashimono の名前やロゴに Anthropic や Claude Code を使わない、など)。使う人の PC で公式のインストーラーを実行するなら、Sashimono が配るのは小さな道具だけになる |

## 入れるもの

| パッケージ | 役目 |
| --- | --- |
| NSPR 4.40、NSS 3.126 | Mozilla の暗号のライブラリ。VSCodium(Electron)が使う |
| libxkbcommon 1.13.2 | キーボードの配列を扱う。VSCodium が使う |
| Cups 2.4.19 | 印刷。VSCodium が libcups を使うので入れる。印刷のサービスは有効にしない |
| VSCodium 1.143.17232 | コードエディター。`/usr/lib/vscodium`、コマンドは `codium` |
| VSCodium の日本語の言語パック 1.131.0 | Open VSX の `MS-CEINTL.vscode-language-pack-ja`(MIT)。`/etc/skel/.vscode-oss/extensions` と、もういるユーザーのホームに入れる |
| `sashimono-install-claude-code` | Claude Code を、使う人のホームに入れる道具。メニューの「開発」に「Claude Code を入れる」が出る |

本と違うところはスクリプトの先頭に書いてある。主なもの:

- VSCodium はソースからは作らない。配布元が作った Linux 版(`VSCodium-linux-x64-1.143.17232.tar.gz`)を置く。SHA-256 は配布元の `.sha256` と一致することを確かめた。ソースから作るには Node.js と、ビルドの途中でのたくさんのダウンロードが要る
- 拡張機能は、Microsoft のストアではなく [Open VSX](https://open-vsx.org/) から入る(VSCodium の初めからの設定)
- VSCodium に入っている Microsoft のログイン用の拡張機能(`microsoft-authentication`)は、WebKit と OpenSSL 3 を求めるが、Sashimono にはない。VSCodium では使わない部分なので、そのままにする
- libxkbcommon は Wayland がないので、Wayland 向けを作らない

## Claude Code を入れる道具

`/usr/bin/sashimono-install-claude-code`(元は `config/apps/sashimono-install-claude-code`)。

1. root で実行されたら止める(Claude Code は使う人のホームに入る)
2. もう入っていれば、そう伝えて終わる
3. 何をするか(公式のインストーラーを実行する、Anthropic のアカウントと規約が要る)を見せて、確認する
4. `https://claude.ai/install.sh` を HTTPS でダウンロードして実行する。インストーラーは、Claude Code の本体の SHA-256 を確かめてから入れる
5. `~/.bashrc` に、`~/.local/bin` を `PATH` に入れる 1 行を足す(1 回だけ)

メニューから開くと、端末で動き、終わったら Enter を待つ(`--pause`)。

## 確認した結果(2026-12-10)

ステージ 11 と ISO を作り直した(パッケージは 320 個、ISO は約 1.8 GB で、前より約 0.2 GB 増えた)。
ディスクのない VM(`soia-laptop-test`、メモリ 3 GB)でライブ起動して、次を確かめた。

| 確認すること | 結果 |
| --- | --- |
| `codium --version` | `1.143.17232`、x64 |
| `chrome-sandbox` の権限 | `-rwxr-xr-x`(setuid なし) |
| VSCodium を起動する | setuid のサンドボックスなしで、ようこそ画面が出る(user namespace を使う) |
| VSCodium で日本語を入力する | Ctrl+Space で ibus に切り替えて、「nihongo」→ 変換 →「日本語」と入る |
| `sashimono-install-claude-code --yes` | 公式のインストーラーが Claude Code 2.1.341 を `~/.local/bin/claude` に入れる |
| 新しいシェルで `type claude` | `/home/user/.local/bin/claude` が見つかる(`~/.bashrc` に足した PATH が効く) |

確かめていないこと:

- Claude Code へのログインと、実際に使うこと(アカウントが要る。使う人が自分で行う)
- Open VSX から拡張機能を入れること

## 気づいたこと

- VSCodium の画面は、言語パックを入れるまで英語だった。日本語の言語パックを初めから入れることにした(2026-12-10 に決定。下の「日本語の言語パック」)
- Claude Code の公式のインストーラーは、終わりに「`~/.local/bin` が PATH にない」と注意を出す。道具がそのあとで `~/.bashrc` に書くので、新しい端末では使える(道具の最後のメッセージで、そう伝える)
- 配布元の tarball の `chrome-sandbox` は setuid root で入っていた。Sashimono は user namespace が使えるので、権限を外した(`20-devtools.sh`)
- `VBoxManage controlvm ... keyboardputstring` で長い文字列を送ると、文字が抜けることがある(VSCodium が動いていて VM が忙しいときに多い)。1 文字ずつ送ると抜けない

## 日本語の言語パック(2026-12-10)

- Open VSX の `MS-CEINTL.vscode-language-pack-ja` は、1.131.0 の次が 1.148.0 で、1.148.0 は VSCodium 1.148 以上が要る。Sashimono の VSCodium は 1.143 なので、1.131.0 を使う。1.131 より後に増えた文言は英語のまま。VSCodium を上げたら、言語パックも上げる
- SHA-256 は Open VSX の `.sha256` と一致することを確かめた
- `codium --install-extension` で、`/etc/skel/.vscode-oss/extensions` に入れる(`extensions.json` は場所を相対(`relativeLocation`)でも持つので、ホームに写しても使える)。ビルドのときにもういるユーザー(ライブのユーザー)には、ホームに写す
- WSL の上で作るとき、`codium` は「WSL では Windows 版を使って」と聞いて止まる。`DONT_PROMPT_WSL_INSTALL=1` で聞かないようにする
- VSCodium は、OS の言語(`LANG=ja_JP.UTF-8`)では切り替わらない。`~/.vscode-oss/argv.json` の `"locale": "ja"` で日本語を選ぶ。これも `/etc/skel` と、もういるユーザーのホームに入れる
- 言語パックの一覧(`~/.config/VSCodium/languagepacks.json`)は、VSCodium が初めて起動したときに作る。一覧は翻訳のファイルを絶対パス(`/home/user/...`)で持つので、前もって `/etc/skel` に置けない。このため、**初めての起動だけは英語で、2 回目から日本語**になる

ライブの VM で確かめた結果:

| 確認すること | 結果 |
| --- | --- |
| 言語パックだけを入れて起動(1 回目、2 回目) | 英語のまま(`languagepacks.json` はできるが、`locale` がない) |
| `argv.json` に `"locale": "ja"` を書いて起動 | 「ようこそ」「ファイル(F)」「編集(E)」など、日本語になる |
| `~/.config/VSCodium` を消して起動(`argv.json` はある) | 1 回目は英語。一覧ができるので、2 回目から日本語 |

## Git(2026-12-10)

利用者が決めて足した(`scripts/blfs/20-devtools.sh`)。開発版の BLFS の Git 2.56.1 のページのとおりに作る。本と違うところは次のとおり。

- 説明書は asciidoc で作らず、配布元の man の tarball(`git-manpages-2.56.1.tar.xz`)を入れる。HTML の説明書は入れない
- Rust は入っていないので、`NO_RUST=1` で Rust の部品なしで作る(2.56 では任意だが、指定しないと Makefile が cargo を使おうとして止まる。Git 3.0 からは Rust が必須になるので、そのときは Rust を入れる)
- tarball は、kernel.org の `sha256sums.asc` と sha256 が合うことを確かめた
