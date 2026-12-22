#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== t113-hotspot"
cat "$T/usr/bin/t113-hotspot"
echo "=== t113-wireless-selftest"
cat "$T/usr/bin/t113-wireless-selftest"
echo "=== hostapd conf files"
find "$T/etc" -iname "*hostapd*" -o -iname "*dnsmasq*" | head -20
