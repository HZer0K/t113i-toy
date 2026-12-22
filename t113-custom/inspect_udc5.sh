#!/bin/bash
F=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/udc/sunxi_udc.c
echo "=== sunxi_udc_is_enable ==="
grep -n -A40 "static.*sunxi_udc_is_enable" $F | head -60
echo
echo "=== grep sunxi-udc anywhere in kernel dts ==="
grep -rln "sunxi-udc" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/arch/arm64/boot/dts/sunxi/ /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/arch/arm/boot/dts/sun8iw20* 2>/dev/null | head
echo
echo "=== usb nodes in base sun8iw20 dtsi ==="
grep -rn "usbc0\|usb_otg\|sunxi-udc" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/arch/arm/boot/dts/sun8iw20p1.dtsi 2>/dev/null | head -20
ls /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/arch/arm/boot/dts/ | grep -i "sun8iw20\|t113" | head
