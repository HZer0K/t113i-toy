#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
grep -rn "usb_gadget_probe_driver\|usb_gadget_register_driver\|usb_add_gadget_udc\|usb_gadget_unregister_driver" "$K" | head -20
echo ==== Makefile
cat "$K/Makefile"
echo ==== Kconfig ADB
grep -n -A12 "config USB_SUNXI_USB_ADB" "$K/Kconfig"
echo ==== manager probe device mode
grep -n "device_mode\|usb_device\|gadget\|udc" "$K/manager/usb_manager.c" | head -60
