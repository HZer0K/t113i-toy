#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "--- target init.d ---"
ls -la "$T/etc/init.d/" | grep -E 'S01diag|S02gpio|S33wifi|S50usb|S99diag'
echo "--- md5 target vs src ---"
md5sum "$T/etc/init.d/S01diag" /mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/S01diag 2>&1
echo "--- kernel configs ---"
ls -la "$S/kernel/linux-5.4/.config" "$S/out/t113_i/kernel/build/.config" 2>&1
for c in "$S/kernel/linux-5.4/.config" "$S/out/t113_i/kernel/build/.config"; do
  [ -f "$c" ] || continue
  echo "== $c"
  grep -E 'CONFIG_MMC|CONFIG_DEVTMPFS|CONFIG_EXFAT|CONFIG_VFAT|CONFIG_FAT' "$c" | head -30
done
echo "--- rootfs-ubifs.fex ---"
ls -la "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/rootfs.ubifs" "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/rootfs.cpio" 2>&1 | head
echo "--- inittab target ---"
grep -n "rcS\|getty\|sysinit" "$T/etc/inittab" | head -15
echo "--- rcS target ---"
sed -n '1,80p' "$T/etc/init.d/rcS" 2>&1
