#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
F=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
echo "=== &s_cir / ir nodes ==="
grep -n -E '&s_cir|&ir[0-9]|s_cir0|ir1|ir2|sunxi-ir|cir' "$F" | head -n 40
echo "=== tail of board.dts 950-1120 ==="
sed -n '950,1120p' "$F"
echo "=== grep pinctrl in board.dts ==="
grep -n 'pinctrl-0 = <&uart' "$F"
