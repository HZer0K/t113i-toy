#!/bin/bash
F=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/manager/usb_manager.c
echo "=== manager probe ==="
sed -n '260,420p' $F
