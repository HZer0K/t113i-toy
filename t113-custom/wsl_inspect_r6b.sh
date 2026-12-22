#!/bin/bash
R=/home/hxk/project/T113/r6root
echo "=== S99 tail ==="; tail -20 "$R/etc/init.d/S99m238lvds"
echo "=== hotspot key lines ==="; grep -n "key=\|ssid=\|ipaddr=" "$R/usr/bin/t113-hotspot"
echo "=== usr/bin ==="; ls "$R/usr/bin" | head -80
echo "=== jpeg headers/libs in SDK sysroot ==="
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
HOST=$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host
ls -la "$HOST/bin/arm-linux-gnueabi-gcc" 2>/dev/null
find "$HOST" -name "jpeglib.h" 2>/dev/null | head -5
find "$HOST" -name "libjpeg.so*" 2>/dev/null | head -5
find "$HOST" -name "arm-linux-gnueabi-gcc" 2>/dev/null | head -3
echo "=== toolchain version ==="
"$HOST/bin/arm-linux-gnueabi-gcc" --version 2>&1 | head -2
echo "=== r6root libs libjpeg ==="
find "$R" -name "libjpeg*" -o -name "libz.so*" 2>/dev/null | head -8
echo "=== r6root fb related files ==="
find "$R" -name "*fb*" 2>/dev/null | head -10
