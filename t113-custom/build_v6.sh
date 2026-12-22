#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay
FILES="S01diag S02gpio-blink S03led-pins S33wifi-ap S35aic8800 S45wireless-selftest S50usb-gadget S55wifi-ap S99diag"

# shell syntax check
for f in $FILES; do
  sh -n "$SRC/etc/init.d/$f" || { echo "SYNTAX FAIL: $f"; exit 1; }
done
echo "syntax OK"

mkdir -p "$O/etc/init.d" "$O/etc/network" "$O/etc"
for f in $FILES; do
  cp "$SRC/etc/init.d/$f" "$O/etc/init.d/$f"
  chmod 755 "$O/etc/init.d/$f"
done
cp "$SRC/etc/inittab" "$O/etc/inittab"
cp "$SRC/etc/network/interfaces" "$O/etc/network/interfaces"

cd "$S"
./build.sh > /home/hxk/project/T113/logs/build11.log 2>&1 || { tail -n 40 /home/hxk/project/T113/logs/build11.log; exit 1; }
echo "BUILD_OK"
tail -n 4 /home/hxk/project/T113/logs/build11.log

T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== target md5 vs overlay ==="
for f in S02gpio-blink S33wifi-ap S50usb-gadget; do
  md5sum "$T/etc/init.d/$f" "$SRC/etc/init.d/$f" | awk '{print $1}' | uniq -c
done
