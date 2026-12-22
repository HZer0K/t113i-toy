#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/udc/sunxi_udc.c
sed -n '3680,3800p' "$K"
echo "=== DTS nodes"
D=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
grep -n -B4 -A28 "udc" "$D" | head -100
