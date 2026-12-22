#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
D=$S/device/config/chips/t113_i/configs/dshanpi_mcorew
grep -rn 'default-trigger\|gpio-leds\|leds {' "$D" 2>/dev/null | head -n 40
echo "=== dts files ==="
ls -la "$D" "$D/linux-5.4" 2>/dev/null | head -n 60
echo "=== rootfs mount opts in inittab/fstab ==="
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
cat "$T/etc/inittab" 2>/dev/null
cat "$T/etc/fstab" 2>/dev/null
ls "$T/etc/init.d/" | head -n 40
echo "=== rcS ==="
cat "$T/etc/init.d/rcS" 2>/dev/null | head -n 40
