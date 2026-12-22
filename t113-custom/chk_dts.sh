#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
F=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
sed -n '400,530p' "$F"
echo "=== uart3 node ==="
grep -n -B2 -A15 'uart3:' "$F" | head -n 60
echo "=== gpio-keys / leds / led ==="
grep -n -i 'led\|keys' "$F" | head -n 40
