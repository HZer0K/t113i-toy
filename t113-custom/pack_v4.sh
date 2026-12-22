#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
cd "$S"
./build.sh pack > /home/hxk/project/T113/logs/pack8.log 2>&1
echo "PACK_RC=$?"
tail -n 8 /home/hxk/project/T113/logs/pack8.log
IMG=/mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_diag_v4.img
cp out/t113_i_linux_dshanpi_mcorew_uart0.img "$IMG"
ls -la "$IMG"
sha256sum "$IMG"
grep -a -o 'console=[^ ]* [^ ]*' out/t113_i/dshanpi_mcorew/pack_out/env.fex | head -2
