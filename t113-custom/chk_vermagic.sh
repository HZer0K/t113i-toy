#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
for m in aic8800_bsp aic8800_fdrv aic8800_btlpm; do
  echo "=== $m"
  strings -a $T/lib/modules/5.4.61/$m.ko | grep -m2 "vermagic="
  ls -la $T/lib/modules/5.4.61/$m.ko
done
echo "=== kernel config MODVERSIONS/SIG"
grep -E "^CONFIG_(MODVERSIONS|MODULE_SIG|MODULE_UNLOAD|LOCALVERSION)" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/.config
echo "=== kernel uname release from Makefile"
grep -E "^(VERSION|PATCHLEVEL|SUBLEVEL|EXTRAVERSION|LOCALVERSION)=" /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/kernel/build/Makefile | head -8
echo "=== firmware dirs"
ls $T/lib/firmware/ | head -20
echo "=== bt_init"
ls -la $T/etc/bluetooth/ 2>&1; cat $T/etc/bluetooth/bt_init.sh 2>/dev/null | head -40
