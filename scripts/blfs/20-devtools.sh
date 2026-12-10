#!/bin/bash
# 開発の道具: VSCodium(コードエディター)、Git と、Claude Code を入れる道具。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 20-devtools.sh (先に 04-3-xfce と 19-laptop)
# 手順: BLFS 13.1-systemd の NSPR、NSS、libxkbcommon、Cups の各ページと、開発版の BLFS の Git のページ。VSCodium は配布元の Linux 版
#
# 本と違うところ:
# - VSCodium はソースからは作らない。配布元(github.com/VSCodium/vscodium)が作った Linux 版を
#   /usr/lib/vscodium に置く(ソースから作るには Node.js と、ビルドの途中でのダウンロードが要る)。
#   MIT ライセンスで、拡張機能は Microsoft のストアではなく Open VSX から入る
# - NSPR、NSS、libxkbcommon、Cups の libcups は、VSCodium(Electron)が使うので入れる
# - libxkbcommon は Wayland がないので、Wayland 向けを作らない(-D enable-wayland=false)
# - Cups は、ライブラリ(libcups)のためだけに入れる。印刷のサービス(cups.service)は有効にしない
#   (印刷には cups-filters なども要る。まだ入れていない)
# - Claude Code は配らない。公式のインストーラーを使う人の PC で実行する道具
#   (sashimono-install-claude-code)と、メニューの項目だけを置く(docs/stage5-devtools.md)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/apps/sashimono-install-claude-code" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/apps not found ==="; exit 1; }

# --- VSCodium が使うライブラリ
pkg https://archive.mozilla.org/pub/nspr/releases/v4.40/src/nspr-4.40.tar.gz 0c3c871158cc9af694f1f7d2b799ffd8 << 'EOF'
cd nspr
sed -i '/^RELEASE/s|^|#|' pr/src/misc/Makefile.in
sed -i 's|$(LIBRARY) ||'  config/rules.mk
./configure --prefix=/usr --with-mozilla --with-pthreads --enable-64bit
make
make install
EOF

fetch https://www.linuxfromscratch.org/patches/blfs/13.1/nss-standalone-1.patch f8a7ce473bd61792ef182cf0fb2d359a
pkg https://archive.mozilla.org/pub/security/nss/releases/NSS_3_135_RTM/src/nss-3.135.tar.gz e43a471b800b2c9f834cd1b308921567 << 'EOF'
patch -Np1 -i /sources/blfs/nss-standalone-1.patch
cd nss
make BUILD_OPT=1 NSPR_INCLUDE_DIR=/usr/include/nspr USE_SYSTEM_ZLIB=1 ZLIB_LIBS=-lz NSS_ENABLE_WERROR=0 NSS_USE_SYSTEM_SQLITE=1 USE_64=1
cd ../dist
install -v -m755 Linux*/lib/*.so  /usr/lib
install -v -m644 Linux*/lib/*.chk /usr/lib
install -v -m755 -d               /usr/include/nss
cp -v -RL {public,private}/nss/*  /usr/include/nss
install -v -m755 Linux*/bin/{certutil,nss-config,pk12util} /usr/bin
install -v -m644 Linux*/lib/pkgconfig/nss.pc  /usr/lib/pkgconfig
ln -sfv ./pkcs11/p11-kit-trust.so /usr/lib/libnssckbi.so
EOF

fetch https://www.linuxfromscratch.org/patches/blfs/13.1/libxkbcommon-1.13.2-upstream_fix-1.patch aba273b7ce6ef1ce8c17491f81aadce6
pkg https://github.com/lfs-book/libxkbcommon/archive/v1.13.2/libxkbcommon-1.13.2.tar.gz 07f838f575d62c267cfc53eaf5ee739b << 'EOF'
patch -Np1 -i /sources/blfs/libxkbcommon-1.13.2-upstream_fix-1.patch
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D enable-docs=false -D enable-wayland=false
ninja
ninja install
EOF

# Cups: 本のとおり、lp のユーザーと lpadmin のグループを先に作る
getent passwd lp > /dev/null || useradd -c "Print Service User" -d /var/spool/cups -g lp -s /bin/false -u 9 lp
getent group lpadmin > /dev/null || groupadd -g 19 lpadmin
pkg https://github.com/OpenPrinting/cups/releases/download/v2.4.21/cups-2.4.21-source.tar.gz 251b40d666fafbbb5ba47b15760b8445 cups-2.4.21.tar.gz << 'EOF'
sed -i 's#@CUPS_HTMLVIEW@#firefox#' desktop/cups.desktop.in
./configure --libdir=/usr/lib --with-rundir=/run/cups --with-system-groups=lpadmin --with-docdir=/usr/share/cups/doc-2.4.21
make
make install
ln -svnf ../cups/doc-2.4.21 /usr/share/doc/cups-2.4.21
echo "ServerName /run/cups/cups.sock" > /etc/cups/client.conf
cat > /etc/pam.d/cups << 'PAM'
# Begin /etc/pam.d/cups

auth    include system-auth
account include system-account
session include system-session

# End /etc/pam.d/cups
PAM
EOF
# 印刷のサービスは有効にしない(make install が有効にしていたら、戻す)
systemctl disable cups.service cups.socket cups.path > /dev/null 2>&1 || true

# --- VSCodium(配布元が作った Linux 版。SHA-256 は配布元の .sha256 と一致することを確かめた)
pkg https://github.com/VSCodium/vscodium/releases/download/1.143.17232/VSCodium-linux-x64-1.143.17232.tar.gz c88578e4e1db0eced85b4c43df13a91b vscodium-1.143.17232.tar.gz << 'EOF'
rm -rf /usr/lib/vscodium
install -dm755 /usr/lib/vscodium
cp -a . /usr/lib/vscodium/
ln -sfv ../lib/vscodium/bin/codium /usr/bin/codium
install -Dm644 resources/app/resources/linux/code.png /usr/share/pixmaps/vscodium.png
install -dm755 /usr/share/licenses/vscodium
ln -sfv /usr/lib/vscodium/resources/app/LICENSE.txt /usr/share/licenses/vscodium/LICENSE.txt
ln -sfv /usr/lib/vscodium/LICENSES.chromium.html /usr/share/licenses/vscodium/LICENSES.chromium.html
EOF
install -Dm644 "$CONF/apps/codium.desktop" /usr/share/applications/codium.desktop
# Electron のサンドボックスは、カーネルの user namespace を使う(Sashimono は有効。blfs-09-kernel-userns.md)。
# root の権限で動く予備の chrome-sandbox(setuid)は要らないので、権限を外す
chmod 0755 /usr/lib/vscodium/chrome-sandbox

# --- VSCodium の日本語の言語パック(Open VSX の MS-CEINTL.vscode-language-pack-ja。MIT)
# Open VSX には 1.131 の次が 1.148(VSCodium 1.148 以上が要る)しかないので、1.131 を使う
# (1.131 より後に増えた文言は英語のまま。VSCodium を上げたら、言語パックも上げる)。
# SHA-256 は Open VSX の .sha256 と一致することを確かめた。
# 新しいユーザーのために /etc/skel に入れ、もういるユーザーには写す(VSCodium は OS の言語が日本語なら、これを使う)
fetch https://open-vsx.org/api/MS-CEINTL/vscode-language-pack-ja/1.131.0/file/MS-CEINTL.vscode-language-pack-ja-1.131.0.vsix bfdbdd0939e1d2e1ba603376c48f4311 vscode-language-pack-ja-1.131.0.vsix
JA=/etc/skel/.vscode-oss/extensions
if [ ! -d $JA/ms-ceintl.vscode-language-pack-ja-1.131.0 ]; then
  rm -rf /etc/skel/.vscode-oss
  tmpd=$(mktemp -d)
  # WSL の上で作るときに、codium が「WSL では Windows 版を」と聞いて止まらないように
  DONT_PROMPT_WSL_INSTALL=1 codium --install-extension /sources/blfs/vscode-language-pack-ja-1.131.0.vsix \
    --extensions-dir $JA --user-data-dir "$tmpd" --no-sandbox > /dev/null 2>&1 < /dev/null
  rm -rf "$tmpd"
fi
[ -f $JA/ms-ceintl.vscode-language-pack-ja-1.131.0/package.json ] || { echo "=== NG: Japanese language pack for VSCodium ==="; exit 1; }
# VSCodium は OS の言語では切り替わらない。argv.json の locale で日本語を選ぶ。
# 言語パックの一覧(~/.config/VSCodium/languagepacks.json)は、VSCodium が初めて起動したときに作るので、
# 初めての起動だけは英語で、2 回目から日本語になる(一覧は絶対パスを持つので、前もって作れない)
cat > /etc/skel/.vscode-oss/argv.json << 'EOF'
// VSCodium の起動の設定(Sashimono: 画面を日本語にする。英語にするときは "en" に変える)
{
	"locale": "ja"
}
EOF
chmod 644 /etc/skel/.vscode-oss/argv.json
for h in /home/*; do
  [ -d "$h" ] || continue
  [ -e "$h/.vscode-oss" ] || cp -a /etc/skel/.vscode-oss "$h/"
  [ -e "$h/.vscode-oss/argv.json" ] || cp /etc/skel/.vscode-oss/argv.json "$h/.vscode-oss/"
  chown -R --reference="$h" "$h/.vscode-oss"
done

# --- Git(BLFS の Git のページ。2026-12-10 に足した)
# 本と違うところ: 説明書は、asciidoc で作らず、配布元が作った man の tarball(git-manpages)を入れる。
# HTML の説明書(git-htmldocs)は入れない。Rust(cargo)は入れていないので、NO_RUST=1 で Rust の部品なしで作る
# (2.56 では任意。ただし Makefile は、指定しないと cargo を使おうとする。Git 3.0 からは Rust が必須になる)
fetch https://www.kernel.org/pub/software/scm/git/git-manpages-2.56.1.tar.xz d2e0cf10ee12db48ca55381197324d0f
pkg https://www.kernel.org/pub/software/scm/git/git-2.56.1.tar.xz d2df0c50f3efa05e578ef0fe0bc198b9 << 'EOF'
./configure --prefix=/usr --with-gitconfig=/etc/gitconfig --with-python=python3 --with-libpcre2
make NO_RUST=1
make NO_RUST=1 perllibdir=/usr/lib/perl5/$(perl -e 'printf "%vd", $^V' | cut -d. -f1,2)/site_perl install
tar -xf /sources/blfs/git-manpages-2.56.1.tar.xz -C /usr/share/man --no-same-owner --no-overwrite-dir
EOF

# --- Claude Code を入れる道具(Claude Code そのものは入れない)
bash -n "$CONF/apps/sashimono-install-claude-code" || { echo "=== NG: syntax error in sashimono-install-claude-code ==="; exit 1; }
install -m755 "$CONF/apps/sashimono-install-claude-code" /usr/bin/sashimono-install-claude-code
install -Dm644 "$CONF/apps/sashimono-install-claude-code.desktop" /usr/share/applications/sashimono-install-claude-code.desktop

command -v update-desktop-database > /dev/null && update-desktop-database -q /usr/share/applications || true

for f in /usr/lib/libnss3.so /usr/lib/libnspr4.so /usr/lib/libxkbcommon.so.0 /usr/lib/libcups.so.2 /usr/bin/git /usr/share/man/man1/git.1 \
         /usr/lib/vscodium/codium /usr/bin/codium /usr/share/pixmaps/vscodium.png \
         /usr/share/applications/codium.desktop /usr/bin/sashimono-install-claude-code \
         /usr/share/applications/sashimono-install-claude-code.desktop; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
# VSCodium が使うライブラリが、すべて見つかること(Microsoft のログイン用の拡張機能は使わないので除く)
if ldd /usr/lib/vscodium/codium | grep -q "not found"; then
  ldd /usr/lib/vscodium/codium | grep "not found"
  echo "=== NG: VSCodium needs libraries that are not installed ==="; exit 1
fi
git --version > /dev/null || { echo "=== NG: git does not run ==="; exit 1; }
echo "=== ALL OK: devtools (VSCodium, Claude Code installer, $(git --version)) ==="
