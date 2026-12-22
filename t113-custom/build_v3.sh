#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay/etc/init.d
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay/etc/init.d
mkdir -p "$O"
cp "$SRC/S01diag" "$SRC/S02gpio-blink" "$SRC/S50usb-gadget" "$SRC/S99diag" "$O/"
chmod 755 "$O/S01diag" "$O/S02gpio-blink" "$O/S50usb-gadget" "$O/S99diag"
ls -la "$O"
cd "$S"
./build.sh > /home/hxk/project/T113/logs/build8.log 2>&1
echo "BUILD_RC=$?"
tail -n 5 /home/hxk/project/T113/logs/build8.log
