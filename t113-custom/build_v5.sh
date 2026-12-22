#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay
mkdir -p "$O/etc/init.d" "$O/etc/network" "$O/etc"
cp "$SRC/etc/init.d/S01diag" "$SRC/etc/init.d/S02gpio-blink" "$SRC/etc/init.d/S03led-pins" \
   "$SRC/etc/init.d/S33wifi-ap" "$SRC/etc/init.d/S35aic8800" "$SRC/etc/init.d/S45wireless-selftest" \
   "$SRC/etc/init.d/S50usb-gadget" "$SRC/etc/init.d/S55wifi-ap" \
   "$SRC/etc/init.d/S99diag" "$O/etc/init.d/"
chmod 755 "$O"/etc/init.d/S01diag "$O"/etc/init.d/S02gpio-blink "$O"/etc/init.d/S03led-pins \
          "$O"/etc/init.d/S33wifi-ap "$O"/etc/init.d/S35aic8800 "$O"/etc/init.d/S45wireless-selftest \
          "$O"/etc/init.d/S50usb-gadget "$O"/etc/init.d/S55wifi-ap \
          "$O"/etc/init.d/S99diag
cp "$SRC/etc/inittab" "$O/etc/inittab"
cp "$SRC/etc/network/interfaces" "$O/etc/network/interfaces"

echo "=== overlay files ==="
ls -la "$O"/etc/init.d/

cd "$S"
./build.sh > /home/hxk/project/T113/logs/build10.log 2>&1
echo "BUILD_RC=$?"
tail -n 4 /home/hxk/project/T113/logs/build10.log

T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== target check ==="
ls -la "$T/etc/init.d/" | grep -E 'S02gpio|S03led|S33wifi|S35aic|S45wire|S50usb|S55wifi'
echo "--- S50 acm present:"; grep -c 'functions/acm.usb0' "$T/etc/init.d/S50usb-gadget"
echo "--- S33 present:"; grep -c 'T113i-Diag' "$T/etc/init.d/S33wifi-ap"
echo "--- S55 noop:"; cat "$T/etc/init.d/S55wifi-ap"
