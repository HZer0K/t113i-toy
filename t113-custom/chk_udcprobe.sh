#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/udc/sunxi_udc.c
grep -n "sunxi_udc_is_enable\|static int sunxi_udc_probe\|MODULE_DEVICE_TABLE\|of_device_id\|usb_add_gadget_udc\|platform_driver_register\|usb_port_type\|sunxi_udc_probe" "$K" | head -40
echo "=================== is_enable body"
awk '/static.*sunxi_udc_is_enable/,/^}/' "$K" | head -80
echo "=================== probe body"
awk '/static int sunxi_udc_probe/,/^}/' "$K" | head -200
