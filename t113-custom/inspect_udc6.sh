#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== find sunxi_udc_is_enable ==="
grep -rn "sunxi_udc_is_enable" $K | head
echo
echo "=== definition ==="
L=$(grep -rn "sunxi_udc_is_enable(struct" $K | head -1 | cut -d: -f2)
F=$(grep -rln "sunxi_udc_is_enable(struct" $K | head -1)
echo "file=$F line=$L"
sed -n "${L},$((L+35))p" "$F"
echo
echo "=== usb_device_scan_thread ==="
grep -n -A60 "static int usb_device_scan_thread" $K/manager/usb_manager.c | head -80
