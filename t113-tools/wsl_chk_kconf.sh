#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
for c in "$S/kernel/linux-5.4/.config" "$S/out/t113_i/kernel/build/.config"; do
  echo "===== $c ====="; ls -la "$c" 2>&1
  if [ -f "$c" ]; then
    grep -E "CONFIG_MMC|CONFIG_SUNXI_MMC|CONFIG_VFAT|CONFIG_FAT_|CONFIG_EXFAT|CONFIG_DEVTMPFS|CONFIG_BLK_DEV_INITRD|CONFIG_MSDOS" "$c"
  fi
done
echo "===== target busybox applets ====="
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la "$T/bin/busybox" "$T/bin/mount" "$T/bin/sh" "$T/usr/bin/cut" "$T/bin/grep" "$T/bin/dmesg" "$T/bin/sync" "$T/bin/lsmod" 2>&1
"$T/bin/busybox" --list 2>/dev/null | grep -xE 'timeout|mount|grep|cp|sync|sleep|blockdev|cut|dmesg|lsmod|mkdir|cat' | tr '\n' ' '; echo
echo "===== check rootfs.tar has S01diag v8 ====="
tar -xOf "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/rootfs.tar" ./etc/init.d/S01diag 2>/dev/null | head -3
echo "===== packed rootfs ubifs/fex timestamps ====="
ls -la "$S/out/t113_i/dshanpi_mcorew/pack_out/" 2>/dev/null | head -30
