# 段階4: 更新とセキュリティ修正の配り方

利用者の Sashimono に、バグ修正やセキュリティ修正を届ける仕組み。**2026-12-10 に、`pacman` に一本化した**(それまでは、システム全体のファイル単位の差分を `sashimono-update` が当てていた。その仕組みは、`pacman` の記録と食い違うので、やめた。過去の版は Git の履歴にある)。

| 役目 | 道具 | 動く場所 |
|---|---|---|
| どのパッケージに、どんな助言が出ているかを知る | `tools/check-advisories.py` | ビルドホスト(WSL2) |
| できあがったシステムを、署名つきのパッケージのリポジトリにする | `tools/sashimono-mkpkg.py`、`tools/sign-repo.sh` | ビルドホスト |
| 新しいパッケージを、利用者のシステムに当てる | `sashimono-update`(`pacman -Syu` の入り口)、カーネルのフック | Sashimono の中 |

試験: `bash tools/test-repo.sh`(空の場所に全パッケージを入れて、ツリーと同じになることと、`pacman -Syu` での更新)、`bash tools/test-update.sh`(`sashimono-update` と、カーネル更新のフック)、`bash tools/test-sign.sh`(署名: [stage4-pacman.md](stage4-pacman.md))。

## 1. セキュリティ助言を追う

LFS と BLFS は、パッケージの脆弱性を[助言のページ](https://www.linuxfromscratch.org/advisories/)に出している(版ごと。13.1 は 2026-12-09 に 160 件)。

```
python3 tools/check-advisories.py --since 2026-11-01 --min-severity High
python3 tools/check-advisories.py --markdown      # docs/advisories.md を作り直す
```

- 助言のページに POST して、表(ID、パッケージ、日付、重大度)を読み、`docs/licenses.tsv`(入っているパッケージと版)と名前で突き合わせる。LFS 13.1 の助言 160 件のうち、Sashimono に入っているパッケージのものは 53 件
- **限界**: 助言の一覧には、直った版が載っていない。出た助言が「いま入っている版」に当てはまるかは、助言のページでパッケージ名を検索し、中身を読んで、人が決める。LFS の本は助言が出ると直った版に差し替わるので、本が出た後に集めたソースなら、古い日付の助言はたいてい直っている。基準は `--since` で決める
- `firefox` のように助言が多いものは、更新の優先度が高い(Firefox は ESR を使っていて、助言が定期的に出る)
- `docs/advisories.md` は、作った日の写し。直すかどうかを決めるたびに、作り直す

助言が出たら、次の順で進める: 助言を読む → `config/` と BLFS のスクリプトの版を上げる → ソースを集める(`tools/make-source-bundle.sh`)→ ビルド → 下の「3. 版を出す」。

## 2. 更新の仕組み(パッケージ)

**基本システムの約 300 個のソフトを、本物のパッケージ(`*.pkg.tar.zst`)にして、署名つきのリポジトリで配り、`pacman` で更新する**。あとから足すソフトも、同じ仕組み。

### パッケージを作る(`tools/sashimono-mkpkg.py`)

`13-iso.sh` が、ISO を作るとき、できあがったツリーから実行する(手で実行もできる)。

```
python3 tools/sashimono-mkpkg.py --root /mnt/lfs-rebuild --out /mnt/sashimono-releases/repo --state /mnt/sashimono-releases/pkgstate.json --rewrite-db
bash tools/sign-repo.sh /mnt/sashimono-releases/repo
```

- ツリーの pacman の記録(`18-register.sh` が作ったもの)にある、ソフトごとのファイルの一覧から、ファイルを集めて、1 つずつパッケージにする(PKGBUILD でビルドし直すのではなく、できあがったものをそのまま詰める。約 300 個で 1.4 GB、1 分ほど)
- **版**: 前のリリースの記録(`pkgstate.json`)の指紋(種類、権限、持ち主、中身)と比べ、変わっていれば `pkgrel` を 1 つ上げる。ソフトの版が上がったときは、その版の `-1`。変わっていなければ、前のパッケージをそのまま使い回す(利用者は、何も更新されない)
- `/etc` の通常のファイルは `backup` に入れる。利用者が直していたら、更新で上書きせず、新しい版を `*.pacnew` として横に置く。機械ごとに違う `/etc/passwd`、`fstab`、`hostname`、`machine-id` などは、`pacman.conf` の `NoUpgrade` で更新から外してある
- ハードリンクは、別のパッケージに跨っていても壊れないよう、普通のファイルとして詰める
- リポジトリのデータベース(`sashimono.db`、`sashimono.files`)も同時に作る。`--rewrite-db` で、ツリーの pacman の記録も、リポジトリと同じ版、説明、ライセンス、backup(md5)に書き直す(入れた直後に `pacman -Syu` しても何も変わらない)
- 署名は `tools/sign-repo.sh`(鍵は `/root/.sashimono-keys/gnupg`。[stage4-pacman.md](stage4-pacman.md))。パッケージもデータベースも、署名がないと利用者の `pacman` は使わない

### 利用者の側(sashimono-update)

```
sudo sashimono-update check     # 更新できるパッケージを出す(何も入れない)
sudo sashimono-update apply     # 全部を最新にする(pacman -Syu。-y で確認を省く)
sashimono-update status         # 入っている版(sashimono-base)と、更新が横に置いた *.pacnew の一覧
```

`sashimono-update` は `pacman` の入り口で、`pacman -Sy`、`pacman -Qu`、`pacman -Syu` を呼ぶだけ。`pacman` を直接使ってもよい。配布の場所は、`/etc/pacman.conf` の `[sashimono]` の `Server`。

当て方の約束:

- **署名**: パッケージもデータベースも、Sashimono の鍵の署名がなければ拒否される(`SigLevel = Required DatabaseRequired TrustedOnly`)。配る場所が書き換えられても、署名の鍵を持つ人以外は、利用者のシステムに何も入れられない
- **`/etc` のファイル**: 利用者が直していたら上書きしない。新しい版は `*.pacnew`(`sashimono-update status` で一覧)
- **カーネル**: 更新の前に、いまのカーネルと initramfs を、`/boot/vmlinuz.old` と `/boot/initrd.img.old` に(ハードリンクで)残し、モジュールも取っておく。更新のあと、新しい initramfs を作り、`/boot/vmlinuz` と `/boot/initrd.img`(GRUB が指す)を新しいものに付け替え、前のモジュールを戻す。GRUB の項目に「(previous kernel)」が出るので、新しいカーネルで起動できなくても、古いほうで起動できる。実装は `config/update/boot-hook` と、`pacman` のフック `30-sashimono-boot-pre.hook`、`70-sashimono-boot-post.hook`(`/usr/share/libalpm/hooks/`)
- 途中で止まったら、もう一度 `apply` すればよい。`pacman` は、取得と署名の確認を全部終えてから、ファイルを置く
- リポジトリのデータベースが取れなかったときは、1 回だけ、手元の写しを捨てて全部取り直す(`pacman -Syy`)。配る場所を変えた直後に、手元の写しより古い日付のデータベースが取り直されず、署名とだけ組が合わなくなることがあるため(VM で起きた。`test-update.sh` の 6 で再現して確かめた)

## 3. 版を出す(手順)

```
# 1. パッケージの版を上げて、ビルドする(BLFS のスクリプトの版を直す)。ISO を作る(13-iso.sh)と、リポジトリ(/mnt/sashimono-releases/repo)に、
#    新しいパッケージができ、署名される。前のものは、そのまま残る(利用者が、どの版からでも更新できる)
# 2. /mnt/sashimono-releases/repo の全ファイル(*.pkg.tar.zst、*.sig、sashimono.db*、sashimono.files*)を、配る場所に置く
```

配る場所の候補は、`pacman` が `Server` として読める、ファイルが平らに並んだ場所(GitHub Releases の決まったタグ、静的なウェブサーバー、など)。いまの `pacman.conf` は、`https://github.com/Coltsvanilla/sashimono/releases/download/repo`(タグ `repo`)を指している。**まだ公開していない**ので、`sashimono-update check` は、リポジトリを読めないと表示する。公開するときは、タグ `repo` のリリースに、上のファイルを全部載せ(同じ名前は上書き)、公開鍵(`config/pacman/keyring/`)が、システムに入っていることを確かめる。ネットワークを使わずに試すときは、`python3 -m http.server`(WSL2)を立て、`/etc/pacman.conf` の `Server` をそれに向ける。

## できていないこと、限界

- **依存関係**: 基本のソフトのパッケージには、`depends` が入っていない(ツリーのまま詰めるため)。`pacman -R` で消しても、ほかのソフトが使っているかは警告されない。新しく足すパッケージには、`depends` を書ける
- **更新は、ファイル単位ではなくパッケージ単位**: 1 つのファイルが変わっても、そのパッケージ全体(カーネルは 30 MB、Firefox は数百 MB)を取る。差分(部分だけ送る)の仕組みはない
- **`.MTREE` がない**ので、`pacman -Qkk`(中身の検査)は使えない
- **複数のパッケージが同じディレクトリを作る**とき、そのディレクトリの権限は、入れる順番で決まる(`etc/ssl/certs/` が 0555 でなく 0755 になる例を、試験で確認した。ファイルには影響しない)
- 当て終わる前に電源が切れたとき: `pacman` が置いているファイルのうち、途中のものだけが新しい状態になる。もう一度 `apply` すれば直る
- 古い `channel`(古い版)に差し替える攻撃(新しい更新を届かなくする)には、署名だけでは備えられない
- 古くなったカーネルを消す道具はない(`.old` は、次の更新で入れ替わる。前々のカーネルは残らない)
- ブートローダー(GRUB)自体の更新は、配らない(`grub.cfg` と、ディスク上の GRUB の本体には触れない)
- 実機では試していない。VM(VirtualBox、BIOS)では、2026-12-10 に次を確かめた: ライブ環境と、ライブ ISO から `sashimono-install` で入れたシステムの両方で、初回の起動で鍵束が作られて Sashimono の鍵が信頼される、`pacman -Q` が 300 個で警告なし、ホスト(WSL2)から http で配った署名つきのリポジトリで `sashimono-update check` が「更新はありません」、新しい `bc` を置いたリポジトリで `sashimono-update apply -y` が `bc 7.0.3-2` に更新する。同じ VM で、偽の新しいカーネル(7.1.9。中身は 7.1.8 の末尾に印を足したもの)の更新も確かめた: `sashimono-update apply -y` で、更新の前のフックが前のカーネルを `.old` に残し、後のフックが VM の中で `initrd.img-7.1.9` を作って `/boot/vmlinuz` と `initrd.img` を付け替え、`/usr/lib/modules/7.1.8` も残った。再起動すると、GRUB の既定の項目(`BOOT_IMAGE=/boot/vmlinuz`、つまり新しいカーネルと、フックが作った initramfs)で、ログイン画面(LightDM)まで起動した。`grub.cfg` には「(previous kernel)」の項目があり、それが指す `/boot/vmlinuz.old` と `initrd.img.old` もあった。もう一度再起動して、GRUB の画面で「Sashimono (previous kernel)」を選ぶと、`BOOT_IMAGE=/boot/vmlinuz.old`(更新の前のカーネルを、フックがハードリンクで残したもの)と `initrd.img.old` で、ログイン画面まで起動した(GRUB の待ち時間は 1 秒なので、VM には起動の間じゅう下矢印キーを送って、画面で止めた)。偽のカーネルは中身が同じなので、どちらのカーネルが動いたかは `uname -r` では区別できず、どの項目から起動したかは `/proc/cmdline` の `BOOT_IMAGE` で確かめた
- 助言の一覧は、直った版を載せていないので、どの更新が本当に必要かの判断は人がする

## VM で試すときの注意

VirtualBox の NAT(既定)は、VM から `10.0.2.2` でホストの `127.0.0.1` に届かない設定になっている(`localhostReachable=0`。変えるには VM を止めて `VBoxManage modifyvm <vm> --nat-localhostreachable1 on`)。
WSL2 の `python3 -m http.server` も、同じ理由で `10.0.2.2` からは見えなかった。WSL2 のネットワークの形によって、届くアドレスが違う。ミラーのときは、ホストの LAN 側のアドレス(例 `192.168.1.160`)で待ち受けて、VM からはそのアドレスを `Server` に使うと届いた。NAT のとき(2026-12-10)は、WSL2 の中で `0.0.0.0` で待ち受け、VM からは WSL2 のアドレス(`ip -4 addr` の `eth0`。例 `172.31.162.98`)で届いた
