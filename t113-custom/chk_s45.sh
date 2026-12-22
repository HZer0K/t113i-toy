#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la $T/etc/init.d/S35aic8800 $T/etc/init.d/S45wireless-selftest
echo "=== target S45 head"
head -5 $T/etc/init.d/S45wireless-selftest
echo "=== our overlay S45"
head -5 /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/buildroot/t113_i_dshanpi_mcorew_overlay/etc/init.d/S45wireless-selftest
echo "=== target S35"
head -6 $T/etc/init.d/S35aic8800
