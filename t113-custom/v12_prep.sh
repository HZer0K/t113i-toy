#!/bin/bash
# v12 prep: restore default console, drop all previous custom scripts from SDK/target
set -e
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
ENV="$SDK/device/config/chips/t113_i/configs/dshanpi_mcorew/buildroot/env.cfg"
if [ -f "$ENV.v10bak" ]; then
  cp -f "$ENV.v10bak" "$ENV"
else
  sed -i 's|^console=ttyS0,115200 console=ttyS2,115200$|console=ttyS0,115200|' "$ENV"
fi
grep -n '^console=' "$ENV"

OLD="S01diag S02gpio-blink S03led-pins S33wifi-ap S35aic8800 S45wireless-selftest S50usb-gadget S55wifi-ap S99diag S00led S00heartbeat"
for d in "$SDK/buildroot/t113_i_dshanpi_mcorew_overlay/etc/init.d" "$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/etc/init.d"; do
  for f in $OLD; do rm -f "$d/$f"; done
done
echo "--- target init.d:"
ls "$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/etc/init.d/"
echo PREP_OK
