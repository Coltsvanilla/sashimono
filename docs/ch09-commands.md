# 9章: システム設定

出典: [LFS 13.1-systemd 9章](https://www.linuxfromscratch.org/lfs/view/13.1-systemd/chapter09/introduction.html)([日本語訳](https://lfsbookja.github.io/lfsbookja-doc/13.1-sysdja/chapter09/introduction.html))。コマンドは本の内容(MIT ライセンス)をもとに、値をこの環境に合わせ、安全のための判定を足したものです。

ビルドはありません。起動したときに使う設定ファイルを書くだけです。

## 始める前に

Windows のターミナルから chroot に入ります([wsl2.md](wsl2.md))。

```powershell
wsl -d Debian -u root
```

```bash
lfs-chroot
```

## この環境で選んだ値

違うものにしたい場合は、貼る前に書き換えます。

| 項目 | 値 | 理由 |
| --- | --- | --- |
| ホスト名 | `lfs` | 本の例のまま。好きな名前でよい |
| ネットワーク | DHCP | VM は NAT で、アドレスが自動で配られる |
| キーボード | `us` | Windows と同じ英語配列(101 キー) |
| ロケール | `ja_JP.UTF-8` | 日本語環境にする(8.5 で作成済み) |
| ハードウェア時計 | UTC | VM の設定が UTC。そのため `/etc/adjtime` は作らない |

タイムゾーン(`Asia/Tokyo`)は 8.5 で設定済みです。

## 9.2 ネットワーク

本ではネットワークの接続名(`<network-device-name>`)を指定します。接続名は起動するまで確定できないので、ここでは有線 LAN 全般に当たる `en*` にしています。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
cat > /etc/systemd/network/10-eth-dhcp.network << "EOF"
[Match]
Name=en*

[Network]
DHCP=ipv4

[DHCPv4]
UseDomains=true
EOF

echo "lfs" > /etc/hostname

cat > /etc/hosts << "EOF"
# Begin /etc/hosts

::1       ip6-localhost ip6-loopback
ff02::1   ip6-allnodes
ff02::2   ip6-allrouters

# End /etc/hosts
EOF
echo "=== OK: 9.2 ==="
else
  echo "chroot の外です"
fi
```

- `/etc/hosts` は 7.6 で作った仮のものを置き換える。`localhost` と自分のホスト名は、`nsswitch.conf` の `myhostname` が解決する
- `/etc/resolv.conf` は作らない。起動時に `systemd-resolved` が用意する

## 9.3、9.4 デバイスの管理

読むだけです。9.4 は、同じ種類の機器が複数あって名前が入れ替わる場合の対策で、この VM では不要です。

## 9.5〜9.7 時計、コンソール、ロケール

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
cat > /etc/vconsole.conf << "EOF"
KEYMAP=us
FONT=Lat2-Terminus16
EOF

cat > /etc/locale.conf << "EOF"
LANG=ja_JP.UTF-8
EOF

cat > /etc/profile << "EOF"
# Begin /etc/profile

for i in $(locale); do
  unset ${i%=*}
done

if [[ "$TERM" = linux ]]; then
  export LANG=C.UTF-8
else
  source /etc/locale.conf

  for i in $(locale); do
    key=${i%=*}
    if [[ -v $key ]]; then
      export $key
    fi
  done
fi

# End /etc/profile
EOF
echo "=== OK: 9.5-9.7 ==="
else
  echo "chroot の外です"
fi
```

VM の画面(Linux コンソール)は日本語の文字を表示できないので、`/etc/profile` はそこだけ英語(`C.UTF-8`)にします。SSH やデスクトップの端末では日本語になります。

`timedatectl` と `localectl` は、chroot の中では使えません。起動した後に使います。

## 9.8、9.9 inputrc と shells

`/etc/inputrc` はキー操作の設定、`/etc/shells` はログインに使えるシェルの一覧です。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
cat > /etc/inputrc << "EOF"
# Begin /etc/inputrc
# Modified by Chris Lynn <roryo@roryo.dynup.net>

# Allow the command prompt to wrap to the next line
set horizontal-scroll-mode Off

# Enable 8-bit input
set meta-flag On
set input-meta On

# Turns off 8th bit stripping
set convert-meta Off

# Keep the 8th bit for display
set output-meta On

# none, visible or audible
set bell-style none

# All of the following map the escape sequence of the value
# contained in the 1st argument to the readline specific functions
"\eOd": backward-word
"\eOc": forward-word

# for linux console
"\e[1~": beginning-of-line
"\e[4~": end-of-line
"\e[5~": beginning-of-history
"\e[6~": end-of-history
"\e[3~": delete-char
"\e[2~": quoted-insert

# for xterm
"\eOH": beginning-of-line
"\eOF": end-of-line

# for Konsole
"\e[H": beginning-of-line
"\e[F": end-of-line

# End /etc/inputrc
EOF

cat > /etc/shells << "EOF"
# Begin /etc/shells

/bin/sh
/bin/bash

# End /etc/shells
EOF
echo "=== OK: 9.8-9.9 ==="
else
  echo "chroot の外です"
fi
```

## 9.10 Systemd の設定(任意)

ここは任意です。次の設定は、起動時のメッセージが画面から消えないようにします。初めての起動で問題を調べやすくなります。

```bash
if [ -d /sources ] && [ ! -e /etc/debian_version ]; then
mkdir -pv /etc/systemd/system/getty@tty1.service.d

cat > /etc/systemd/system/getty@tty1.service.d/noclear.conf << "EOF"
[Service]
TTYVTDisallocate=no
EOF
echo "=== OK: 9.10 ==="
else
  echo "chroot の外です"
fi
```

残りの節(`journalctl` や `systemctl` の使い方)は、起動した後に読み返すと役に立ちます。

## 終わったら保存する

`exit` で chroot を出てから実行します。

```bash
tar --numeric-owner --xattrs --acls --one-file-system -C /mnt/lfs -cf /root/backup/lfs-ch09-done.tar . && echo "=== OK: 保存 ==="
```

## 考えてみること

- `systemctl` や `localectl` が chroot の中で使えないのはなぜか
- 設定ファイルは `/etc` と `/usr/lib` の両方にある。同じ名前のものがあると、どちらが使われるか
