#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
DTC=$(find "$S" -type f -name dtc -perm -u+x 2>/dev/null | head -1)
echo "dtc=$DTC"
echo "--- env.cfg ---"
cat "$S/out/t113_i/dshanpi_mcorew/pack_out/env.cfg" | tr -d '\r' | grep -v '^#' | grep -v '^$' | head -30
echo "--- decompile new_fdt.dtb sdc0 ---"
if [ -n "$DTC" ]; then
  "$DTC" -I dtb -O dts "$S/out/t113_i/dshanpi_mcorew/pack_out/new_fdt.dtb" 2>/dev/null > /tmp/board_dts.txt
  grep -n -A 30 "sdmmc@4020000" /tmp/board_dts.txt | head -45
  echo "--- sdc1 ---"
  grep -n -A 18 "sdmmc@4021000" /tmp/board_dts.txt | head -30
  echo "--- chosen / cmdline ---"
  grep -n -A 3 "chosen" /tmp/board_dts.txt | head -10
else
  echo "dtc not found"
fi
