#!/bin/bash
echo "=== usb_manager probe / role handling ==="
grep -n "usb_port_type\|udc\|platform_device\|probe" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/manager/usb_manager.c | head -50
echo
echo "=== board.dts usbc0 ==="
grep -n -A40 "usbc0" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts | head -70
