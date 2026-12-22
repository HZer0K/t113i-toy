#!/bin/bash
R=/home/hxk/project/T113/r6root
echo "--- hotspot key/ssid lines ---"
grep -n -E "key|passphrase|ssid|wpa" "$R/usr/bin/t113-hotspot" | head -40
echo "--- head ---"
sed -n 1,70p "$R/usr/bin/t113-hotspot"
echo "--- S45fbcast ---"
cat "$R/etc/init.d/S45fbcast"
echo "--- fbcast log? ---"
ls -la "$R/usr/bin/fbcast" "$R/usr/lib/libjpeg.so.8.2.2" "$R/usr/lib/libjpeg.so.8"
echo "--- hotspot callers ---"
grep -rln "t113-hotspot" "$R/etc" "$R/usr" 2>/dev/null | head -20
