#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/manager/usb_manager.c
awk '/static int usb_device_scan_thread/,/^}/' "$K" | head -120
echo "=== usb_script_parse enable"
sed -n '240,340p' "$K"
