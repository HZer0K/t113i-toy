#!/bin/bash
R=/home/hxk/project/T113/r6root
echo "=== reboot/poweroff refs in etc + usr/bin ==="
grep -rln -E "reboot|watchdog|/dev/watchdog" "$R/etc" "$R/usr/bin" 2>/dev/null | head -20
echo "=== S99m238lvds ==="
head -60 "$R/etc/init.d/S99m238lvds"
echo "=== S47 ==="
head -30 "$R/etc/init.d/S47testplus-audio"
echo "=== t113-test head ==="
file "$R/usr/bin/t113-test"; head -50 "$R/usr/bin/t113-test" 2>/dev/null
echo "=== m238-drive head ==="
file "$R/usr/bin/m238-drive"
echo "=== libjpeg orig link ==="
ls -la /home/hxk/project/T113/r6orig/usr/lib/libjpeg*
echo "=== fbcast NEEDED/GLIBC (host readelf) ==="
readelf -d "$R/usr/bin/fbcast" 2>/dev/null | grep NEEDED
readelf -V "$R/usr/bin/fbcast" 2>/dev/null | grep -o "GLIBC_[0-9.]*" | sort -u | tail -8
echo "=== t113-demo state dir / run ==="
ls -la "$R/etc/t113-demo-mode" "$R/etc/t113-test-release"
