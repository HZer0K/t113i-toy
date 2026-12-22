#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
echo "--- board dts files ---"
find "$S/device/config/chips/t113_i/configs/dshanpi_mcorew" -maxdepth 3 -name "*.dts*" 2>/dev/null | head
echo "--- dtb in kernel build ---"
find "$S/out/t113_i/kernel/build/arch/arm/boot/dts" -maxdepth 2 \( -name "*mcorew*.dtb" -o -name "*dshanpi*.dtb" \) 2>/dev/null | head
echo "--- dtb in boot pkg? ---"
ls -la "$S/out/t113_i/dshanpi_mcorew/" 2>/dev/null | head -30
echo "--- overlay board.dts vs sdk original diff ---"
ls -la "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts" 2>&1
md5sum "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts" /mnt/d/Coding/Agent/Linux/t113-sdk-diff/overlay/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts 2>&1
echo "--- PF6 mentions in board.dts ---"
grep -n -E "PF 6|PF6|pf6|sdc0" "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts" | head -30
echo "--- sdc0 node base dtsi ---"
grep -rn "sdc0:" "$S/kernel/linux-5.4/arch/arm/boot/dts/sun8iw20"* 2>/dev/null | head -5
