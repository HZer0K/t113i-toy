#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
P="$S/out/t113_i/dshanpi_mcorew/pack_out"
echo "=== pack_out rootfs files ==="
ls -la "$P"/rootfs* "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/"* 2>/dev/null | head -20
UB=$(ls "$P"/rootfs.ubifs 2>/dev/null | head -1)
echo "ubifs=$UB"
if [ -n "$UB" ]; then
  echo "=== strings check for v8 marker in ubifs ==="
  grep -a -c "robust background TF mount" "$UB" || true
  grep -a -o "S01diag" "$UB" | head -3
fi
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== target /etc/mtab & fstab ==="
ls -la "$T/etc/mtab" "$T/etc/fstab" 2>&1
cat "$T/etc/fstab" 2>/dev/null
echo "=== target /mnt dirs ==="
ls -la "$T/mnt" 2>&1
echo "=== S01diag sh -n ==="
sh -n "$T/etc/init.d/S01diag" && echo "syntax ok"
echo "=== target /etc/init.d/S02gpio-blink md5 vs src ==="
md5sum "$T/etc/init.d/S02gpio-blink" /mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/S02gpio-blink "$T/etc/init.d/S99diag" /mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/S99diag 2>&1
echo "=== lsmod/ls /sbin ==="
ls -la "$T/sbin/lsmod" "$T/bin/ls" "$T/usr/sbin/lsmod" 2>&1
