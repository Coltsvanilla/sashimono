#!/bin/bash
# 段階2の6-3: ネットワークの管理を、systemd-networkd から NetworkManager に切り替える。
# VM の画面の端末で実行する(SSH だと途中で切れることがある): sudo bash 06-3-switch-network.sh
# 60秒以内に HTTPS でつながらなければ、自動で systemd-networkd に戻す。
set -e
[ "$(id -u)" = 0 ] || { echo "Run this with sudo"; exit 1; }
[ -x /usr/sbin/NetworkManager ] || { echo "Run 06-1-network.sh first"; exit 1; }
trap '' HUP

URL=https://www.linuxfromscratch.org/
online() { curl -fsS -o /dev/null --max-time 5 $URL 2>/dev/null; }

if systemctl is-active --quiet NetworkManager && ! systemctl is-enabled --quiet systemd-networkd; then
  echo "=== ALL OK: NetworkManager is already managing the network ==="
  exit 0
fi
online || { echo "=== NG: no network before switching; nothing changed ==="; exit 1; }

# 今有効な systemd-networkd の単位を覚えておく(戻すときに使う)
OLD=$(systemctl list-unit-files 'systemd-networkd*' --state=enabled --no-legend | awk '{print $1}')

rollback() {
  echo "Restoring systemd-networkd..."
  systemctl disable --now NetworkManager.service || true
  systemctl enable $OLD || true
  systemctl start systemd-networkd.service || true
  echo "=== NG: switch failed, systemd-networkd restored ==="
  exit 1
}

echo "Stopping systemd-networkd..."
systemctl disable $OLD
systemctl stop 'systemd-networkd*' || true
# 今のアドレスを消して、NetworkManager が自分で取り直すようにする
for dev in /sys/class/net/en*; do
  [ -e "$dev" ] && ip addr flush dev "${dev##*/}"
done

echo "Starting NetworkManager..."
systemctl enable NetworkManager.service || rollback
systemctl disable NetworkManager-wait-online.service || true
systemctl restart NetworkManager.service || rollback

for i in $(seq 12); do
  if online; then
    nmcli device status
    echo
    echo "=== ALL OK: NetworkManager is now managing the network ==="
    exit 0
  fi
  sleep 5
done
rollback
