#!/bin/bash
CFG=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
echo "=== USB-related config in our kernel ==="
grep -E 'CONFIG_USB' "$CFG" | grep -E 'GADGET|CONFIGFS|SUNXI|MUSB|DWC2|OTG|PHY|ROLE|F_ACL|F_ECM|F_NCM|F_RNDIS|F_SERIAL|F_MASS|F_FS|LIBCOMPOSITE|CHIPIDEA' | sort
echo
echo "=== sunxi_usb dir ==="
ls /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/
echo
echo "=== Kconfig ==="
sed -n '1,70p' /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb/Kconfig
