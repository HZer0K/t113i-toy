#!/bin/bash
R=/home/hxk/project/T113/r6root_fixed
echo "=== dhcpcd.conf ==="
cat "$R/etc/dhcpcd.conf" 2>/dev/null | head -40
echo "=== network dir ==="
ls -la "$R/etc/network/" 2>/dev/null
echo "=== eth0 refs ==="
grep -rn "eth0\|usb0\|wlan0" "$R/etc/network/" "$R/etc/dhcpcd.conf" 2>/dev/null | head -20
echo "=== t113 interfaces ==="
ls "$R/etc/init.d" "$R/usr/bin" 2>/dev/null | grep -i -E "network|eth|hotspot|wifi|wpa" | head -20
