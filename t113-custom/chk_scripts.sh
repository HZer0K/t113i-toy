#!/bin/bash
T=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
for s in S35aic8800 S45wireless-selftest S80dnsmasq S41dhcpcd S40network S99test-mode S98test-mode; do
  echo "========== $s"
  sed -n '1,120p' "$T/etc/init.d/$s" 2>/dev/null
done
