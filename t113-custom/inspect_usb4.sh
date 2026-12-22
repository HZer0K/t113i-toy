#!/bin/bash
CFG=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
echo "=== exact configfs/gadget lines ==="
grep -nE 'CONFIGFS|USB_F_|GADGET|LIBCOMPOSITE|USB_SUNXI' "$CFG"
echo
echo "=== whole kernel tree: where USB_SUNXI_USB_ADB is used ==="
grep -rn "USB_SUNXI_USB_ADB" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4 --include=*.c --include=*.h --include=*.mk --include=Makefile --include=Kconfig 2>/dev/null | grep -v '/.config' | head -20
echo
echo "=== udc driver of_match / probe entry ==="
sed -n '3960,4060p' /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/udc/sunxi_udc.c
