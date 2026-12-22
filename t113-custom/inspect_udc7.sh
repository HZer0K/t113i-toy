#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== port type enum ==="
grep -rn "USB_PORT_TYPE_DEVICE\|USB_PORT_TYPE_HOST\|USB_PORT_TYPE_OTG" $K/include/*.h $K/manager/*.h 2>/dev/null | head
echo
echo "=== probe function ==="
grep -n "static int sunxi_udc_probe\|sunxi_udc_probe_otg\|sunxi_udc_probe(" $K/udc/sunxi_udc.c | head
echo
echo "=== lines 3850-3970 ==="
sed -n '3850,3970p' $K/udc/sunxi_udc.c
