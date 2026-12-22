#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4
grep -rn "CONFIG_USB_SUNXI_USB_ADB" "$K/drivers/usb/" | head -20
echo "=== grep usb_gadget_probe_driver / register"
grep -rn "usb_gadget_probe_driver\|usb_gadget_register_driver\|usb_add_gadget_udc" "$K/drivers/usb/sunxi_usb/" | head -20
echo "=== Kconfig ADB block"
grep -n -B3 -A12 "USB_SUNXI_USB_ADB" "$K/drivers/usb/sunxi_usb/Kconfig"
echo "=== files in sunxi_usb root"
ls "$K/drivers/usb/sunxi_usb/"
echo "=== any gadget legacy builtin? check .config for USB_CONFIGFS etc"
grep -E "CONFIG_USB_CONFIGFS|CONFIG_USB_F_|CONFIG_CONFIGFS_FS|CONFIG_USB_GADGET=" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
