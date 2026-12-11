# 公開の計画(Sashimono 0.1)

Sashimono を、だれでもダウンロードして試せる形で公開するための計画。2026-12-10 に作った。
上から順に進める。「決めること」は利用者が決め、それ以外は Claude が進める。

## 公開するもの

| もの | 中身 | 大きさの目安 |
| --- | --- | --- |
| ライブ ISO | USB メモリから起動して試せて、ディスクにインストールできる | 約 2 GB(下の「ISO の大きさ」) |
| チェックサムと署名 | `SHA256SUMS` と、それへのパッケージの鍵での署名 | 小さい |
| パッケージの置き場 | `sashimono-update`(pacman)が更新を取りに来る場所。パッケージ 1 つずつと、`sashimono.db` | 合わせて約 2 GB |
| 対応するソース | GPL などの義務。ビルドに使った全ソースとパッチ(`tools/make-source-bundle.sh`) | 約 1.5 GB |
| スクリプトと文書 | このリポジトリ(ビルドの手順、設定、文書) | 小さい |

## 決めること(利用者)

**2026-12-10 に決めた**: 1 は A(GitHub の Releases)、2 は A(新しい公開用のリポジトリ `sashimono`。作るのは段階 4)、3 は B(設定のファイルをやめて、改変なしで入れる。Mozilla の返事が来たら見直す)、5 はおすすめの通り。4 は利用者が確かめる。

### 1. ISO などの置き場

GitHub の Releases は、**1 つのファイルが 2 GiB(約 2.15 GB)まで**。ISO はぎりぎりの大きさ。

| 案 | よいところ | 気になるところ |
| --- | --- | --- |
| **A. GitHub の Releases(おすすめ)** | 無料。リポジトリと同じ場所。pacman の設定もここを指している | ISO が 2 GiB を超えたら置けない。そのときは C か、ISO を小さくする |
| B. SourceForge | 無料。大きいファイルも置ける。世界中に写し(ミラー)がある | 別のサービスの登録が要る。広告が出る |
| C. ISO を 2 つに分けて置く | GitHub だけで済む | 使う人が、ダウンロードしたあとでつなぐ手間がある |

パッケージの置き場と、対応するソースは、どの案でも GitHub の Releases に置ける(1 ファイルずつは 2 GiB より小さい)。

### 2. どのリポジトリを公開するか

いまのリポジトリ(`Coltsvanilla/lfs-distro`、非公開)を公開すると、次も見えるようになる。

- 全部のコミットの作者の名前とメールアドレス(個人の Gmail のアドレス)
- 文書の中の、Windows のユーザー名を含む場所(`C:\Users\…`。11 ファイル)

| 案 | 中身 |
| --- | --- |
| **A. 新しい公開用のリポジトリ `sashimono` を作る(おすすめ)** | いまのファイルだけを、新しい履歴で入れる。コミットのメールは GitHub の非公開用のアドレス(noreply)にする。いまのリポジトリは、作業の記録として非公開のまま残す。名前もそろう |
| B. いまのリポジトリをそのまま公開する | 手間がない。上の情報が見える。名前は `lfs-distro` のまま(あとで変えられる) |

どちらでも、文書の中の Windows のユーザー名の場所は、公開の前に書き換える。
A にすると、`config/distro.conf` の `DISTRO_HOME_URL` と、`pacman.conf` の置き場の URL が変わる(パッケージを作り直す)。

### 3. Firefox(Mozilla の返事を待っている)

`docs/licenses-notes.md` の「Firefox」の通り、いまの入れ方には、Mozilla の方針と合わないおそれのある点がある(自動更新を止める設定のファイルを足している)。

| 案 | 中身 |
| --- | --- |
| A. Mozilla の返事を待つ | 返事しだいで決める |
| **B. 設定のファイルをやめて、完全に改変なしで入れる(返事が来なければ、おすすめ)** | 方針の「改変しない」を満たす。Firefox が自分で更新を知らせる |
| C. Firefox を ISO に入れない | 初めて起動したときに、公式から入れてもらう |

### 4. 商標の確認

J-PlatPat で「SASHIMONO」と「サシモノ」を、区分 09 と 42 で検索する(利用者。`docs/licenses-notes.md`)。同じか似た登録があれば、公開の前に相談する。

### 5. 公開のときの約束ごと

おすすめ: 次を README と ISO の案内に書く。

- **試験版**(0.1)であること。保証はない(スクリプトは MIT ライセンスの通り)
- 動かせる機械: 64 ビットの PC(x86_64)。UEFI と BIOS。**Secure Boot はオフにする**
- 更新(セキュリティの修正)は、できる範囲で行う。どのくらいの間隔で行うか(例: 月に 1 回、助言を確かめる)

## 公開の前にすること(Claude。決めたことに合わせて進める)

### 段階 1: ライセンス

- [x] 自動で判定できなかった 5 件(X.org のフォントなど)の文面を読む(2026-12-10。`tools/license-scan.sh` の手書きの表に足し、「要確認」は 0 件)
- [x] 文書(`docs/`)に、LFS の本の文章を写している所がないか確かめる(本の文章は CC BY-NC-SA 2.0)。2026-12-10: 写しや翻訳はなかった。本の命令の MIT の著作権表示を `LICENSE` に足した
- [x] ISO の中に、ライセンスの一覧(`docs/licenses.md`)と各ソフトの文面が入っていることを確かめる。2026-12-10: 入っていなかったので、`scripts/blfs/24-licenses.sh` を足した(`docs/stage4-licenses.md`)。2026-12-11: 最後の一からのビルドで、320 個のパッケージの文面が `/usr/share/licenses` に入った
- [x] 対応するソースを集め直す(`tools/make-source-bundle.sh`)。Mozc や Goose などの、新しく足したものも入れる。2026-12-11: 最後の一からのビルド(コミット 99cd722)のソースで作った。WSL の `/mnt/sashimono-sources-final3`(357 ファイル、2.3 GB、いちばん大きいファイルは linux-firmware の 680 MB で、Releases の 1 ファイル 2 GiB の上限より小さい)。ライセンスの一覧も、このソースで作り直して、変わらなかった(330 件、「要確認」は 0 件)

### 段階 2: 品質

- [x] **一からのビルド**: 空のところから、全部のスクリプトを通しで実行して、同じ ISO ができることを確かめる(数時間)。名前の変更や、途中で手で直したところが、スクリプトに全部入っているかの確認になる。
  2026-12-10〜11: `/mnt/lfs-clean` で通した。途中で 2 つ直した(マウントの伝わり方、BLFS の dbus と shadow の版)。dbus と shadow は作り直しを上から重ねたので、公開の前に、もう一度、一から通す。ISO は 1,362,479,104 バイト(2 GiB の上限まで約 785 MB)
  2026-12-11: `/mnt/lfs-final`(6b9f56e)で、何も手で直さずに通り、`/mnt/lfs-clean` と同じ中身(112,907 ファイル、323 パッケージ)になった。日本語入力を直したあと、`/mnt/lfs-final2`(1496d3c)で通したら、sed の説明書 `sed.1` だけが抜けていた(並列で入れたときの、たまに起きる競合)。sed を 1 つずつ入れるように直して(99cd722)、`/mnt/lfs-final3` で通し、`/mnt/lfs-final` と同じファイルの数に戻った。**公開するのは `/mnt/lfs-final3` の ISO**(1,368,020,992 バイト。2 GiB の上限まで約 780 MB)
- [ ] VM で、インストール(BIOS と UEFI)、ログイン、日本語入力、更新(`sashimono-update`)を確かめる。
  2026-12-11(一からのビルドの ISO、VM `sashimono-test-efi` と `sashimono-test-bios`): ライブ起動、日本語配列(X は jp106/jp、コンソールは KEYMAP=jp106)、Git 2.56.1、Mozc(Ctrl+Space で「にほんご」→「日本語」)、UEFI と BIOS のインストール(`--skip-passwords`)と、入れたディスクからログイン画面までの起動を確かめた。
  2026-12-11(`/mnt/lfs-final2` の ISO。日本語入力は final3 と同じ): ログインした直後は英数(A)で始まり、「半角/全角」キーで「あ」になって「nihongo」→「日本語」、もう一度押すと英数に戻ることを確かめた(Ctrl+Space はやめて、Mozc だけにした)
  残り: パスワードを付けたログイン(利用者)、更新(公開した置き場で、段階 4)
- [ ] 実機で、ライブ起動、Wi-Fi、音、明るさ、電池、インストールを確かめる(利用者)
- [x] セキュリティの助言を確かめ(`tools/check-advisories.py`)、直せるものは版を上げる。Firefox ESR を最新にする。2026-12-10: 助言のある 34 件を新しくし、カーネルを 7.3.8 にした(`docs/release-updates.md`)。Firefox は最新の ESR だった

### 段階 3: 配る物を作る

- [ ] 版の名前を決める(`0.1`、名前 `first-light`。`config/distro.conf`)
- [ ] ISO、`SHA256SUMS`、その署名(`SHA256SUMS.sig`)、署名の公開鍵(`sashimono-signing-key.asc`。README が使う)を作る。道具は `tools/make-release.sh`(2026-12-10。仮のファイルで、署名を使う人と同じ手順で確かめられることを試した)。一からのビルドの ISO で作る。
  2026-12-11: `/mnt/lfs-final3.iso` で作った。WSL の `/mnt/sashimono-release-final3` に、`sashimono-0.1-x86_64.iso`(sha256 `f4404fa1…4115a6`)、`SHA256SUMS`、`SHA256SUMS.sig`(鍵 `0293D61D08527E48DB7E36F523410C619AF3B13F`)、`sashimono-signing-key.asc`。公開鍵だけの鍵束で確かめられた。版の名前が決まって変わったら、作り直す
- [x] README を、使う人向けに書き直す(何か、ダウンロード、USB メモリへの書き方、確かめ方、インストール、更新、制限)。日本語を主にして、英語の短い説明も付ける。2026-12-10 に下書きした。ISO の名前は `sashimono-0.1-x86_64.iso`
- [x] リリースノート(入っている主なソフトと版、分かっている制限)。2026-12-10 に下書きした(`docs/release-notes-0.1.md`)

### 段階 4: 公開

- [x] 公開用のリポジトリを用意する(決めること 2)
  2026-12-11: 版の名前は `0.1`、呼び名 `first-light` のままにすると決めた。準備したもの:
  - 手元の公開用のリポジトリ `C:\Users\<ユーザー名>\sashimono-public`: いまのファイルを、新しい履歴の 1 つのコミットで入れた(作者は Coltsvanilla、メールは noreply)。中身(ツリー)は、このリポジトリと同じ。`Coltsvanilla/sashimono` の名前は、まだ使われていない
  - 上げるファイル(WSL の `/mnt/sashimono-upload-0.1`): `v0.1/` に ISO、`SHA256SUMS`、署名、公開鍵、ソースの tar 2 つ(LFS 631 MiB、BLFS 1.61 GiB。357 ファイルを 1 つずつ置くと ISO が探しにくいので、まとめた)と、その `sashimono-0.1-sources.sha256`。`repo/` にパッケージの置き場(654 ファイル、1.5 GB。リンクは実体にした。ファイル名は、GitHub が書き換える文字を含まない)
  - Releases は 2 つ: タグ `v0.1`(ISO とソース)と、タグ `repo`(`pacman.conf` の `Server` が指す置き場)
- [x] Releases に、ISO、`SHA256SUMS` と署名、対応するソースを置く。パッケージの置き場(`repo`)も置く
  2026-12-11 に公開した(利用者が決めた)。https://github.com/Coltsvanilla/sashimono (公開のリポジトリ。コミット d88b065、タグ `v0.1` と `repo`)。下書きで全部上げてから公開した。上げた 661 ファイルは、GitHub の示すチェックサムが全部、手元と同じ。`v0.1` が「最新」、`repo` は「最新」にしない
- [ ] 公開したものを、別の場所でダウンロードし直して、チェックサムと署名を確かめる。VM で、公開した置き場から `sashimono-update` が動くことを確かめる
  2026-12-11: 公開した URL からダウンロードし直し、公開鍵だけの鍵束で `SHA256SUMS` の署名と、ISO のチェックサムが合った。置き場の `sashimono.db` と、パッケージ 1 つ(bash)の署名も合った。
  2026-12-11(VM で `sashimono-update`): 公開した ISO のライブ起動で、一覧の取得と `check`(「更新はありません」)はできたが、パッケージをダウンロードして入れると、pacman が最後の後片付け(ldconfig)で止まった。curl 8.20 以降と pacman 7.1 の、知られた不具合(curl の issue 21466)。Arch と同じ手直しを当て(0c9c0ac)、あわせて strip の取りこぼし(pipefail の下の `readelf | grep -q`)と、カーネルのリンクが登録に入ることを直した(8db72be)。
  利用者が決めて、**0.1 の ISO を差し替えた**(同じ日)。final3 の木で pacman だけ作り直し、strip と登録をやり直して、ISO と置き場を作った。版が上がったのは 24 個(pacman と、strip で小さくなった 23 個。違うのは、デバッグ情報を取り除いたファイルだけであることを確かめた)。置き場には、新しいパッケージ 24 個と署名、一覧(db)だけを足した。公開のリポジトリにも、新しいコミット(22aa31a)で写した
  - 新しい ISO(sha256 `a80dcf0b…3f51c34f4`): 公開の置き場から入れ直しても止まらない。pacman 7.1.0-2
  - 前の ISO: リリースノートの 2 回に分けた更新(`pacman -Syuw` のあと `pacman -Su`)で 24 個が入り、そのあとの `pacman -S` と `sashimono-update apply` も止まらなかった
  - 更新のあと `/etc/machine-id.pacnew` と `/etc/fstab.pacnew` ができ、`sashimono-update` が「取り込んでください」と出していた(NoUpgrade のファイルは、pacman が必ず *.pacnew を置く。machine-id は機械ごとに違うので、取り込むと困る)。`sashimono-update` が apply のあとで NoUpgrade の *.pacnew を消し、status の一覧からも外すようにした(cd7fc09)。sashimono-base 0.1-2 として置き場に置き(利用者が決めた)、公開のリポジトリにも写した(e91ce6c)。ISO は差し替えていないので、今の ISO から入れた機械は、最初の更新の 1 回だけ、前の案内が出る
  公開のリポジトリは、この非公開のリポジトリの写し。直したものを公開するときは、変えたファイルを写して、新しいコミットで push する(履歴は書き換えない)
- [x] お知らせ(どこで知らせるかは利用者が決める。例: 自分の SNS、Qiita や Zenn の記事)
  2026-12-11: 利用者が Zenn に記事を出し(https://zenn.dev/coltsvanilla/articles/7d28788773a9fe)、X で知らせた。記事の下書きは Claude が書き、AI を使ったことも書いた
- [x] 実機で確かめる(利用者。東芝 dynabook B65/J、USB メモリ)
  2026-12-11: 公開した ISO を USB メモリに書くと、ライブ起動が止まった(「Could not mount /dev/disk/by-label/SASHIMONO_LIVE」)。grub-mkrescue の ISO は、Mac 用の HFS+ の区画にも同じラベルが付き、by-label がそちらを指していた(VM で ISO をディスクとしてつなぐと再現した)。initramfs の init が「ラベルが合い、iso9660 で、LiveOS/rootfs.squashfs があるもの」を探すように直した(653ae3a)
  直したあと、Wi-Fi、音、明るさのつまみは動いたが、Fn キーでの明るさの切り替えが効かなかった。toshiba_acpi が、要る IIO がなくて選ばれていなかった。利用者が決めて、主なメーカーのキーのドライバをまとめてカーネルに足した(7b0310c)。final3 の木で、カーネル、initramfs、登録、ISO を作り直した。版が上がったのは linux(7.3.8-2)と sashimono-base(0.1-4)だけ。新しい ISO(sha256 `f64a60c7…9d5ce09`)は、VM で USB のようにつないだ形(BIOS、UEFI)と DVD の形で起動し、実機でライブ起動、Wi-Fi、音、明るさのキー、電池の表示、インストールとログインを確かめた
  利用者が決めて、**0.1 の ISO をもう一度差し替えた**(同じ日)。v0.1 の ISO、`SHA256SUMS` と署名、ソースの tar、リリースノートを差し替え、置き場には linux 7.3.8-2 と sashimono-base 0.1-4 と署名、一覧(db)を足した。上げた 19 ファイルは、GitHub の示すチェックサムが全部、手元と同じ。公開のリポジトリにも、新しいコミット(082eec4)で写した

### 段階 5: 公開のあと

- [ ] 決めた間隔で、セキュリティの助言を確かめ、更新を出す
- [ ] 問題の報告を受ける場所(GitHub の Issues)を見る
- [ ] 署名の鍵のバックアップを、名前を変えたあとの形で取り直す(利用者。`tools/backup-keys.sh`)

## ISO の大きさ

2026-12-10 に、initramfs に Wi-Fi のファームウェアが丸ごと入っていて(267 MB)、ISO が大きくなっていたのを直した(`config/initramfs/mkinitramfs`)。直したあとの大きさ:

| | 直す前 | 直したあと |
| --- | --- | --- |
| initramfs(`/boot/initrd.img-7.1.8`) | 267 MB | 22 MB |
| ISO | 2,610,556,928 バイト(2.61 GB) | 2,121,048,064 バイト(2.12 GB、1.98 GiB) |

GitHub の Releases の上限(2 GiB = 2,147,483,648 バイト)より、**約 26 MB しか小さくない**。ソフトを足すと、すぐに超える。
超えたら、決めること 1 の B か C にするか、ISO を小さくする。小さくする候補は、Python の試験用のファイル(`/usr/lib/python3.14/test`、160 MB)と、ソフトの文書(`/usr/share/doc`、318 MB)を ISO から外すこと(pacman の記録との食い違いが出ないような外し方は、そのときに考える)。
  2026-12-12(実機が重かった不具合): 公開した ISO は、実機でとても重かった。Mesa が VirtualBox 用の svga と softpipe だけで、実機の GPU のドライバがなかったため(`docs/stage6-gpu.md`)。LLVM と SPIRV を入れ、Mesa を iris、crocus、radeonsi、r600、nouveau、llvmpipe つきで作り直し、カーネルと GPU のファームウェアも足した。パッケージの依存を書けるようにして(mesa は llvm と SPIRV-Tools に依存)、0.1 の人も `sashimono-update apply` で受け取れるようにした(`tools/test-gpu-update.sh`。最初の試験で、依存の書き漏れが見つかった)。実機(dynabook)で `Mesa Intel(R) HD Graphics 620` になったことを確かめ、利用者が決めて、ISO を差し替え(sha256 `6fe62489…27b2e3`)、置き場には、新しいパッケージ 7 個と一覧を足した。追加のソースは `sashimono-0.1-sources-gpu.tar`。公開した置き場から、0.1 の木の複製で更新が届くことも確かめた
  2026-12-12(音がホワイトノイズだった不具合): GPU の直しの ISO を実機で試したら、スピーカーがホワイトノイズだった。カーネルに HD-audio のコーデック(Realtek、HDMI など)のドライバが入っていなかった(`docs/stage6-gpu.md` の追記)。コーデックをモジュールで足し、linux 7.3.8-4、ISO(1,476,546,560 バイト、sha256 `0f2244fa…da3076`)を作った。実機で YouTube の音が正しく出ることを確かめた。`tools/test-gpu-update.sh` は全部 OK
