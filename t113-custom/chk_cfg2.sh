#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
echo "=== find kernel .config ==="
find "$S" -maxdepth 6 -path '*linux-5.4*' -name '.config' 2>/dev/null | head
for f in $(find "$S" -maxdepth 7 -path '*linux-5.4*' -name '.config' 2>/dev/null | head -n 3); do
  echo "##### $f"
  grep -E 'CONFIG_USB_GADGET|CONFIG_USB_LIBCOMPOSITE|CONFIG_USB_CONFIGFS|CONFIG_USB_CONFIGFS_ACM|CONFIG_USB_SUNXI_UDC|CONFIG_USB_SUNXI_USB=|CONFIG_USB_SUNXI_USB_MANAGER|CONFIG_NOP_USB_XCEIV|CONFIG_USB_PHY|CONFIG_USB_OTG' "$f"
done
echo "=== udc node in dts ==="
grep -rn -A12 'udc-controller\|sunxi-udc' "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/"* "$S/device/config/chips/t113_i/dts" 2>/dev/null | head -n 60
ls "$S/device/config/chips/t113_i/" 2>/dev/null
