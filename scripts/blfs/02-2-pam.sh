#!/bin/bash
# 段階2の2-2: ログインの仕組み(PAM)。起動した LFS で実行する: sudo bash 02-2-pam.sh
# 手順: https://www.linuxfromscratch.org/blfs/view/13.1-systemd/postlfs/linux-pam.html
#       同じ本の shadow と systemd のページ
#
# 実行前に VM のスナップショットを取る。
# sshd と sudo は PAM なしで作ってあるので、失敗しても SSH と sudo で直せる。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# --- 1. Linux-PAM と共通の設定
pkg https://github.com/linux-pam/linux-pam/releases/download/v1.7.2/Linux-PAM-1.7.2.tar.xz \
    934c26eca3fada956356a30489e86291 << 'SCRIPT'
mkdir build
cd build
meson setup .. --prefix=/usr --buildtype=release -D docdir=/usr/share/doc/Linux-PAM-1.7.2
ninja

install -v -m755 -d /etc/pam.d

cat > /etc/pam.d/system-account << "EOF"
# Begin /etc/pam.d/system-account
account   required    pam_unix.so
# End /etc/pam.d/system-account
EOF

cat > /etc/pam.d/system-auth << "EOF"
# Begin /etc/pam.d/system-auth
auth      required    pam_unix.so
# End /etc/pam.d/system-auth
EOF

cat > /etc/pam.d/system-session << "EOF"
# Begin /etc/pam.d/system-session
session   required    pam_unix.so
# End /etc/pam.d/system-session
EOF

cat > /etc/pam.d/system-password << "EOF"
# Begin /etc/pam.d/system-password
# use yescrypt hash for encryption, use shadow, and try to use any
# previously defined authentication token (chosen password) set by any
# prior module.
password  required    pam_unix.so       yescrypt shadow try_first_pass
# End /etc/pam.d/system-password
EOF

# 設定のないサービスは拒否する
cat > /etc/pam.d/other << "EOF"
# Begin /etc/pam.d/other
auth        required        pam_warn.so
auth        required        pam_deny.so
account     required        pam_warn.so
account     required        pam_deny.so
password    required        pam_warn.so
password    required        pam_deny.so
session     required        pam_warn.so
session     required        pam_deny.so
# End /etc/pam.d/other
EOF

ninja install
chmod -v 4755 /usr/sbin/unix_chkpwd
SCRIPT

# --- 2. Shadow(login、su、passwd などを PAM 対応にする)
pkg https://github.com/shadow-maint/shadow/releases/download/4.20.4/shadow-4.20.4.tar.xz \
    afcc4fb5b6ddce28ba20fc7df480670b << 'SCRIPT'
find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
sed -e 's@#ENCRYPT_METHOD DES@ENCRYPT_METHOD YESCRYPT@' \
    -e 's@/var/spool/mail@/var/mail@'                   \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                  \
    -i etc/login.defs
./configure --sysconfdir=/etc --disable-static --without-libbsd --with-{b,yes}crypt
make

# 設定を先に置く(入れ替えた直後から使えるようにするため)
cat > /etc/pam.d/login << "EOF"
# Begin /etc/pam.d/login
auth      optional    pam_faildelay.so  delay=3000000
auth      requisite   pam_nologin.so
auth      include     system-auth
account   required    pam_access.so
account   include     system-account
session   required    pam_env.so
session   required    pam_limits.so
session   include     system-session
password  include     system-password
# End /etc/pam.d/login
EOF

cat > /etc/pam.d/passwd << "EOF"
# Begin /etc/pam.d/passwd
password  include     system-password
# End /etc/pam.d/passwd
EOF

cat > /etc/pam.d/su << "EOF"
# Begin /etc/pam.d/su
auth      sufficient  pam_rootok.so
auth      include     system-auth
account   include     system-account
session   required    pam_env.so
session   include     system-session
# End /etc/pam.d/su
EOF

cat > /etc/pam.d/chpasswd << "EOF"
# Begin /etc/pam.d/chpasswd
auth      sufficient  pam_rootok.so
auth      include     system-auth
account   include     system-account
password  include     system-password
# End /etc/pam.d/chpasswd
EOF
sed -e s/chpasswd/newusers/ /etc/pam.d/chpasswd > /etc/pam.d/newusers

cat > /etc/pam.d/chage << "EOF"
# Begin /etc/pam.d/chage
auth      sufficient  pam_rootok.so
auth      include     system-auth
account   include     system-account
# End /etc/pam.d/chage
EOF

for PROGRAM in chfn chgpasswd chsh groupadd groupdel \
               groupmems groupmod useradd userdel usermod; do
    install -v -m644 /etc/pam.d/chage /etc/pam.d/${PROGRAM}
    sed -i "s/chage/$PROGRAM/" /etc/pam.d/${PROGRAM}
done

make exec_prefix=/usr pamddir= install
make -C man install-man

# PAM が受け持つ項目を login.defs で無効にする
install -v -m644 /etc/login.defs /etc/login.defs.orig
for FUNCTION in FAIL_DELAY FAILLOG_ENAB LASTLOG_ENAB MAIL_CHECK_ENAB \
                OBSCURE_CHECKS_ENAB PORTTIME_CHECKS_ENAB QUOTAS_ENAB \
                CONSOLE MOTD_FILE FTMP_FILE NOLOGINS_FILE ENV_HZ PASS_MIN_LEN \
                SU_WHEEL_ONLY PASS_CHANGE_TRIES PASS_ALWAYS_WARN CHFN_AUTH \
                ENCRYPT_METHOD ENVIRON_FILE; do
    sed -i "s/^${FUNCTION}/# &/" /etc/login.defs
done

if [ -f /etc/login.access ]; then mv -v /etc/login.access{,.NOUSE}; fi
if [ -f /etc/limits ]; then mv -v /etc/limits{,.NOUSE}; fi
SCRIPT

# --- 3. systemd(ログインした利用者を logind が管理できるようにする)
pkg https://github.com/systemd/systemd/archive/v261.2/systemd-261.2.tar.gz \
    e3f04ccc83a28ec5e80c5432bb8329f5 << 'SCRIPT'
rm -fv /usr/lib/systemd/system/systemd-update-utmp-runlevel.service
sed -i -e 's/GROUP="render"/GROUP="video"/' \
       -e 's/GROUP="sgx", //' rules.d/50-udev-default.rules.in
mkdir build
cd build
meson setup ..                 \
      --prefix=/usr            \
      --buildtype=release      \
      -D default-dnssec=no     \
      -D firstboot=false       \
      -D install-tests=false   \
      -D ldconfig=false        \
      -D man=auto              \
      -D sysusers=false        \
      -D rpmmacrosdir=no       \
      -D homed=disabled        \
      -D mode=release          \
      -D pam=enabled           \
      -D pamconfdir=/etc/pam.d \
      -D dev-kvm-mode=0660     \
      -D nobody-group=nogroup  \
      -D sysupdate=disabled    \
      -D ukify=disabled        \
      -D docdir=/usr/share/doc/systemd-261.2
ninja
ninja install

grep -q 'pam_systemd' /etc/pam.d/system-session ||
cat >> /etc/pam.d/system-session << "EOF"
# Begin Systemd addition
session  required    pam_loginuid.so
session  optional    pam_systemd.so
# End Systemd addition
EOF

cat > /etc/pam.d/systemd-user << "EOF"
# Begin /etc/pam.d/systemd-user
account  required    pam_access.so
account  include     system-account
session  required    pam_env.so
session  required    pam_limits.so
session  required    pam_loginuid.so
session  optional    pam_keyinit.so force revoke
session  optional    pam_systemd.so
auth     required    pam_deny.so
password required    pam_deny.so
# End /etc/pam.d/systemd-user
EOF
systemctl daemon-reexec
SCRIPT

# できたものを確認する
for f in /usr/lib/security/pam_unix.so /usr/lib/security/pam_systemd.so /etc/pam.d/system-session; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
ldd /usr/bin/su | grep -q libpam    || { echo "=== NG: su does not use PAM ==="; exit 1; }
ldd /usr/bin/login | grep -q libpam || { echo "=== NG: login does not use PAM ==="; exit 1; }

echo
echo "=== ALL OK: PAM ==="
echo "Keep this session open. Run 'su -' to test the root password, then reboot."
