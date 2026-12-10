# 段階4: パッケージ管理(pacman)

2026-12-09 に、パッケージ管理は **A 案(`pacman` の移植)** と決めた。`pacman` は Arch Linux のパッケージ管理で、
パッケージを入れる・消す・更新する・調べる(`pacman`)、パッケージを作る(`makepkg`、`PKGBUILD` というレシピを読む)、
リポジトリを作る(`repo-add`)の道具がそろっている。Sashimono は Arch の派生ではないので、パッケージを置くリポジトリも、
レシピも、自分で用意する。

進め方は 4 段階。第 4 段階の中心(一本化)まで完了している。公開は、これから。

| 段階 | 内容 | 状態 |
|---|---|---|
| 1 | `pacman` 7.1.0 と `makepkg` を入れて、パッケージを作って、入れる・更新する・消すところまで動かす | 完了 |
| 2 | すでに入っているソフトを、`pacman` の記録に登録する(いまは 300 個) | 完了 |
| 3 | パッケージとリポジトリの署名(gnupg、gpgme、鍵束)を入れる | 完了 |
| 4 | `pacman` に一本化する(基本システムをパッケージにして、`sashimono-update` を `pacman` の入り口にする)。リポジトリを公開する | 一本化は完了。公開は未 |

## 第 1 段階: pacman と makepkg を入れた

- `scripts/blfs/17-pacman.sh` が入れるもの: `fakeroot` 1.37.1.1(`makepkg` が、root でなくてもファイルの持ち主を root にして
  パッケージを作るために使う)、`pacman` 7.1.0(`libalpm` 16.0.0)、設定(`config/pacman/pacman.conf`、`makepkg.conf`)
- 取得元は `pacman` の公式のリリース用ファイル(GitLab の `releases/v7.1.0/downloads/`。自動生成の tar は、中身が変わることがあるので使わない)
- 本と違うところ: 文書は作らない。パッケージの形式は `.pkg.tar.zst`。署名の確認(`gpgme`)は、第 3 段階で入れた(`-Dgpgme=enabled`)
- 試験: `bash tools/test-pacman.sh`。ツリーの複製の中で、試験用のパッケージを一般ユーザーで作り(`makepkg`)、`repo-add` で
  リポジトリ(`/var/lib/sashimono/repo`)に登録して、入れる・検索・照会・更新(直した設定は `*.pacnew`)・消す(`*.pacsave`)まで通した

### パッケージの作り方

一般ユーザーで、`PKGBUILD` のあるフォルダで `makepkg` を実行する(root では動かない)。できた `*.pkg.tar.zst` を
`/var/lib/sashimono/repo` に置いて `repo-add /var/lib/sashimono/repo/sashimono.db.tar.zst /var/lib/sashimono/repo/*.pkg.tar.zst` で登録し、
`pacman -Sy`、`pacman -S パッケージ名` で入れる。リポジトリの場所は `/etc/pacman.conf` の `[sashimono]` の `Server`(いまは `file:///var/lib/sashimono/repo`)。

## 第 2 段階: すでに入っているソフトを登録した

約 300 個を 1 つずつ `PKGBUILD` に書き直すのではなく、**ビルドのときに、ソフトごとに入れたファイルを記録して、最後に pacman の記録に登録する**。

### 仕組み

1. **記録**(`scripts/lfs/track.sh`): ソフトを 1 つ入れる(LFS の `step`、BLFS の `pkg()`、Firefox とフォントのスクリプト)たびに、
   その前に目印のファイルを作り、成功したあとで、目印より新しく変わったファイルを `find -cnewer` で拾って、
   `/var/lib/sashimono/track/連番-名前.list` に書く。変わったかどうかは、ctime で見る(変えたときに必ず更新され、tar の展開などで古い日付が保たれても騙されない)。
   chroot に入った後(7 章以降)のステップと、BLFS が対象。記録に失敗しても、ビルドは止まらない
2. **登録**(`scripts/blfs/18-register.sh` が `config/pacman/sashimono-register.py` を実行。BLFS の最後):
   - ファイルとリンクは、**最後に書いたソフト**のもの(あとで入れ直したら、そちらが持ち主)
   - ディレクトリは、**最初に作ったソフト**のもの
   - `config/pacman/shared-files.txt` のパターン(いくつものソフトが作り直すキャッシュなど)に合うものは、`sashimono-base` のもの
   - どの記録にもないもの(設定、ブランディング、サービスの有効化など)と、名前をソフトに結びつけられない記録(`ch07-directories`、`ch09-*` など)も、`sashimono-base` のもの
   - ソフトの名前と版は、ソースの tarball の名前から決める(LFS のステップ名は、別名の表で補う)
3. パッケージのファイル(`*.pkg.tar.zst`)は作らず、`/var/lib/pacman/local/名前-版/{desc,files}` を直接書く(中身はすでにシステムの上にある。ISO の大きさは、ほぼ増えない)。
   版は `tarball の版-1`
4. 記録のもとの一覧は、システムの外(`/sources/blfs/logs/track/`)に移し、報告(`register-report.txt`)に、名前を結びつけられなかった記録と、
   別のソフトが上書きしたファイルを出す。共有のものが見つかったら `shared-files.txt` に足し、記録から登録だけをやり直せる(ビルドし直さなくてよい):
   `python3 config/pacman/sashimono-register.py --root /mnt/lfs-rebuild --track /mnt/lfs-rebuild/sources/blfs/logs/track --shared config/pacman/shared-files.txt --base-version 0.1`

### 結果(2026-12-10、空のツリーから 69 分のビルド)

- 記録 322 件から、**295 個のパッケージ**(`linux` 11,981 個のファイル、`sashimono-base` 2,368 個を含む)に、106,606 個のファイルとディレクトリを割り当てた
- 別のソフトが上書きしたファイルは、`/etc/group`、`passwd`、`shadow` など(`sashimono-base` が最後)と、`xfce4-settings` と Firefox の `helpers.rc`、
  `pulseaudio` と `wireplumber` の `client.conf`、`libnma` と `network-manager-applet` の同じスキーマだけだった
- 試験: `bash tools/test-base.sh`(ツリーの複製の中で。登録のあとの状態)

| 操作 | 結果 |
|---|---|
| `pacman -Q` | 295 個。`bash 5.3-1`、`glibc 2.44-1`、`linux 7.1.8-1`、`firefox 153.9.0esr-1`、`gcc 16.2.0-1`、`systemd 261.2-1` など |
| `pacman -Qk`(全ファイルの検査) | 欠けているファイルなし |
| `pacman -Qo` | `/usr/bin/ls` → `coreutils`、`/usr/lib/libc.so.6` → `glibc`、`/boot/vmlinuz-…` → `linux`、`/etc/passwd` → `sashimono-base` など |
| 記録にあるファイルと同じ場所に入れるパッケージ | `/usr/bin/ls exists in filesystem (owned by coreutils)` と、持ち主つきで拒否された |
| `bc` を、新しい版のパッケージで置き換え(`pacman -S`) | 新しい版が入り、新しい版にないファイル(`dc`、man)は消え、記録も `bc 99.0-1` になった |
| `dejagnu` を `pacman -R` | 112 個のファイルが消え、記録からも消えた |

## 第 3 段階: 署名を入れた

パッケージと、リポジトリのデータベースに、GPG の分離署名(`.sig`)をつけ、`pacman` は、信頼した鍵の署名がないものを拒否する。

### 仕組み

- **署名の鍵**: ビルド用のホスト(WSL2 の Debian)の `/root/.sashimono-keys/gnupg` にだけある(Ed25519、パスワードなし、ホストの root だけが読める)。
  ISO にも、リポジトリにも、このリポジトリの Git にも入れない。**失くすと、これまでの署名と同じ鍵で、新しいパッケージに署名できなくなる**ので、
  バックアップを別の安全な場所に取っておく(`update.key` も同じ)。鍵がなければ `tools/sign-repo.sh` が作る
- **署名する**: `bash tools/sign-repo.sh リポジトリのフォルダ`(`*.pkg.tar.zst` と `sashimono.db` と `sashimono.files` に `.sig` をつける)。
  配るのは公開鍵だけ: `bash tools/sign-repo.sh --export` が、`config/pacman/keyring/`(`sashimono.gpg`、`sashimono-trusted`、`sashimono-revoked`)に書き出す
- **確認する側**(`config/pacman/pacman.conf`): `SigLevel = Required DatabaseRequired TrustedOnly`(パッケージもデータベースも、信頼した鍵の署名が必須)
- **鍵束**: 公開鍵は `/usr/share/pacman/keyrings/` に入る。機械ごとの鍵束(`/etc/pacman.d/gnupg`)は、**初回の起動で**
  `pacman-keyring-init.service` が `pacman-key --init` と `pacman-key --populate sashimono` で作る。ISO には入れない
  (入れると、全員が同じ鍵束の秘密鍵を持つことになる)。起動前に `pacman -Sy` すると `keyring is not writable` などで失敗する
- **入れたもの**(`scripts/blfs/17-gnupg.sh`): `npth` 1.8、`libassuan` 3.0.2、`libksba` 1.8.0、`gnupg` 2.5.21、`gpgme` 2.1.2。
  `pinentry` と OpenLDAP は入れない(パスワード入力を求める鍵は使わない)。ホスト側にも `gnupg` が要る(`00-host.sh`)
- 試験: `bash tools/test-sign.sh`(ツリーの複製の中で)

| 試験 | 結果 |
|---|---|
| 鍵束が空のまま `pacman -Sy` | `key … is unknown` で失敗 |
| `pacman-key --init`、`--populate sashimono` のあと | データベースの署名を確認でき、署名つきのパッケージが入る |
| 署名のあとで、中身をすり替えたパッケージ | `signature … is invalid`(`corrupted package (PGP signature)`)で拒否 |
| 署名のないパッケージ | 署名ファイルが取れず、拒否 |
| 知らない鍵の署名 | 鍵が信頼されておらず、拒否 |
| データベースに署名がない | `pacman -Sy` が失敗 |

`test-pacman.sh` と `test-base.sh` は、署名を確かめる試験ではないので、複製の中の設定だけ `SigLevel = Never` にして動かす。
登録は 300 個になった(`gnupg` の 5 個が増えた)。

## 第 4 段階: pacman に一本化した(2026-12-10)

`sashimono-update`(システム全体の差分)と `pacman` を併用すると記録が食い違うので、**基本システムも、パッケージにして、`pacman` で更新する**ことにした(利用者の判断)。

- `tools/sashimono-mkpkg.py`: ツリーの pacman の記録から、約 300 個のパッケージ(`*.pkg.tar.zst`)とリポジトリのデータベースを作る(`13-iso.sh` から呼ばれる)。`tools/sign-repo.sh` で署名
- `sashimono-update` は、`pacman` の入り口(`check` = `pacman -Sy` と `-Qu`、`apply` = `pacman -Syu`、`status`)に作り直した。差分を当てる仕組みと、Ed25519 の `channel` は、やめた
- カーネルの更新は、`pacman` のフックで、前のカーネルを `/boot/vmlinuz.old` に残し、initramfs を作り、`/boot/vmlinuz` を付け替える
- 設定ファイルは、`backup` に入れ、直してあれば `*.pacnew`。機械ごとのものは `NoUpgrade`
- 詳しい仕組みと手順は [stage4-updates.md](stage4-updates.md)

| 試験 | 結果 |
|---|---|
| `bash tools/test-repo.sh`: 署名つきのリポジトリから、空の場所に全 300 個を入れる | 106,794 個のファイルが、ツリーと、種類・権限・持ち主・中身まで一致(ディレクトリの権限 1 個を除く)。`pacman -Qk` は欠けなし |
| 同じ場所で、`bc` の新しい版(`-2`)を出して `pacman -Syu` | `bc 7.0.3-2` になり、新しい中身になった |
| `bash tools/test-update.sh`: 偽の新しいカーネル(7.1.9)の更新 | 署名を壊すと失敗して何も変わらない。正しければ、`linux` が新しくなり、`/boot/vmlinuz`、`initrd.img` が新しいものに向き、前のカーネルが `.old` に残り、前のモジュールも戻る。もう一度 `check` すると更新なし。本物のツリーは変わらない |

### まだ決めていない、していないこと

- **配る場所**: `pacman.conf` は `https://github.com/Coltsvanilla/sashimono/releases/download/repo`(公開用のリポジトリ。2026-12-10 に決めた。[publish-plan.md](publish-plan.md))を指しているが、**まだ公開していない**(公開する前に、Sashimono という名前の他との衝突と、Firefox の再配布の条件の確認が要る)
- (済み)署名の鍵のバックアップ: 2026-12-10 に、利用者が USB メモリに取った(下の「鍵のバックアップ」)。名前を変える前に取ったので、ファイルの名前は `soia-keys-日付.tar.gpg` などで、中の鍵の場所は `/root/.soia-keys` と書いてある(戻すときは `/root/.sashimono-keys` に読み替える。鍵そのものは同じ)
- PKGBUILD でのビルドし直し(いまは、できあがったツリーを詰めている)。ソフトを 1 つ更新したいときは、そのソフトを、スクリプトの版を上げてビルドし直し、`13-iso.sh`(または `sashimono-mkpkg.py`)で、新しいパッケージを作る

## 鍵のバックアップ

2026-12-10 に、**パスワードで暗号化したバックアップを、USB メモリ 2 本に入れて、別々の場所に保管する**と決めた(利用者の判断)。

- 対象: `/root/.sashimono-keys`(パッケージの署名の鍵 `gnupg/`、もう使っていない前の仕組みの鍵 `update.key`)と、失効の証明書(`gnupg/openpgp-revocs.d/`。鍵が漏れたときに、その鍵を使えなくする宣言)
- 作り方: WSL2 の Debian の root で `bash tools/backup-keys.sh 出力先` を実行し、パスワードを入力する(パスワードは、チャットには貼らない。鍵とは別の場所に控える)。
  鍵と失効の証明書を、それぞれ AES256 で暗号化したファイルと、指紋と戻し方を書いた `README-sashimono-keys.txt` ができる。最後に、もう一度パスワードを入れて開けられることを確かめる。
  USB メモリは、例えば E: なら `mkdir -p /mnt/e && mount -t drvfs E: /mnt/e` で WSL から見える
- 出力先に OneDrive の中は使わない(道具が断る)。このリポジトリも OneDrive の中にあるので、鍵や、そのバックアップを入れない
- 鍵は、ビルドのホストではパスワードなし(ISO を作るときに、自動で署名するため)。守るのはバックアップの暗号化と、ホストの root の権限
- 試験: 使い捨ての鍵で、作る・開ける・違うパスワードで開けられない・OneDrive の中を断る、を確かめた

## いまの限界

- **依存関係が記録されていない**。`pacman -R` で消しても、ほかのソフトが使っているかは警告されない。`pacman -S` で入れる新しいパッケージには `depends` を書けるが、基本のソフトの側は空
- 記録の `desc` の説明は、名前と同じ(ライセンスは入っている)。`.MTREE` がないので、`pacman -Qkk`(中身の検査)は使えない
- 署名の鍵は 1 つで、期限なし。鍵を失くした、漏れたときの取り替え(`sashimono-revoked` に載せて新しい鍵を配る)は、まだ試していない
- 更新は、パッケージ単位(部分だけの差分はない)
