#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
echo "=== modules dir ==="
ls $T/lib/modules/ 2>/dev/null
ls $T/lib/modules/*/ 2>/dev/null | head -30
echo "=== vermagic of aic modules ==="
for m in $(find $T/lib/modules -name 'aic8800*.ko' 2>/dev/null); do
  echo "-- $m"
  strings "$m" | grep -m1 vermagic
done
echo "=== kernel release ==="
cd /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4 && make -s kernelrelease 2>/dev/null | head -1
grep -m1 "Linux version" /home/hxk/project/T113/logs/build7.log 2>/dev/null
echo "=== tools: hostapd dnsmasq iw wpa_supplicant ==="
for b in hostapd dnsmasq iw wpa_supplicant wpa_cli; do echo -n "$b: "; ls $T/usr/sbin/$b $T/sbin/$b $T/usr/bin/$b 2>/dev/null | head -1; echo; done
echo "=== t113-wireless-selftest ==="
head -40 $T/usr/bin/t113-wireless-selftest 2>/dev/null
echo "=== firmware ==="
find $T/lib/firmware -iname '*aic*' 2>/dev/null | head -10
