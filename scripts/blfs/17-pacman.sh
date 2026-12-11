#!/bin/bash
# 段階4の9: パッケージ管理 pacman(7.1.0)と、パッケージを作る makepkg を入れる。
# 起動した LFS でも、chroot の中でも実行できる。仕組みと進め方は docs/stage4-pacman.md。
#   - fakeroot: makepkg が、root でなくてもファイルの持ち主を root にしてパッケージを作るために使う
#   - pacman: パッケージの入れる・消す・調べる(libalpm)と、makepkg、repo-add
#   - 設定: config/pacman/(pacman.conf、makepkg.conf)
# 本と違うところ:
#   - 署名の確認は gpgme で行う(先に 17-gnupg.sh)。pacman.conf は、パッケージとリポジトリの署名を必須にしてある
#   - 文書(asciidoc)は作らない
# 入れたファイルは、ビルドの最後に 18-register.sh が pacman の記録に登録する。
# 署名の鍵束: Sashimono の公開鍵を /usr/share/pacman/keyrings に置く。この機械の鍵束(/etc/pacman.d/gnupg)は、
#   最初の起動のときに、pacman-keyring-init.service が作る(ISO に、全員共通の秘密鍵を入れないため)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/pacman/pacman.conf" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/pacman not found ==="; exit 1; }
for c in meson ninja bsdtar curl zstd xz gettext gpg; do
  command -v $c > /dev/null || { echo "=== NG: $c is missing ==="; exit 1; }
done
[ -e /usr/lib/libgpgme.so ] || { echo "=== NG: gpgme is missing (run 17-gnupg.sh first) ==="; exit 1; }

pkg https://deb.debian.org/debian/pool/main/f/fakeroot/fakeroot_1.37.1.1.orig.tar.gz 55847d03fc96dedacb2f14ce06258849 << 'EOT'
./configure --prefix=/usr              \
            --libdir=/usr/lib/libfakeroot \
            --disable-static           \
            --with-ipc=tcp
make
make install
install -dm755 /etc/ld.so.conf.d
echo /usr/lib/libfakeroot > /etc/ld.so.conf.d/fakeroot.conf
EOT

# gpgme なしでビルドした pacman が残っているとき(第 1 段階のあと)は、ビルドの印を消して、作り直す
if [ -x /usr/bin/pacman ] && ! ldd /usr/bin/pacman | grep -q libgpgme; then rm -f "$DONE/pacman-7.1.0"; fi

pkg https://gitlab.archlinux.org/pacman/pacman/-/releases/v7.1.0/downloads/pacman-7.1.0.tar.xz 90e728aaed08b25d88c1ad0ad952f8ed << 'EOT'
# curl 8.20 から、pacman が fork した子の中で curl の後片付けをすると、止まる(curl の issue 21466)。
# ダウンロードしたあとで、ldconfig やフックを動かすところで、pacman が終わらなくなる。
# Arch の pacman のパッケージが当てている手直し(0001-libalpm-invalidate-curl-data-in-child.patch、
# Christian Hesse、2026-04-30)と同じものを当てる。上流の pacman にはまだ入っていない。
patch -Np1 << 'PATCH'
--- a/lib/libalpm/util.c
+++ b/lib/libalpm/util.c
@@ -673,6 +673,11 @@ int _alpm_run_chroot(alpm_handle_t *handle, const char *cmd, char *const argv[],
 			close(cwdfd);
 		}

+#ifdef HAVE_LIBCURL
+		/* invalidate the curl data - we must not touch it in child */
+		handle->curlm = NULL;
+#endif
+
 		/* use fprintf instead of _alpm_log to send output through the parent */
 		/* don't chroot() to "/": this allows running with less caps when the
 		 * caller puts us in the right root */
PATCH
grep -q 'handle->curlm = NULL;' lib/libalpm/util.c || { echo "=== NG: the curl-in-child patch did not apply ==="; exit 1; }
mkdir build
cd build
meson setup --prefix=/usr --buildtype=release \
            --sysconfdir=/etc --localstatedir=/var \
            -Dldconfig=/usr/sbin/ldconfig \
            -Dscriptlet-shell=/bin/bash   \
            -Dpkg-ext=.pkg.tar.zst        \
            -Dsrc-ext=.src.tar.gz         \
            -Dgpgme=enabled               \
            -Dcrypto=openssl              \
            -Ddoc=disabled                \
            ..
ninja
ninja install
EOT

# 設定(pacman のインストールが入れた既定の設定を、Sashimono のもので置き換える)
install -m644 "$CONF/pacman/pacman.conf" /etc/pacman.conf
install -m644 "$CONF/pacman/makepkg.conf" /etc/makepkg.conf
install -dm755 /var/lib/pacman /var/cache/pacman/pkg /etc/pacman.d/hooks /var/lib/sashimono/repo
install -dm755 /etc/pacman.d/gnupg      # この機械の鍵束の場所。中身は、最初の起動のときに、サービスが作る

# Sashimono の公開鍵(リポジトリの署名を確かめる鍵束)と、最初の起動のときに鍵束を作るサービス
install -dm755 /usr/share/pacman/keyrings
install -m644 "$CONF/pacman/keyring/sashimono.gpg" "$CONF/pacman/keyring/sashimono-trusted" "$CONF/pacman/keyring/sashimono-revoked" /usr/share/pacman/keyrings/
install -m644 "$CONF/pacman/pacman-keyring-init.service" /etc/systemd/system/pacman-keyring-init.service
install -dm755 /etc/systemd/system/multi-user.target.wants
ln -sf /etc/systemd/system/pacman-keyring-init.service /etc/systemd/system/multi-user.target.wants/pacman-keyring-init.service

for c in pacman makepkg repo-add fakeroot; do
  command -v $c > /dev/null || { echo "=== NG: $c was not installed ==="; exit 1; }
done
pacman --version | sed -n 2,3p
echo "=== ALL OK: pacman ($(pacman -V | grep -o 'v[0-9.]*' | head -1)) ==="
