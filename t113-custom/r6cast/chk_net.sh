#!/bin/bash
R=/home/hxk/project/T113/r6root_fixed
echo "=== S40network ==="
cat "$R/etc/init.d/S40network"
echo "=== S41dhcpcd ==="
cat "$R/etc/init.d/S41dhcpcd"
echo "=== interfaces ==="
cat "$R/etc/network/interfaces" 2>/dev/null
echo "=== dhcpcd.conf head ==="
head -30 "$R/etc/dhcpcd.conf" 2>/dev/null
echo "=== eth refs ==="
ls "$R/etc/init.d/" | grep -i -E "net|dhcp"
grep -rn "eth0" "$R/etc/network" "$R/etc/init.d/S40network" "$R/etc/init.d/S41dhcpcd" 2>/dev/null | head
