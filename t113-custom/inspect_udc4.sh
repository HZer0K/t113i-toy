#!/bin/bash
F=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/udc/sunxi_udc.c
echo "=== sunxi_udc_match / names ==="
grep -n "sunxi_udc_match\|gadget_name\|udc_name\|of_device_id" $F | head -20
echo
echo "=== show match table & probe head ==="
sed -n '3700,3850p' $F
