#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== udc 3830-3875"
sed -n '3830,3875p' "$K/udc/sunxi_udc.c"
echo "=== manager 380-440"
sed -n '380,440p' "$K/manager/usb_manager.c"
echo "=== hw_scan 590-660"
sed -n '590,660p' "$K/manager/usb_hw_scan.c"
echo "=== usb_msg_center 140-250"
sed -n '140,250p' "$K/manager/usb_msg_center.c"
