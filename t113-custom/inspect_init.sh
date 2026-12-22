#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
for s in S30dbus S40network S41dhcpcd S50dropbear S80dnsmasq rcS; do
  echo "===== $s"
  cat $T/etc/init.d/$s 2>/dev/null
done
echo "===== bt_init.sh ====="
cat $T/etc/bluetooth/bt_init.sh 2>/dev/null | head -40
echo "===== wireless-selftest tail ====="
sed -n '40,80p' $T/usr/bin/t113-wireless-selftest 2>/dev/null
echo "===== wpa_supplicant.conf ====="
cat $T/etc/wpa_supplicant.conf 2>/dev/null | head -20
