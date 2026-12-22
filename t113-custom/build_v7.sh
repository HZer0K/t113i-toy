#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay
FILES="S01diag S02gpio-blink S03led-pins S33wifi-ap S35aic8800 S45wireless-selftest S50usb-gadget S55wifi-ap S99diag"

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
./build.sh > /home/hxk/project/T113/logs/build12.log 2>&1 || { tail -n 40 /home/hxk/project/T113/logs/build12.log; exit 1; }
echo "BUILD_OK"
tail -n 3 /home/hxk/project/T113/logs/build12.log

T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
for f in S01diag S33wifi-ap S50usb-gadget S99diag; do
  a=$(md5sum "$T/etc/init.d/$f" | awk '{print $1}')
  b=$(md5sum "$SRC/etc/init.d/$f" | awk '{print $1}')
  echo "$f target=$a src=$b $([ "$a" = "$b" ] && echo MATCH || echo MISMATCH)"
done

cd "$S"
./build.sh pack > /home/hxk/project/T113/logs/pack11.log 2>&1
echo "PACK_RC=$?"
IMG=/mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_diag_v7.img
cp out/t113_i_linux_dshanpi_mcorew_uart0.img "$IMG"
ls -la "$IMG"
sha256sum "$IMG"
