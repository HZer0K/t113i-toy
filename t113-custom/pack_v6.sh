#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
cd "$S"
./build.sh pack > /home/hxk/project/T113/logs/pack10.log 2>&1
echo "PACK_RC=$?"
tail -n 6 /home/hxk/project/T113/logs/pack10.log
IMG=/mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_diag_v6.img
cp out/t113_i_linux_dshanpi_mcorew_uart0.img "$IMG"
ls -la "$IMG"
sha256sum "$IMG"
