#!/bin/bash
P=/home/hxk/project/T113/t113-sdk-diff/overlay/buildroot/buildroot-201902/board/m238hvn03-lvds/rootfs-overlay/usr/bin/m238-adb
cat "$P"
echo "=== sysfs naming check: build dts? find udc node name in source"
grep -rn "udc-controller" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/arch/arm/boot/dts/ 2>/dev/null | head
grep -rn "udc-controller" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/ 2>/dev/null | head
