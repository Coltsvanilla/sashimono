#!/bin/bash
# Wi-Fi: 無線 LAN の機器のファームウェア、電波の規則のデータベース、wpa_supplicant を入れる。
# NetworkManager(06-1-network.sh)は、wpa_supplicant を D-Bus で呼んで Wi-Fi につなぐ。
# 起動した LFS でも、chroot の中でも実行できる: sudo bash 22-wifi.sh (先に 06-1-network)
# 手順: BLFS 13.1-systemd の wpa_supplicant と「About Firmware」のページ。
#       カーネルの無線 LAN のドライバーは config/config-7.3.8 に入れてある(モジュール。docs/stage5-wifi.md)
#
# 本と違うところ:
# - ファームウェア(linux-firmware)は全部ではなく、無線 LAN の機器のぶんだけ入れる
#   (Intel、Qualcomm Atheros、Realtek、MediaTek、Broadcom/Cypress)。zstd で縮めて入れる
#   (カーネルは CONFIG_FW_LOADER_COMPRESS_ZSTD で、そのまま読める)。
#   ファームウェアは、配布してよいが中身は公開されていないもの(ファイルごとのライセンスは WHENCE と LICENSES/)
# - 電波の規則のデータベース(wireless-regdb の regulatory.db)を入れる(本にはない)
# - wpa_supplicant で、アクセスポイントになる働き(CONFIG_AP)も有効にする(NetworkManager のホットスポットに使う。本にはない)
source "$(dirname "$(readlink -f "$0")")/lib.sh"

# --- ファームウェア(無線 LAN のぶん)。sha256 は kernel.org の sha256sums.asc と一致することを確かめた
pkg https://cdn.kernel.org/pub/linux/kernel/firmware/linux-firmware-20261124.tar.xz 94e278a02de00a43dbd35e5c23fc802f << 'EOF'
rm -rf ../fw-all
./copy-firmware.sh --zstd ../fw-all > /dev/null
cd ../fw-all
install -dm755 /usr/lib/firmware
for p in iwlwifi-* intel/iwlwifi ath9k_htc htc_7010.fw* htc_9271.fw* ath10k ath11k ath12k rtw88 rtw89 rtlwifi \
         mediatek/WIFI_* mediatek/mt7* mediatek/BT_RAM_CODE_MT79* mt7601u.bin* brcm cypress; do
  [ -e "$p" ] || [ -L "$p" ] || continue
  cp -a --parents "$p" /usr/lib/firmware/
done
cd -
install -dm755 /usr/share/licenses/linux-firmware
cp -a WHENCE LICENSE LICENSES /usr/share/licenses/linux-firmware/
rm -rf ../fw-all
EOF
# 行き先のないリンクがないこと(無線 LAN のぶんだけ写したので、外を指すリンクが残っていないか)
dangling=$(find /usr/lib/firmware -xtype l | head -n 5)
[ -z "$dangling" ] || { echo "$dangling"; echo "=== NG: dangling firmware links ==="; exit 1; }

# --- 電波の規則のデータベース(国ごとに使ってよい周波数と出力)
pkg https://cdn.kernel.org/pub/software/network/wireless-regdb/wireless-regdb-2026.09.03.tar.xz 953b6a545787190ee025f278b6f2fa62 << 'EOF'
install -m644 regulatory.db regulatory.db.p7s /usr/lib/firmware/
install -Dm644 LICENSE /usr/share/licenses/wireless-regdb/LICENSE
EOF

# --- libnl(本のとおり。wpa_supplicant が、カーネルの無線 LAN の部分と話すのに使う)
pkg https://github.com/thom311/libnl/releases/download/libnl3_12_0/libnl-3.12.0.tar.gz f9112ca215807fe65eecd583d8f180cc << 'EOF'
./configure --prefix=/usr --sysconfdir=/etc --disable-static
make
make install
EOF

# --- wpa_supplicant(本のとおり。NetworkManager から使うので D-Bus を有効にする)
pkg https://w1.fi/releases/wpa_supplicant-2.12.2.tar.gz 4c5bf0f27894f9c122afa6cb0aa76d82 << 'EOF'
cat > wpa_supplicant/.config << "CONF"
CONFIG_BACKEND=file
CONFIG_CTRL_IFACE=y
CONFIG_DEBUG_FILE=y
CONFIG_DEBUG_SYSLOG=y
CONFIG_DEBUG_SYSLOG_FACILITY=LOG_DAEMON
CONFIG_DRIVER_NL80211=y
CONFIG_DRIVER_WEXT=y
CONFIG_DRIVER_WIRED=y
CONFIG_EAP_GTC=y
CONFIG_EAP_LEAP=y
CONFIG_EAP_MD5=y
CONFIG_EAP_MSCHAPV2=y
CONFIG_EAP_OTP=y
CONFIG_EAP_PEAP=y
CONFIG_EAP_TLS=y
CONFIG_EAP_TTLS=y
CONFIG_IEEE8021X_EAPOL=y
CONFIG_IPV6=y
CONFIG_LIBNL32=y
CONFIG_PEERKEY=y
CONFIG_PKCS12=y
CONFIG_READLINE=y
CONFIG_SMARTCARD=y
CONFIG_WPS=y
CFLAGS += -I/usr/include/libnl3
CONFIG_CTRL_IFACE_DBUS=y
CONFIG_CTRL_IFACE_DBUS_NEW=y
CONFIG_CTRL_IFACE_DBUS_INTRO=y
CONFIG_AP=y
CONF
cd wpa_supplicant
make BINDIR=/usr/sbin LIBDIR=/usr/lib
install -v -m755 wpa_{cli,passphrase,supplicant} /usr/sbin/
install -v -m644 doc/docbook/wpa_supplicant.conf.5 /usr/share/man/man5/
install -v -m644 doc/docbook/wpa_{cli,passphrase,supplicant}.8 /usr/share/man/man8/
install -v -m644 systemd/*.service /usr/lib/systemd/system/
install -v -m644 dbus/fi.w1.wpa_supplicant1.service /usr/share/dbus-1/system-services/
install -v -d -m755 /etc/dbus-1/system.d
install -v -m644 dbus/dbus-wpa_supplicant.conf /etc/dbus-1/system.d/wpa_supplicant.conf
install -v -Dm644 ../COPYING /usr/share/licenses/wpa_supplicant/COPYING
EOF

for f in /usr/sbin/wpa_supplicant /usr/share/dbus-1/system-services/fi.w1.wpa_supplicant1.service \
         /etc/dbus-1/system.d/wpa_supplicant.conf /usr/lib/firmware/regulatory.db /usr/lib/firmware/regulatory.db.p7s; do
  [ -e "$f" ] || { echo "=== NG: missing $f ==="; exit 1; }
done
for d in rtw89 ath11k brcm; do [ -d /usr/lib/firmware/$d ] || { echo "=== NG: missing firmware $d ==="; exit 1; }; done
ls /usr/lib/firmware/iwlwifi-* /usr/lib/firmware/intel/iwlwifi/* > /dev/null 2>&1 || { echo "=== NG: missing Intel Wi-Fi firmware ==="; exit 1; }
echo "=== ALL OK: Wi-Fi (firmware $(du -sh /usr/lib/firmware | cut -f1), regulatory.db, wpa_supplicant $(wpa_supplicant -v 2> /dev/null | grep -o "v[0-9][0-9.]*" | head -n 1)) ==="
