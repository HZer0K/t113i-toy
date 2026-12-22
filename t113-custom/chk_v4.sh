#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== init.d S0*/S5*"
ls -la $T/etc/init.d/ | grep -E 'S0|S5'
echo "=== tools"
ls -la $T/usr/sbin/hostapd $T/usr/sbin/dnsmasq $T/usr/sbin/wpa_supplicant $T/sbin/ip $T/bin/ip 2>&1
echo "=== wifi firmware/modules"
find $T -maxdepth 5 \( -iname "*aic*" -o -iname "*8800*" -o -iname "fw*" \) 2>/dev/null | head -20
echo "=== net dir"
ls $T/etc/init.d/ | tail -30
echo "=== rootfs.ubifs contains wifi-ap?"
grep -a -c "T113i-Diag" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/rootfs.ubifs
grep -a -c "S55wifi-ap" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/rootfs.ubifs
