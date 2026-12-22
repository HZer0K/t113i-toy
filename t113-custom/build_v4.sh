#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay
mkdir -p "$O/etc/init.d" "$O/etc/network" "$O/etc"
cp "$SRC/etc/init.d/S01diag" "$SRC/etc/init.d/S02gpio-blink" "$SRC/etc/init.d/S03led-pins" \
   "$SRC/etc/init.d/S50usb-gadget" "$SRC/etc/init.d/S55wifi-ap" "$SRC/etc/init.d/S99diag" \
   "$O/etc/init.d/"
chmod 755 "$O"/etc/init.d/S01diag "$O"/etc/init.d/S02gpio-blink "$O"/etc/init.d/S03led-pins \
          "$O"/etc/init.d/S50usb-gadget "$O"/etc/init.d/S55wifi-ap "$O"/etc/init.d/S99diag
cp "$SRC/etc/inittab" "$O/etc/inittab"
cp "$SRC/etc/network/interfaces" "$O/etc/network/interfaces"

# revert ttyS2 console (UART2 pins are used as LED GPIOs; keep boot console on ttyS0 only)
sed -i 's/^console=ttyS0,115200 ttyS2,115200/console=ttyS0,115200/' \
  "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/env.cfg" \
  "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/buildroot/env.cfg"

echo "=== overlay files ==="
ls -la "$O"/etc/init.d/ "$O"/etc/inittab
grep -n '^console=' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/buildroot/env.cfg"

cd "$S"
./build.sh > /home/hxk/project/T113/logs/build9.log 2>&1
echo "BUILD_RC=$?"
tail -n 4 /home/hxk/project/T113/logs/build9.log

T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== target check ==="
ls -la "$T/etc/init.d/" | grep -E 'S03led|S50usb|S55wifi'
grep -c 'wifi-ap' "$T/etc/init.d/S55wifi-ap"
grep -c 'ttyS2' "$T/etc/inittab" || true
