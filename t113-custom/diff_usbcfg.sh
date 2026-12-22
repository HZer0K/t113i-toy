#!/bin/bash
O=/home/hxk/project/T113/t113-sdk-diff/overlay/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4
C=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4
echo "=== USB lines in official overlay config-5.4 ==="
grep -nE 'CONFIG_USB|CONFIG_CONFIGFS' "$O" | tail -45
echo
echo "=== compared with our board config-5.4 ==="
diff <(grep -E 'CONFIG_USB|CONFIG_CONFIGFS' "$O") <(grep -E 'CONFIG_USB|CONFIG_CONFIGFS' "$S")
echo "diff rc=$?"
echo
echo "=== our out/.config vs our config-5.4 (USB lines) ==="
diff <(grep -E 'CONFIG_USB|CONFIG_CONFIGFS' "$S" | sort) <(grep -E 'CONFIG_USB|CONFIG_CONFIGFS' "$C" | sort) | head -40
