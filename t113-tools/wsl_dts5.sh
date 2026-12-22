#!/bin/bash
echo "=== bd2 exists? ==="
ls -la /tmp/bd2.txt 2>&1
if [ ! -s /tmp/bd2.txt ]; then
  S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
  DTC="$S/brandy/brandy-2.0/u-boot-2018/scripts/dtc/dtc"
  "$DTC" -I dtb -O dts "$S/out/t113_i/dshanpi_mcorew/buildroot/sunxi.dtb" > /tmp/bd2.txt 2>/dev/null
fi
echo "lines=$(wc -l < /tmp/bd2.txt)"
for n in sdmmc@4020000 sdmmc@4021000 sdmmc@4022000; do
  echo "===== $n ====="
  L=$(grep -n "$n {" /tmp/bd2.txt | cut -d: -f1 | head -1)
  if [ -n "$L" ]; then sed -n "${L},$((L+40))p" /tmp/bd2.txt | sed -n '1,/^\t};/p'; else echo "NOT FOUND"; fi
done
echo "=== mmc-related pinctrl references ==="
grep -n -E "sdc0|sdc1|sdc2|mmc0|mmc1|mmc2|card0|card1|cd-gpios|broken-cd|non-removable" /tmp/bd2.txt | head -40
