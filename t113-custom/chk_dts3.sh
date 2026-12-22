#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
F=$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts
sed -n '760,835p' "$F"
