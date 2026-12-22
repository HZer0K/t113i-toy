#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== target S01diag vs src ==="
ls -la "$T/etc/init.d/S01diag" /mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/S01diag
md5sum "$T/etc/init.d/S01diag" /mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/S01diag
echo "=== target S01diag head ==="
head -5 "$T/etc/init.d/S01diag"
echo "=== rootfs images ==="
ls -la "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/" 2>/dev/null | head
echo "=== rcS ==="
sed -n '1,120p' "$T/etc/init.d/rcS"
echo "=== inittab ==="
cat "$T/etc/inittab"
echo "=== init scripts ==="
ls -la "$T/etc/init.d/"
