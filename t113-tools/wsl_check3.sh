#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
echo "--- PF pins in board.dts ---"
grep -n "PF" "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts" | head -30
echo "--- sdc0 pins in board.dts ---"
sed -n '285,340p' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts"
echo "--- sdc0 node in dtsi ---"
sed -n '810,845p' "$S/kernel/linux-5.4/arch/arm/boot/dts/sun8iw20p1.dtsi"
echo "--- dtb files in pack_out ---"
find "$S/out/t113_i/dshanpi_mcorew/pack_out" -maxdepth 4 -type f 2>/dev/null | head -30
echo "--- dtb found in out ---"
find "$S/out/t113_i" -maxdepth 6 -name "*.dtb" 2>/dev/null | head -20
echo "--- rootfs staging /mnt/tf? ---"
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la "$T/mnt" 2>&1
cat "$T/etc/fstab" 2>&1 | head -20
