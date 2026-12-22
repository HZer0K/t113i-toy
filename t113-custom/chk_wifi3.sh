#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== modules"
find $T/lib/modules -maxdepth 3 -name "*.ko" 2>/dev/null | head -30
echo "=== aic modules"
find $T/lib/modules -iname "*aic*" 2>/dev/null | head -20
echo "=== kernel release"
ls $T/lib/modules 2>/dev/null
grep -m1 "Linux/x86" /dev/null 2>/dev/null
echo "=== aic firmware test script"
ls -la $T/usr/bin/t113-wireless-selftest $T/usr/bin/t113-hotspot 2>&1
echo "=== interfaces"
cat $T/etc/network/interfaces 2>/dev/null
echo "=== rcS"
cat $T/etc/init.d/rcS
