#!/bin/bash
# 本の 8.85(後片付け)、9章(システムの設定)、11.1(バージョン情報)。
# chroot の中の root で実行する(build-all.sh が入る)。
#
# この環境で選んだ値(docs/ch09-commands.md と同じ)
#   ホスト名 lfs / ネットワーク DHCP / キーボード jp106(日本語配列。2026-12-10 に us から変えた) / ロケール ja_JP.UTF-8 / 時計 UTC
# 本との違い
#   - 8.84 の Stripping(デバッグ情報の削除)は行わない(容量が約2GB増えるが、失敗で壊す危険がない)
#   - パスワードはここでは設定しない(12-image.sh の最後で、対話で入力する)
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

section "8.85 Cleaning up"
step ch08-cleaning-up << 'STEP_END'
rm -rf /tmp/{*,.*} 2> /dev/null || true
find /usr/lib /usr/libexec -name \*.la -delete
find /usr -depth -name $(uname -m)-lfs-linux-gnu\* | xargs rm -rf
userdel -r tester || true
STEP_END

section "9.2 Network"
step ch09-network << 'STEP_END'
mkdir -pv /etc/systemd/network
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
STEP_END

section "9.5-9.7 Console and locale"
step ch09-console-locale << 'STEP_END'
cat > /etc/vconsole.conf << "EOF"
KEYMAP=jp106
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
STEP_END

section "9.8-9.9 inputrc and shells"
step ch09-inputrc-shells << 'STEP_END'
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
STEP_END

section "9.10 Systemd (keep boot messages on screen)"
step ch09-systemd-noclear << 'STEP_END'
mkdir -pv /etc/systemd/system/getty@tty1.service.d

cat > /etc/systemd/system/getty@tty1.service.d/noclear.conf << "EOF"
[Service]
TTYVTDisallocate=no
EOF
STEP_END

section "11.1 Release information"
step ch11-release << 'STEP_END'
echo 13.1-systemd > /etc/lfs-release

cat > /etc/lsb-release << "EOF"
DISTRIB_ID="Linux From Scratch"
DISTRIB_RELEASE="13.1-systemd"
DISTRIB_CODENAME="first-boot"
DISTRIB_DESCRIPTION="Linux From Scratch"
EOF

cat > /etc/os-release << "EOF"
NAME="Linux From Scratch"
VERSION="13.1-systemd"
ID=lfs
PRETTY_NAME="Linux From Scratch 13.1-systemd"
VERSION_CODENAME="first-boot"
HOME_URL="https://www.linuxfromscratch.org/lfs/"
RELEASE_TYPE="stable"
EOF
STEP_END

echo "=== ALL OK: system configuration (chapters 9, 11) ==="
