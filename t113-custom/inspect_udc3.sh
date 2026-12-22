#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4
grep -rn "CONFIG_USB_SUNXI_USB_ADB" "$K" --include=*.c --include=*.h --include=Makefile --include=Kconfig | head -20
echo ==== gadget legacy Makefile
grep -n "CONFIG_USB" "$K/drivers/usb/gadget/legacy/Makefile" | head -40
