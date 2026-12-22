#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
DTC="$S/brandy/brandy-2.0/u-boot-2018/scripts/dtc/dtc"
"$DTC" -I dtb -O dts "$S/out/t113_i/dshanpi_mcorew/buildroot/sunxi.dtb" > /tmp/bd2.txt 2>/dev/null
echo "lines=$(wc -l < /tmp/bd2.txt)"
echo "--- sdmmc nodes ---"
grep -n "sdmmc@" /tmp/bd2.txt | head
echo "--- sdc0 block ---"
L=$(grep -n "sdmmc@4020000" /tmp/bd2.txt | cut -d: -f1 | head -1)
if [ -n "$L" ]; then sed -n "${L},$((L+45))p" /tmp/bd2.txt; else echo "sdc0 node NOT FOUND"; fi
echo "--- sdc0 root-level status? ---"
grep -n -B1 -A2 'status = "disabled"' /tmp/bd2.txt | head -30
echo "--- model ---"
grep -n "model" /tmp/bd2.txt | head -3
echo "--- usbc0 / udc ---"
grep -n -iE "usbc0|udc|usb_port_type" /tmp/bd2.txt | head -20
