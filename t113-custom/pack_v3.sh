#!/bin/bash
set -e
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la "$T/etc/init.d/S02gpio-blink" 2>&1 || echo "MISSING in target"
head -n 3 "$T/etc/init.d/S02gpio-blink" 2>/dev/null
echo "--- pack"
cd "$S"
./build.sh pack > /home/hxk/project/T113/logs/pack7.log 2>&1
echo "PACK_RC=$?"
tail -n 8 /home/hxk/project/T113/logs/pack7.log
cp out/t113_i_linux_dshanpi_mcorew_uart0.img /mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_debug_blink.img
ls -la /mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_debug_blink.img
sha256sum /mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_debug_blink.img
