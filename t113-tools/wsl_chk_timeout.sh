#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la "$T/usr/bin/timeout" "$T/bin/timeout" "$T/bin/busybox" 2>&1
"$T/bin/busybox" --list 2>/dev/null | grep -xE 'timeout|mount|grep|cp|sync|sleep|blockdev' 
