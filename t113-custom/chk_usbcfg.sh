#!/bin/bash
C=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
echo "=== USB/gadget config"
grep -E "^CONFIG_(USB|SUNXI_USB|USB_SUNXI|USB_CONFIGFS|USB_F_|USB_GADGET|USB_LIBCOMPOSITE|CONFIGFS|USB_ROLE_SWITCH|USB_PHY|NOP_USB|USB_DUMMY)" "$C" | sort
echo "=== sunxi_usb makefile objs"
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
sed -n '1,80p' "$K/Makefile"
echo "=== kernel release string"
strings /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/vmlinux 2>/dev/null | grep -m3 "Linux version"
ls -la /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/vmlinux 2>&1
