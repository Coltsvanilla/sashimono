# 段階2の1: sudo、証明書、wget

LFS が自分でソースを取得できるようにします。

出典: [BLFS 13.1-systemd](https://www.linuxfromscratch.org/blfs/view/13.1-systemd/)。コマンドは本の内容(MIT ライセンス)をもとに、展開と片付けを足したものです。この LFS には PAM がないので、PAM の設定は省いています。

| 順番 | パッケージ | 役割 |
| --- | --- | --- |
| 1 | sudo | 一般ユーザーから管理者の操作をする |
| 2〜4 | libtasn1、p11-kit、make-ca | HTTPS の相手を確かめる証明書 |
| 5〜7 | libunistring、libidn2、libpsl | wget が必要とする部品 |
| 8 | wget | ファイルを取得する |

## 始める前に

ソースは Windows の `C:\Users\ユーザー名\lfs-blfs\step1\` に取得済みです(本にチェックサムがあるものは一致を確認済み。make-ca は本に記載がありません)。

**PowerShell** から LFS に送ります。

```powershell
scp -P 2223 -r C:\Users\ユーザー名\lfs-blfs\step1 ユーザー名@127.0.0.1:
```

SSH で接続して、root になります。

```powershell
ssh -p 2223 ユーザー名@127.0.0.1
```

```bash
su -
```

作業場所を用意して、ネットワークを確認します。

```bash
mkdir -p /sources/blfs &&
cp /home/ユーザー名/step1/* /sources/blfs/ &&
cd /sources/blfs &&
export MAKEFLAGS=-j4 &&
ping -c 3 www.linuxfromscratch.org &&
echo "=== OK: 準備 ==="
```

以降の枠も、同じ画面で順に貼ります。接続し直した場合は、`su -` の後に `export MAKEFLAGS=-j4` を実行してください。

## 1. sudo

```bash
cd /sources/blfs &&
rm -rf sudo-1.9.17p2 &&
tar -xf sudo-1.9.17p2.tar.gz &&
cd sudo-1.9.17p2 &&
sed -e 's/\([->.a-zA-Z_]*\)->length/ASN1_STRING_length(\1)/' \
    -i lib/iolog/hostcheck.c &&
./configure --prefix=/usr         \
            --libexecdir=/usr/lib \
            --with-secure-path    \
            --with-env-editor     \
            --docdir=/usr/share/doc/sudo-1.9.17p2 \
            --with-passprompt="[sudo] password for %p: " &&
make &&
make install &&
cat > /etc/sudoers.d/00-sudo << "EOF"
Defaults secure_path="/usr/sbin:/usr/bin"
%wheel ALL=(ALL) ALL
EOF
usermod -aG wheel ユーザー名 &&
echo "=== OK: sudo ==="
```

`wheel` グループのユーザーが `sudo` を使えます。そのユーザーを追加したので、次に接続し直した後から有効です。

## 2. libtasn1

```bash
cd /sources/blfs &&
rm -rf libtasn1-4.21.0 &&
tar -xf libtasn1-4.21.0.tar.gz &&
cd libtasn1-4.21.0 &&
./configure --prefix=/usr --disable-static &&
make &&
make install &&
echo "=== OK: libtasn1 ==="
```

## 3. p11-kit

```bash
cd /sources/blfs &&
rm -rf p11-kit-0.26.5 &&
tar -xf p11-kit-0.26.5.tar.xz &&
cd p11-kit-0.26.5 &&
sed '20,$ d' -i trust/trust-extract-compat &&
cat >> trust/trust-extract-compat << "EOF"
# Copy existing anchor modifications to /etc/ssl/local
/usr/libexec/make-ca/copy-trust-modifications
# Update trust stores
/usr/sbin/make-ca -r
EOF
mkdir p11-build &&
cd    p11-build &&
meson setup ..            \
      --prefix=/usr       \
      --buildtype=release \
      -D trust_paths=/etc/pki/anchors &&
ninja &&
ninja install &&
ln -sfv /usr/libexec/p11-kit/trust-extract-compat \
        /usr/bin/update-ca-certificates &&
echo "=== OK: p11-kit ==="
```

## 4. make-ca

`make-ca -g` は、Mozilla の証明書の一覧をダウンロードします。ネットワークが必要です。

```bash
cd /sources/blfs &&
rm -rf make-ca-1.16.1 &&
tar -xf make-ca-1.16.1.tar.gz &&
cd make-ca-1.16.1 &&
sed '/mktemp/s/-t //' -i make-ca &&
make install &&
install -vdm755 /etc/ssl/local &&
/usr/sbin/make-ca -g &&
systemctl enable update-pki.timer &&
echo "=== OK: make-ca ==="
```

## 5. libunistring

```bash
cd /sources/blfs &&
rm -rf libunistring-1.4.2 &&
tar -xf libunistring-1.4.2.tar.xz &&
cd libunistring-1.4.2 &&
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/libunistring-1.4.2 &&
make &&
make install &&
echo "=== OK: libunistring ==="
```

## 6. libidn2

```bash
cd /sources/blfs &&
rm -rf libidn2-2.3.8 &&
tar -xf libidn2-2.3.8.tar.gz &&
cd libidn2-2.3.8 &&
./configure --prefix=/usr --disable-static &&
make &&
make install &&
echo "=== OK: libidn2 ==="
```

## 7. libpsl

```bash
cd /sources/blfs &&
rm -rf libpsl-0.23.3 &&
tar -xf libpsl-0.23.3.tar.gz &&
cd libpsl-0.23.3 &&
mkdir build &&
cd    build &&
meson setup --prefix=/usr --buildtype=release &&
ninja &&
ninja install &&
echo "=== OK: libpsl ==="
```

## 8. wget

```bash
cd /sources/blfs &&
rm -rf wget-1.25.0 &&
tar -xf wget-1.25.0.tar.gz &&
cd wget-1.25.0 &&
NEW_LINE='#if !defined OPENSSL_NO_SSL3_METHOD && OPENSSL_VERSION_NUMBER < 0x40000000L' &&
sed -i "/SSL3/c $NEW_LINE" src/openssl.c &&
./configure --prefix=/usr      \
            --sysconfdir=/etc  \
            --with-ssl=openssl &&
make &&
make install &&
echo "=== OK: wget ==="
```

## 確認

```bash
wget -q --spider https://www.linuxfromscratch.org && echo "=== OK: HTTPS ==="
```

`=== OK: HTTPS ===` が出れば、証明書と wget の両方が動いています。

## 考えてみること

- 証明書がないと、HTTPS で何が確かめられなくなるか
- `su -` と `sudo` は、必要なパスワードがどう違うか
