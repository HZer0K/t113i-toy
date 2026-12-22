#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== init.d list ==="
ls -la $T/etc/init.d/
echo "=== S35aic8800 ==="
cat $T/etc/init.d/S35aic8800 2>/dev/null | head -60
echo "=== S45wireless-selftest ==="
cat $T/etc/init.d/S45wireless-selftest 2>/dev/null | head -80
echo "=== hotspot script? ==="
ls $T/usr/bin/ | grep -i -E "hotspot|wifi|wlan|aic" 
echo "=== hotspot content ==="
cat $T/usr/bin/t113-hotspot 2>/dev/null | head -80
