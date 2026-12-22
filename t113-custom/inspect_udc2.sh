#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4
grep -rn "USB_SUNXI_USB_ADB\|USB_GADGET_SUNXI\|sunxi_adb\|f_adb" "$K/drivers/usb" --include=Makefile --include=Kconfig --include=*.c -l | head -20
echo ==== gadget Makefile entries
grep -rn "ADB\|adb" "$K/drivers/usb/gadget/Makefile" "$K/drivers/usb/gadget/legacy/Makefile" "$K/drivers/usb/gadget/legacy/Kconfig" 2>/dev/null | head -20
echo ==== modprobe-ish gadget drivers registered at init
grep -rn "module_init\|late_initcall\|usb_composite_probe\|usb_gadget_probe_driver" "$K/drivers/usb/gadget/legacy/g_android.c" 2>/dev/null | head
ls "$K/drivers/usb/gadget/legacy" | head -40
