#!/bin/bash
D=/home/hxk/project/T113/t113-sdk-diff/overlay/buildroot/buildroot-201902/board/m238hvn03-lvds/rootfs-overlay
echo "=== overlay tree ==="
find $D -maxdepth 4 | head -60
echo
echo "=== m238-adb ==="
cat $D/usr/bin/m238-adb 2>/dev/null
echo
echo "=== any init scripts in overlay ==="
ls -la $D/etc/init.d/ 2>/dev/null
for f in $D/etc/init.d/*; do echo "---- $f"; head -60 "$f"; done 2>/dev/null | head -150
