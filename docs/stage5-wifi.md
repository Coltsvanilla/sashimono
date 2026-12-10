# 段階5の4: インストールしてすぐ Wi-Fi を使えるようにする

これまでの Sashimono は有線 LAN だけを使えた。ノートパソコンでも、インストールしてすぐ無線 LAN につなげるようにする。
NetworkManager(`06-1-network.sh`)は、初めから Wi-Fi を使える形で作ってある。足りないのは次の 5 つ。

| 足りないもの | 足した場所 |
| --- | --- |
| カーネルの無線 LAN のドライバー | `config/config-7.1.8`(確認は `scripts/lfs/09-kernel.sh`) |
| 機器のファームウェア | `scripts/blfs/22-wifi.sh`(linux-firmware の無線 LAN の分) |
| 電波の規則のデータベース | `scripts/blfs/22-wifi.sh`(wireless-regdb) |
| libnl(wpa_supplicant がカーネルと話すのに使う) | `scripts/blfs/22-wifi.sh` |
| wpa_supplicant(暗号化と認証) | `scripts/blfs/22-wifi.sh` |

`22-wifi.sh` は、`11-blfs.sh` の一覧で `21-mozc` の後ろに入れてあるので、通しのビルドで一緒に作られる。

## カーネル

`cfg80211` と `mac80211`(無線 LAN の共通部分)は組み込みにした。機器ごとのドライバーはモジュールで、機器があるときだけ読み込まれる。

`/sources/linux-7.1.8` で、それまでの `config/config-7.1.8` に次を足して、`make olddefconfig` を通した。

```bash
for o in IWLWIFI IWLDVM IWLMVM IWLMLD ATH9K ATH9K_HTC ATH10K ATH10K_PCI ATH10K_USB ATH11K ATH11K_PCI ATH12K \
         RTW88 RTW88_8822BE RTW88_8822CE RTW88_8821CE RTW88_8723DE RTW88_8822BU RTW88_8822CU RTW88_8821CU \
         RTW89 RTW89_8852AE RTW89_8852BE RTW89_8852CE RTW89_8851BE RTW89_8922AE \
         RTL8XXXU RTL8192CE RTL8192SE RTL8723AE RTL8723BE RTL8188EE RTL8821AE \
         MT7921E MT7921U MT7925E MT7925U MT7601U BRCMFMAC BRCMSMAC \
         MAC80211_HWSIM CRYPTO_CMAC; do
  scripts/config --module $o
done
for o in WLAN_VENDOR_INTEL WLAN_VENDOR_ATH WLAN_VENDOR_REALTEK WLAN_VENDOR_MEDIATEK WLAN_VENDOR_BROADCOM \
         RTL_CARDS FW_LOADER_COMPRESS FW_LOADER_COMPRESS_ZSTD ATH9K_PCI BRCMFMAC_PCIE BRCMFMAC_SDIO BRCMFMAC_USB; do
  scripts/config --enable $o
done
make olddefconfig
```

| メーカー | ドライバー | 主な機器 |
| --- | --- | --- |
| Intel | `iwlwifi`(`iwldvm`、`iwlmvm`、`iwlmld`) | ノートパソコンで一番多い。Wi-Fi 4 から Wi-Fi 7 まで |
| Qualcomm Atheros | `ath9k`、`ath9k_htc`、`ath10k`、`ath11k`、`ath12k` | 古いものから Wi-Fi 7 まで |
| Realtek | `rtw88`、`rtw89`、`rtl8xxxu`、`rtlwifi` の各機種 | 安いノートパソコンと USB の子機 |
| MediaTek | `mt7921e/u`(MT7921、MT7922)、`mt7925e/u`、`mt7601u` | AMD のノートパソコンに多い |
| Broadcom | `brcmfmac`、`brcmsmac` | 古いノートパソコン |
| (試験用) | `mac80211_hwsim` | 本物の機器なしで Wi-Fi を試す(VirtualBox には Wi-Fi がない) |

ファームウェアは zstd で縮めて入れるので、カーネルがそれを読めるように `FW_LOADER_COMPRESS_ZSTD` を入れた。
電波の規則のデータベースの署名は、カーネルに組み込みの鍵で確かめる(`CFG80211_USE_KERNEL_REGDB_KEYS`、もとから有効)。

## ファームウェア

- ソース: `linux-firmware-20261124.tar.xz`(kernel.org)。SHA-256 は kernel.org の `sha256sums.asc` と一致することを確かめた
- 配布元の `copy-firmware.sh --zstd` で全部を縮めて写し、そこから無線 LAN の分だけ(`iwlwifi-*`、`intel/iwlwifi`、`ath9k_htc`、`ath10k`、`ath11k`、`ath12k`、`rtw88`、`rtw89`、`rtlwifi`、`mediatek/` の Wi-Fi の分、`mt7601u.bin`、`brcm`、`cypress`)を `/usr/lib/firmware` に入れる
- 全部を入れると 1 GB を超えるので、無線 LAN の分だけにした。画面(GPU)のファームウェアと、Bluetooth のファームウェア(MediaTek の Wi-Fi と一体になった機器の分のほか)は入れていない
- 写したあとで、行き先のないリンクがないことを確かめる

## libnl と wpa_supplicant

BLFS の libnl 3.12.0 と wpa_supplicant 2.12 のページのとおり。NetworkManager から使うので、D-Bus の 3 つの選択肢(`CONFIG_CTRL_IFACE_DBUS*`)を有効にして、D-Bus のサービスのファイルと設定を入れた。
本と違って、アクセスポイントになる働き(`CONFIG_AP=y`)も有効にした。NetworkManager で、パソコンを Wi-Fi の親機(ホットスポット)にするのに使う。
systemd のサービスは有効にしない(NetworkManager が D-Bus で起動する)。

## Wi-Fi のつなぎ方

画面の右上のネットワークのアイコン(nm-applet)を押すと、近くの Wi-Fi が並ぶ。選んでパスワードを入れるとつながる。
端末なら次のとおり。

```bash
nmcli dev wifi list
nmcli --ask dev wifi connect "Wi-Fi の名前"
```

`--ask` を付けると、パスワードを画面で聞かれる(コマンドに書くと、履歴に残る)。

## ライセンス

- linux-firmware: 配布してよいが、中身(ソース)は公開されていないバイナリ。自由なソフトウェアではない。ファイルごとに条件が違い、`/usr/share/licenses/linux-firmware/` の `WHENCE` と `LICENSES/` に書いてある
- wireless-regdb: ISC
- libnl: LGPL-2.1-only
- wpa_supplicant: BSD-3-Clause

`tools/license-scan.sh` には、linux-firmware と libnl と wpa_supplicant を手で書いた。

## 確認した結果(2026-12-10)

カーネル、ステージ 11、ISO を作り直した(パッケージは 321 個に署名)。ISO は 1.86 GB から 2.61 GB に増えた。ファームウェア(約 236 MB)のほかに、initramfs がファームウェアを丸ごと写して 267 MB になり、それがシステムの中と ISO の起動用の場所の 2 か所に入ったため。initramfs は、入れたモジュールが求めるファームウェアだけを写すように直した(`config/initramfs/mkinitramfs`。[publish-plan.md](publish-plan.md) の「ISO の大きさ」)。

VirtualBox には Wi-Fi がないので、ディスクのない VM(`soia-laptop-test`)のライブで、試験用のドライバー `mac80211_hwsim` で 2 つの Wi-Fi の機器を作り、片方を親機、片方を子機にして試した。
dnsmasq を入れていないので、アドレスは手で決めた(本物の Wi-Fi では、親機が DHCP でアドレスをくれる)。

```bash
sudo modprobe mac80211_hwsim radios=2
nmcli con add type wifi ifname wlan0 con-name hs ssid SOIA-TEST 802-11-wireless.mode ap 802-11-wireless.band bg \
      ipv4.method manual ipv4.addresses 10.42.0.1/24 ipv6.method disabled wifi-sec.key-mgmt wpa-psk wifi-sec.psk (試験用のパスワード)
nmcli con up hs
nmcli dev wifi list ifname wlan1
nmcli con add type wifi ifname wlan1 con-name cl ssid SOIA-TEST ipv4.method manual ipv4.addresses 10.42.0.2/24 \
      ipv6.method disabled wifi-sec.key-mgmt wpa-psk wifi-sec.psk (試験用のパスワード)
nmcli con up cl
```

| 確認すること | 結果 |
| --- | --- |
| `modprobe mac80211_hwsim radios=2` のあとの `nmcli dev` | `wlan0` と `wlan1` が `wifi`、「切断済み」(NetworkManager が Wi-Fi の機器として扱う) |
| wlan0 を親機にする | 「接続が正常にアクティベートされました」 |
| `nmcli dev wifi list ifname wlan1` | `SOIA-TEST`、2.4 GHz、6 チャンネル、WPA1 WPA2 が見える |
| wlan1 からパスワードでつなぐ | `wlan1` が「接続済み」、一覧の `SOIA-TEST` に `*` が付く |
| `pgrep -a wpa_supplicant` | `/usr/sbin/wpa_supplicant -u`(NetworkManager が D-Bus で起動した) |
| `dmesg` | 電波の規則のデータベースの鍵を読み込み、読み込みの失敗はない |

確かめていないこと:

- 本物の Wi-Fi の機器(ドライバーとファームウェアの読み込み)。実機で確かめる
- nm-applet の画面から Wi-Fi を選んでつなぐこと(VM の外からマウスを動かせないため。nm-applet も同じ NetworkManager を使う)

気づいたこと:

- wpa_supplicant は libnl がないと作れない(BLFS では必須の依存)。初めは入れ忘れていた
- linux-firmware のこの版では、ライセンスの文面が `LICENSES/` の中にある。初めは一番上の `LICENCE.*` を写そうとして、`WHENCE` しか入っていなかった
