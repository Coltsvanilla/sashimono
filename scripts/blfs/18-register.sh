#!/bin/bash
# 段階4の10: ビルドのときに記録した「ソフトごとの、入れたファイル」から、pacman の記録を作る。
# 起動した LFS でも、chroot の中でも実行できる。ビルドの最後(ほかの BLFS が全部終わったあと)に実行する。
# 仕組みは docs/stage4-pacman.md(第 2 段階)。記録は /var/lib/sashimono/track/ にある。
source "$(dirname "$(readlink -f "$0")")/lib.sh"

HERE=$(dirname "$(readlink -f "$0")")
for d in "$HERE/../../config" /sources/config "$HERE/config"; do
  [ -f "$d/pacman/sashimono-register.py" ] && CONF=$(readlink -f "$d") && break
done
[ -n "$CONF" ] || { echo "=== NG: config/pacman not found ==="; exit 1; }
command -v pacman > /dev/null || { echo "=== NG: pacman is missing (run 17-pacman.sh first) ==="; exit 1; }
if [ ! -d /var/lib/sashimono/track ]; then
  if [ "$(pacman -Q | wc -l)" -gt 50 ]; then echo "--- skip: already registered ($(pacman -Q | wc -l) packages)"; exit 0; fi
  echo "=== NG: no build records (/var/lib/sashimono/track); this tree was built without tracking ==="; exit 1
fi

BASEVER=$(. "$CONF/distro.conf"; echo "${DISTRO_VERSION:-0}")
# 記録の元(ファイルの一覧)は、報告のそばに移す(システムの中には残さない)。
# あとからソフトを足したときも、前の記録と合わせて、登録を初めからやり直す(連番は、前の続き)
mkdir -p /sources/blfs/logs/track
ls /var/lib/sashimono/track/*.list > /dev/null 2>&1 && cp /var/lib/sashimono/track/*.list /sources/blfs/logs/track/
python3 "$CONF/pacman/sashimono-register.py" --track /sources/blfs/logs/track --shared "$CONF/pacman/shared-files.txt" --base-version "$BASEVER"

n=$(pacman -Q | wc -l)
[ "$n" -gt 50 ] || { echo "=== NG: only $n packages registered ==="; exit 1; }
rm -rf /var/lib/sashimono/track
echo "=== ALL OK: $n packages registered with pacman ==="
