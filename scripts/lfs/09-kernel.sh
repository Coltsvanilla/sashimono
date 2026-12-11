#!/bin/bash
# 本の 10.3: Linux カーネルを作ってインストールする。chroot の中の root で実行する。
#
# 設定は、リポジトリの config/config-7.3.8(本の指定に、VirtualBox の機器と USER_NS と、実機用の NVMe・SD/eMMC・UAS・VMD(モジュール、initramfs が読む)と、ライブ起動用の squashfs・overlayfs・efivarfs(組み込み)と、Wi-Fi(cfg80211・mac80211 は組み込み、Intel・Atheros・Realtek・MediaTek・Broadcom のドライバと VM で試すための mac80211_hwsim はモジュール。ファームウェアは zstd で圧縮したものを読む)と、ノートパソコンの明るさや音量のキー(Toshiba・Lenovo・富士通・Panasonic・Sony・Dell・HP・ASUS・Acer・Intel のドライバ、モジュール。Toshiba のものは IIO が要る。Dell の BIOS 更新用の DELL_RBU は FW_LOADER_USER_HELPER を引き込むので外す)と、実機の GPU(AMD の amdgpu と radeon、NVIDIA の nouveau、新しい Intel の xe はモジュール。ファームウェアは 19-1-gpu-firmware.sh)と、GPU がないときの予備の描画(llvmpipe)に要る DRM_VGEM(組み込み)と、CPU の速さの標準を schedutil にする設定(2026-12-12。0.1 の USERSPACE は、acpi-cpufreq の機械で、起動したときの速さのまま固定される)を足したもの。
# docs/ch10-commands.md の A-2 と同じ内容を `make olddefconfig` まで通した結果)を使う。
# 本のように menuconfig で手作業することはしない。
#
# 設定のとき必要な別の項目が足りないと、指定は黙って消える。そのため、
# 反映されたかを確認して、足りなければ止まる(docs/ch10-commands.md の A-3)。
source "$(dirname "$(readlink -f "$0")")/lib.sh" chroot

section "10.3 Linux kernel"
step ch10-kernel-config << 'STEP_END'
cd /sources
rm -rf linux-7.3.8
tar -xf linux-7.3.8.tar.xz
cd linux-7.3.8
make mrproper
cp /sources/config/config-7.3.8 .config
make olddefconfig
bad=0
for o in PSI CGROUPS MEMCG RELOCATABLE RANDOMIZE_BASE STACKPROTECTOR_STRONG \
         INET IPV6 DEVTMPFS DEVTMPFS_MOUNT DMIID SYSFB_SIMPLEFB DRM DRM_PANIC \
         DRM_FBDEV_EMULATION DRM_SIMPLEDRM FRAMEBUFFER_CONSOLE INOTIFY_USER \
         TMPFS_POSIX_ACL X86_X2APIC PCI_MSI IRQ_REMAP USER_NS \
         SATA_AHCI BLK_DEV_SD EXT4_FS E1000 USB_OHCI_HCD USB_HID INPUT_EVDEV \
         SQUASHFS SQUASHFS_ZSTD SQUASHFS_XATTR OVERLAY_FS EFIVAR_FS BLK_DEV_SR ISO9660_FS \
         CFG80211 MAC80211 FW_LOADER_COMPRESS_ZSTD DRM_I915 DRM_VGEM CPU_FREQ_DEFAULT_GOV_SCHEDUTIL; do
  grep -qx "CONFIG_$o=y" .config || { echo "NG: $o is not y"; bad=1; }
done
for o in DRM_VMWGFX DRM_AMDGPU DRM_RADEON DRM_NOUVEAU DRM_XE SND_HDA_INTEL SND_HDA_CODEC_SIGMATEL SND_HDA_CODEC_REALTEK SND_HDA_CODEC_HDMI SND_HDA_CODEC_CONEXANT BLK_DEV_NVME MMC_BLOCK MMC_SDHCI_PCI USB_UAS VMD \
         IWLWIFI IWLMVM IWLMLD ATH9K ATH10K_PCI ATH11K_PCI ATH12K RTW88 RTW89 RTL8XXXU MT7921E MT7925E BRCMFMAC MAC80211_HWSIM \
         ACPI_TOSHIBA TOSHIBA_WMI INTEL_HID_EVENT INTEL_VBTN THINKPAD_ACPI IDEAPAD_LAPTOP FUJITSU_LAPTOP \
         PANASONIC_LAPTOP SONY_LAPTOP DELL_LAPTOP DELL_WMI HP_WMI ASUS_NB_WMI ACER_WMI; do
  grep -qx "CONFIG_$o=m" .config || { echo "NG: $o is not m"; bad=1; }
done
for o in WERROR IKHEADERS RT_GROUP_SCHED EXPERT UEVENT_HELPER FW_LOADER_USER_HELPER; do
  grep -q "^CONFIG_$o=" .config && { echo "NG: $o is enabled"; bad=1; }
done
grep -qx 'CONFIG_DRM_PANIC_SCREEN="kmsg"' .config || { echo "NG: DRM_PANIC_SCREEN"; bad=1; }
[ $bad = 0 ]
STEP_END

step ch10-kernel-build << 'STEP_END'
cd /sources/linux-7.3.8
make
make modules_install
cp -v arch/x86/boot/bzImage /boot/vmlinuz-7.3.8-lfs-13.1-systemd
cp -v System.map /boot/System.map-7.3.8
cp -v .config /boot/config-7.3.8
cp -r Documentation -T /usr/share/doc/linux-7.3.8
chown -R 0:0 .
STEP_END

echo "=== ALL OK: kernel ==="
