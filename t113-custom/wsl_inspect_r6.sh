#!/bin/bash
R=/home/hxk/project/T113/r6root
echo "=== root ==="; ls -la "$R" | head -30
echo "=== init.d ==="; ls -la "$R/etc/init.d/" | awk '{print $1, $5, $9}'
echo "=== demo/test markers ==="; ls -la "$R/etc/t113-demo-mode" "$R/etc/t113-test-mode" "$R/etc/t113-test-release" 2>/dev/null
echo "=== release ==="; cat "$R/etc/t113-test-release" 2>/dev/null
echo "=== inittab ==="; tail -20 "$R/etc/inittab" 2>/dev/null
echo "=== S98test-mode ==="; cat "$R/etc/init.d/S98test-mode" 2>/dev/null
echo "=== S99m238lvds ==="; cat "$R/etc/init.d/S99m238lvds" 2>/dev/null
echo "=== S50dropbear ==="; cat "$R/etc/init.d/S50dropbear" 2>/dev/null | head -40
echo "=== hotspot script grep ==="; grep -n "key=\|ssid=\|ipaddr=" "$R/usr/bin/t113-hotspot" 2>/dev/null
echo "=== bin usrbin interesting ==="; ls "$R/usr/bin" | head -60
echo "=== fb devices / modules ==="; ls "$R/dev" | head -20
