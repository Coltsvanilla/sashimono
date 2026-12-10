# 段階5の3: 日本語入力を Mozc にする

かな漢字変換を、Anthy から Mozc(Google 日本語入力のオープンソース版)に変える。
スクリプトは `scripts/blfs/21-mozc.sh`。`11-blfs.sh` の一覧で `20-devtools` の後ろに入れてあるので、通しのビルドで一緒に作られる。

## 作り方

Mozc は BLFS にないので、配布元の説明(`docs/build_mozc_for_linux.md`)に従う。

- ソース: `https://github.com/google/mozc/archive/refs/tags/3.35.6354.tar.gz`(`mozc-3.35.6354.tar.gz` として保存)
- ビルドの道具: Bazel 9.0.2(Mozc の `src/.bazeliskrc` が指定する版)。配布元が作った版を、ビルドのときだけ使う。Sashimono には入れない。SHA-256 は配布元の `.sha256` と一致することを確かめた
- ビルドの途中で、Bazel が使う部品(abseil、protobuf、辞書のデータなど)をインターネットから取得する
- 作るもの: `server:mozc_server`(変換の本体)、`unix/ibus:ibus_mozc`(ibus のエンジン)、`gui/tool:mozc_tool`(設定の画面)、`renderer/qt:mozc_renderer`(候補の窓)
- Qt 6 は、Mozc が使う qtbase(Core、Gui、Widgets)だけを、BLFS の Qt6 のページの configure の選択肢で作り、`/opt/qt6` に入れる。Bazel には `--repo_env=PKG_CONFIG_PATH=/opt/qt6/lib/pkgconfig` と `--linkopt=-L/opt/qt6/lib` で場所を教える(Mozc の pkg-config の扱いは `-L` を渡さないので、リンクで Qt が見つからない)
- Bazel の作業場所(約 1.5 GB)は、ビルドのあとで消す

## 入るもの

| ファイル | 役目 |
| --- | --- |
| `/usr/lib/mozc/mozc_server` | 変換の本体 |
| `/usr/lib/ibus-mozc/ibus-engine-mozc` | ibus のエンジン |
| `/usr/lib/mozc/mozc_tool` | 設定の画面、辞書ツール、単語登録(ibus のメニューの「ツール」から開く) |
| `/usr/lib/mozc/mozc_renderer` | Mozc の候補の窓 |
| `/opt/qt6`、`/etc/ld.so.conf.d/qt6.conf` | Qt 6.11.2 の qtbase(パッケージ `qtbase`) |
| `/usr/share/ibus/component/mozc.xml` | ibus にエンジンを知らせる |
| `/usr/share/ibus-mozc/*.png` | パネルとメニューのアイコン(Sashimono は SVG を表示できないので、PNG を使う) |
| `/usr/share/glib-2.0/schemas/91_sashimono-mozc.gschema.override` | 標準の入力を `['xkb:jp::jpn', 'mozc-jp']` にする |

## 本(配布元の説明)と違うところ

- Qt 6 は全部入り(qt-everywhere)ではなく qtbase だけを作る(BLFS の Qt6 のページと違う)。Mozc には Core、Gui、Widgets で足りる
- 2026-12-11 に変えた: ibus の入力は Mozc だけにして、最初は英数、「半角/全角」キーでひらがなと英数を切り替える(Mozc の標準のキー)。Ctrl+Space は使わない。ibus の切り替えのキーに「半角/全角」を足す方法は、ログイン直後に効かなかった。
- (以前の形)Ctrl+Space で Mozc に切り替えたら、すぐひらがなで打てるようにする(`active_on_launch: True`)。Anthy で `input-mode=0` にしていたのと同じ使い勝手
- Anthy は消さない。ibus の設定(`ibus-setup`)の「入力メソッド」で、Anthy を足せる

## ライセンス

Mozc 本体は BSD-3-Clause。辞書のデータと部品は、それぞれ違う(IPAdic は NAIST-2003、日本語用例辞書は BSD-2-Clause、abseil は Apache-2.0、田町の音声記号は MIT、ほかに沖縄の辞書と郵便番号のデータ)。
`/usr/share/licenses/mozc/credits_en.html` に全部ある。`tools/license-scan.sh` には手で書いた。

## 確認した結果(2026-12-10)

ステージ 11 と ISO を作り直した(パッケージは 322 個に署名)。ディスクのない VM(`soia-laptop-test`)でライブ起動して、次を確かめた。

| 確認すること | 結果 |
| --- | --- |
| `gsettings get org.freedesktop.ibus.general preload-engines` | `['xkb:jp::jpn', 'mozc-jp']` |
| `ibus list-engine` | `mozc-jp`、`mozc-on`、`mozc-off` と `anthy` が出る |
| 端末で「半角/全角」を押す | パネルが「あ」になり、すぐひらがなで打てる |
| 「nihongonyuuryoku」→ Space | 「日本語入力」に一度で変換される。もう一度 Space で、ibus の候補の窓(「2/10」のように、何番目かも出る)が出る |
| `pgrep -a mozc` | `/usr/lib/mozc/mozc_server` が動いている |

確かめていないこと:

- 学習(よく使う変換が上に来ること)が、ログインし直しても残ること(ライブでは確かめられない。インストールした環境で確かめる)

## Qt 6 を足した(2026-12-10)

初めは Qt なしで作り、候補は ibus の窓に出していた(上の表の結果)。設定の画面とユーザー辞書を使えるように、Qt 6 を入れることにした(2026-12-10 に決定)。

qtbase のビルドは 20 コアで約 4 分、`/opt/qt6` は約 92 MB。Mozc を作り直して、ISO を作り直した(パッケージは 325 個に署名)。ライブの VM で次を確かめた。

| 確認すること | 結果 |
| --- | --- |
| 「nihongonyuuryoku」→ Space を 2 回 | Mozc の候補の窓が出る。候補の横に「カタカナ」「ひらがな」「[全] アルファベット」と種類も出る |
| `/usr/lib/mozc/mozc_tool --mode=config_dialog` | 「Mozc プロパティ」が日本語で開く(一般、辞書、入力補助、サジェスト、プライバシー、その他) |
| `/opt/qt6/plugins/platforminputcontexts/` | `libibusplatforminputcontextplugin.so` がある(Qt のアプリでも ibus で日本語を打てる) |

気づいたこと:

- Mozc の Bazel のビルドは、pkg-config から `-L/opt/qt6/lib` を受け取らないので、リンクで `-lQt6Core` が見つからなかった。`--linkopt=-L/opt/qt6/lib` を足した
- ビルドが失敗すると、Bazel のサーバーが chroot の中に残り、マウントを外せなくなる。失敗したときも `bazel shutdown` するようにした
