#!/bin/bash
# Build ARM fbcast for T113i (Linaro GCC 7.3 / buildroot sysroot)
set -e
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
HOST=$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host
SYS=$HOST/arm-buildroot-linux-gnueabi/sysroot
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/r6cast
OUT=$SRC/fbcast
"$HOST/bin/arm-linux-gnueabi-gcc" \
  "$SRC/fbcast.c" -o "$OUT" \
  -O2 -Wall -Wextra \
  -I"$SYS/usr/include" -L"$SYS/usr/lib" \
  -ljpeg \
  -Wl,-rpath,/usr/lib
ls -la "$OUT"
"$HOST/bin/arm-linux-gnueabi-readelf" -d "$OUT" 2>/dev/null | grep -E "NEEDED|RPATH|RUNPATH" || true
file "$OUT" 2>/dev/null || true
echo BUILD_OK
