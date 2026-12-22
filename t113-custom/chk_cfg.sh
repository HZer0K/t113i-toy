#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
C=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4
echo "=== gadget/usb configs in kernel config-5.4 ==="
grep -E 'CONFIG_USB_GADGET|CONFIG_USB_LIBCOMPOSITE|CONFIG_USB_CONFIGFS|CONFIG_USB_CONFIGFS_ACM|CONFIG_USB_SUNXI|CONFIG_USB_MUSB|CONFIG_USB_F_|CONFIG_USB_CONFIGFS_F|CONFIG_USB_G_|CONFIG_USB_SUPPORT|CONFIG_USB_XHCI|CONFIG_USB_EHCI|CONFIG_USB_OHCI|CONFIG_USB_DWC|CONFIG_NOP_USB|CONFIG_SUNXI_USB|CONFIG_USB_PHY|CONFIG_NOP_USB_XCEIV|CONFIG_USB_OTG' "$C"
echo "=== board.dts usb/udc nodes ==="
F=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
grep -n -i -E 'udc|usb0|usb1|usb2|usbc|usb_otg|dr_mode|usb_port_type|otg' "$F" | head -n 50
echo "=== base dtsi usbc/udc ==="
B=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/../../../dts 2>/dev/null
find "$S/device/config/chips/t113_i" -name '*.dtsi' | head
grep -rn -i 'udc-controller\|usbc' "$S/device/config/chips/t113_i/dts" 2>/dev/null | head -n 30
