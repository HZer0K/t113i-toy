#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
for s in S30dbus S40network S41dhcpcd S50dropbear; do
  echo "===== $s"
  cat "$T/etc/init.d/$s" 2>/dev/null
done
