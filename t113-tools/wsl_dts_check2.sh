#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
DTC="$S/brandy/brandy-2.0/u-boot-2018/scripts/dtc/dtc"
"$DTC" -I dtb -O dts "$S/out/t113_i/dshanpi_mcorew/pack_out/new_fdt.dtb" > /tmp/bd.txt 2>/tmp/bd.err
echo "rc=$? lines=$(wc -l < /tmp/bd.txt) err=$(head -c 300 /tmp/bd.err)"
head -20 /tmp/bd.txt
echo "--- grep sdmmc ---"
grep -n "sdmmc@" /tmp/bd.txt | head
echo "--- sdc0 block ---"
awk '/sdmmc@4020000/{f=1} f{print NR": "$0; c++} c>40{exit}' /tmp/bd.txt
echo "--- model/compatible ---"
grep -n -E "model|compatible =" /tmp/bd.txt | head -8
echo "--- other dtb sizes ---"
ls -la "$S/out/t113_i/dshanpi_mcorew/pack_out/new_fdt.dtb" "$S/out/t113_i/dshanpi_mcorew/buildroot/sunxi.dtb" "$S/out/t113_i/kernel/staging/sunxi.dtb"
