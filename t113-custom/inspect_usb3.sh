#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== where UDC/gadget is registered ==="
grep -rn "usb_add_gadget_udc\|usb_gadget_probe_driver\|usb_gadget_register_driver\|platform_device_alloc\|platform_device_add\|driver_register\|usb_gadget_unregister" $K/*/*.c | head -40
echo
echo "=== ADB related ==="
grep -rn "SUNXI_USB_ADB\|CONFIG_USB_SUNXI_USB_ADB\|sunxi_usb_adb\|adb" $K --include=*.c --include=*.h --include=Makefile | head -40
