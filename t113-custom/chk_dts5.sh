#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
F=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
sed -n '1770,1840p' "$F"
echo "=== rcS order check (target) ==="
echo "=== target S33 head ==="
head -n 12 "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/etc/init.d/S33wifi-ap" | cat -A | head -n 14
echo "=== target S50 head ==="
head -n 12 "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/etc/init.d/S50usb-gadget" | cat -A | head -n 14
