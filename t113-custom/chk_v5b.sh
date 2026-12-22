#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "--- target init.d ---"
ls -la "$T/etc/init.d/" | grep -E 'S01|S02|S03|S33|S35|S45|S50|S55|S99'
echo "--- md5 target vs overlay ---"
for f in S02gpio-blink S33wifi-ap S50usb-gadget S03led-pins; do
  md5sum "$T/etc/init.d/$f" "/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d/$f"
done
echo "--- rootfs.ubifs ---"
find "$S/out" -name 'rootfs.ubifs' -exec ls -la {} \;
echo "--- build10 tail ---"
tail -n 15 /home/hxk/project/T113/logs/build10.log 2>/dev/null
echo "--- DTS leds ---"
grep -rn -A3 'gpio-leds\|heartbeat\|LED26\|led26\|PB0\|PB1\|PB6\|PB7' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/" 2>/dev/null | head -n 60
