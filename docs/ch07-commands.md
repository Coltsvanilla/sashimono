# 7章: chroot に入り、残りの一時ツールを作る(コマンド集)

ここからは `lfs` ユーザーではなく **root** で作業します。`chroot` で `$LFS` を「/」に切り替え、6章で作った道具だけを使います。

出典: [LFS 13.1-systemd 7章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter07/introduction.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter07/introduction.html))。コマンドは本の内容(MIT ライセンス)をもとに、安全のための判定と、展開と片付けを足したものです。

## どこで実行するかを見分ける

| プロンプト | 場所 | この章で使う節 |
| --- | --- | --- |
| `root@lfs-host:~#` | Debian(chroot の外) | 7.2〜7.4 |
| `(lfs chroot) ...#` | LFS の中 | 7.5 以降 |

**枠を貼る前に、毎回プロンプトを確認してください。**

## 始める前に(Debian の root)

`lfs` ユーザーにいる場合は `exit` で root に戻ります。

```bash
whoami           # root
echo $LFS        # /mnt/lfs
findmnt $LFS     # 何も出なければ中止
```

4章で名前を変えたファイルを元に戻します。

```bash
[ -e /etc/bash.bashrc.NOUSE ] && mv -v /etc/bash.bashrc.NOUSE /etc/bash.bashrc
```

## 7.2 持ち主を root に変える(Debian の root)

`lfs` ユーザーのままだと、後で同じ番号の別ユーザーが書き換えられてしまうためです。

```bash
if [ "$LFS" = /mnt/lfs ]; then
  chown --from lfs -R root:root $LFS/{usr,var,etc,tools}
  case $(uname -m) in
    x86_64) chown --from lfs -R root:root $LFS/lib64 ;;
  esac
  echo "=== OK: 7.2 ==="
else
  echo "LFS が未設定です"
fi
```

## 7.3 仮想ファイルシステムをつなぐ(Debian の root)

`/dev` や `/proc` は、カーネルが用意する情報の窓口です。chroot の中でも使えるようにします。**再起動するたびに、この枠と 7.4 を実行します**(すでにつながっているものは飛ばします)。

```bash
if [ "$LFS" = /mnt/lfs ] && mountpoint -q $LFS; then
  mkdir -pv $LFS/{dev,proc,sys,run}
  mountpoint -q $LFS/dev     || mount -v --bind /dev $LFS/dev
  mountpoint -q $LFS/dev/pts || mount -vt devpts devpts -o gid=5,mode=0620 $LFS/dev/pts
  mountpoint -q $LFS/proc    || mount -vt proc proc $LFS/proc
  mountpoint -q $LFS/sys     || mount -vt sysfs sysfs $LFS/sys
  mountpoint -q $LFS/run     || mount -vt tmpfs tmpfs $LFS/run
  if [ -h $LFS/dev/shm ]; then
    install -v -d -m 1777 $LFS$(realpath /dev/shm)
  else
    mountpoint -q $LFS/dev/shm || mount -vt tmpfs -o nosuid,nodev tmpfs $LFS/dev/shm
  fi
  findmnt -R $LFS
else
  echo "LFS が未設定か、マウントされていません"
fi
```

一覧に `/mnt/lfs/dev`、`/mnt/lfs/proc`、`/mnt/lfs/sys`、`/mnt/lfs/run` があれば成功です。

## 7.4 chroot に入る(Debian の root)

**この枠だけを貼ってください。**

```bash
chroot "$LFS" /usr/bin/env -i   \
    HOME=/root                  \
    TERM="$TERM"                \
    PS1='(lfs chroot) \u:\w\$ ' \
    PATH=/usr/bin:/usr/sbin     \
    MAKEFLAGS="-j$(nproc)"      \
    TESTSUITEFLAGS="-j$(nproc)" \
    /bin/bash --login
```

プロンプトが `(lfs chroot) I have no name!` になれば成功です。名前がないのは、まだ `/etc/passwd` がないためで、正常です。

## 7.5 ディレクトリを作る(chroot の中)

```bash
if [ ! -e /etc/debian_version ] && [ -d /sources ]; then
  mkdir -pv /{boot,home,mnt,opt,srv}

  mkdir -pv /etc/{opt,sysconfig}
  mkdir -pv /lib/firmware
  mkdir -pv /media/{floppy,cdrom}
  mkdir -pv /usr/{,local/}{include,src}
  mkdir -pv /usr/lib/locale
  mkdir -pv /usr/local/{bin,lib,sbin}
  mkdir -pv /usr/{,local/}share/{color,dict,doc,info,locale,man}
  mkdir -pv /usr/{,local/}share/{misc,terminfo,zoneinfo}
  mkdir -pv /usr/{,local/}share/man/man{1..8}
  mkdir -pv /var/{cache,local,log,mail,opt,spool}
  mkdir -pv /var/lib/{color,misc,locate}

  ln -sfv /run /var/run
  ln -sfv /run/lock /var/lock

  install -dv -m 0750 /root
  install -dv -m 1777 /tmp /var/tmp
  echo "=== OK: 7.5 ==="
else
  echo "chroot の外です。実行しません"
fi
```

## 7.6 基本のファイルを作る(chroot の中)

ユーザーとグループの一覧などを作ります。**1回だけ実行します。**

```bash
if [ ! -e /etc/debian_version ] && [ -d /sources ]; then
ln -sfv /proc/self/mounts /etc/mtab

cat > /etc/hosts << EOF
127.0.0.1  localhost $(hostname)
::1        localhost
EOF

cat > /etc/passwd << "EOF"
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
EOF

cat > /etc/group << "EOF"
root:x:0:
bin:x:1:daemon
sys:x:2:
kmem:x:3:
tape:x:4:
tty:x:5:
daemon:x:6:
floppy:x:7:
disk:x:8:
lp:x:9:
dialout:x:10:
audio:x:11:
video:x:12:
utmp:x:13:
clock:x:14:
cdrom:x:15:
adm:x:16:
messagebus:x:18:
systemd-journal:x:23:
input:x:24:
mail:x:34:
kvm:x:61:
systemd-journal-gateway:x:73:
systemd-journal-remote:x:74:
systemd-journal-upload:x:75:
systemd-network:x:76:
systemd-resolve:x:77:
systemd-timesync:x:78:
systemd-coredump:x:79:
uuidd:x:80:
systemd-oom:x:81:
wheel:x:97:
users:x:999:
nogroup:x:65534:
EOF

echo "tester:x:101:101::/home/tester:/bin/bash" >> /etc/passwd
echo "tester:x:101:" >> /etc/group
install -o tester -d /home/tester
echo "=== OK: 7.6 前半 ==="
else
  echo "chroot の外です。実行しません"
fi
```

名前が表示されるように、シェルを起動し直します。

```bash
exec /usr/bin/bash --login
```

プロンプトが `(lfs chroot) root:/#` になります。続けてログ用のファイルを作ります。

```bash
if [ ! -e /etc/debian_version ] && [ -d /sources ]; then
  touch /var/log/{btmp,lastlog,faillog,wtmp}
  chgrp -v utmp /var/log/lastlog
  chmod -v 664  /var/log/lastlog
  chmod -v 600  /var/log/btmp
  echo "=== OK: 7.6 後半 ==="
else
  echo "chroot の外です。実行しません"
fi
```

## 7.7〜7.14 残りの一時ツール(chroot の中)

6章と同じく、枠を1つずつ貼り、`=== OK: 名前 ===` を確認します。

### 7.7 Gettext(翻訳メッセージ)

```bash
cd /sources &&
rm -rf gettext-1.0 &&
tar -xf gettext-1.0.tar.xz &&
cd gettext-1.0 &&
./configure --disable-shared &&
make &&
cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin &&
cd /sources &&
rm -rf gettext-1.0 &&
echo "=== OK: Gettext ==="
```

### 7.8 Bison(構文解析器の生成)

```bash
cd /sources &&
rm -rf bison-3.8.2 &&
tar -xf bison-3.8.2.tar.xz &&
cd bison-3.8.2 &&
./configure --prefix=/usr \
            --docdir=/usr/share/doc/bison-3.8.2 &&
make &&
make install &&
cd /sources &&
rm -rf bison-3.8.2 &&
echo "=== OK: Bison ==="
```

### 7.9 Perl

```bash
cd /sources &&
rm -rf perl-5.44.0 &&
tar -xf perl-5.44.0.tar.xz &&
cd perl-5.44.0 &&
sh Configure -des                                         \
             -D prefix=/usr                               \
             -D vendorprefix=/usr                         \
             -D useshrplib                                \
             -D privlib=/usr/lib/perl5/5.44/core_perl     \
             -D archlib=/usr/lib/perl5/5.44/core_perl     \
             -D sitelib=/usr/lib/perl5/5.44/site_perl     \
             -D sitearch=/usr/lib/perl5/5.44/site_perl    \
             -D vendorlib=/usr/lib/perl5/5.44/vendor_perl \
             -D vendorarch=/usr/lib/perl5/5.44/vendor_perl &&
make &&
make install &&
cd /sources &&
rm -rf perl-5.44.0 &&
echo "=== OK: Perl ==="
```

### 7.10 Zlib(圧縮ライブラリ)

```bash
cd /sources &&
rm -rf zlib-1.3.2 &&
tar -xf zlib-1.3.2.tar.gz &&
cd zlib-1.3.2 &&
./configure --prefix=/usr &&
make &&
make install &&
rm -fv /usr/lib/libz.a &&
cd /sources &&
rm -rf zlib-1.3.2 &&
echo "=== OK: Zlib ==="
```

### 7.11 mpdecimal(10進数の計算)

```bash
cd /sources &&
rm -rf mpdecimal-4.0.1 &&
tar -xf mpdecimal-4.0.1.tar.gz &&
cd mpdecimal-4.0.1 &&
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpdecimal-4.0.1 &&
make &&
make install &&
cd /sources &&
rm -rf mpdecimal-4.0.1 &&
echo "=== OK: mpdecimal ==="
```

### 7.12 Python

一部のモジュールが作れない、OpenSSL が必要、という表示が出ても、`OK` が出れば問題ありません。

```bash
cd /sources &&
rm -rf Python-3.14.7 &&
tar -xf Python-3.14.7.tar.xz &&
cd Python-3.14.7 &&
./configure --prefix=/usr       \
            --enable-shared     \
            --without-ensurepip \
            --without-static-libpython &&
make &&
make install &&
cd /sources &&
rm -rf Python-3.14.7 &&
echo "=== OK: Python ==="
```

### 7.13 Texinfo(説明書の生成)

```bash
cd /sources &&
rm -rf texinfo-7.3 &&
tar -xf texinfo-7.3.tar.xz &&
cd texinfo-7.3 &&
./configure --prefix=/usr &&
make &&
make install &&
cd /sources &&
rm -rf texinfo-7.3 &&
echo "=== OK: Texinfo ==="
```

### 7.14 Util-linux(mount などのシステム用コマンド)

```bash
cd /sources &&
rm -rf util-linux-2.42.2 &&
tar -xf util-linux-2.42.2.tar.xz &&
cd util-linux-2.42.2 &&
mkdir -pv /var/lib/hwclock &&
./configure --libdir=/usr/lib     \
            --runstatedir=/run    \
            --disable-chfn-chsh   \
            --disable-login       \
            --disable-nologin     \
            --disable-su          \
            --disable-setpriv     \
            --disable-runuser     \
            --disable-pylibmount  \
            --disable-static      \
            --disable-liblastlog2 \
            --without-python      \
            ADJTIME_PATH=/var/lib/hwclock/adjtime \
            --docdir=/usr/share/doc/util-linux-2.42.2 &&
make &&
make install &&
cd /sources &&
rm -rf util-linux-2.42.2 &&
echo "=== OK: Util-linux ==="
```

## 7.15 後片付け(chroot の中)

不要になった説明書、`.la` ファイル、5章のクロスコンパイラ(`/tools`)を削除します。

```bash
if [ ! -e /etc/debian_version ] && [ -d /sources ]; then
  rm -rf /usr/share/{info,man,doc}/*
  find /usr/{lib,libexec} -name \*.la -delete
  rm -rf /tools
  echo "=== OK: 7.15 ==="
else
  echo "chroot の外です。実行しません"
fi
```

本にはこの後、`tar` でバックアップを作る手順があります。この環境では VirtualBox のスナップショットで代わりにします。

```bash
exit          # chroot から出る
poweroff      # VM の電源を切る
```

電源が切れたら、Windows の PowerShell で実行します。

```powershell
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" snapshot lfs-host take ch07-chroot
```

## 中断と再開

途中でやめるときは、`exit` で chroot を出てから `poweroff` します。再開するときは、Debian に接続して `su -` を実行し、**7.3 と 7.4 の枠**を貼ってから、続きの節に戻ります。

## 考えてみること

- chroot の中と外で、切り替わるものは何か。共有されるものは何か(ヒント: カーネル)
