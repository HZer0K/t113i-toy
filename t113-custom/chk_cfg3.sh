#!/bin/bash
C=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
grep -E 'CONFIG_USB_GADGET|CONFIG_USB_LIBCOMPOSITE|CONFIG_USB_CONFIGFS|CONFIG_USB_CONFIGFS_ACM|CONFIG_USB_SUNXI_UDC|CONFIG_USB_SUNXI_USB=|CONFIG_USB_SUNXI_USB_MANAGER|CONFIG_NOP_USB_XCEIV|CONFIG_USB_PHY|CONFIG_USB_OTG|CONFIG_USB_CONFIGFS_F' "$C"
echo "=== udc in built dts ==="
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
grep -rn -i 'udc-controller\|sunxi-udc' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/"* 2>/dev/null | head
grep -n -i 'udc' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/sys_config.fex" | head -n 20
