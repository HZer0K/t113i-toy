#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== udc 3820-3880"
sed -n '3820,3880p' "$K/udc/sunxi_udc.c"
echo "=== manager 360-410"
sed -n '360,410p' "$K/manager/usb_manager.c"
echo "=== manager 500-540"
sed -n '500,540p' "$K/manager/usb_manager.c"
