#!/bin/bash
P=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/pack_out
echo "=== pack_out files (top-level) ==="
ls -la "$P" | awk '{print $5, $9}' | sort -k2 | head -80
echo "=== image.cfg head ==="
head -5 "$P/image.cfg" 2>/dev/null
echo "=== config.fex? ==="
ls -la "$P/config.fex" "$P/image.cfg" 2>/dev/null
echo "=== image.cfg size and tail ==="
wc -c "$P/image.cfg" 2>/dev/null
tail -30 "$P/image.cfg" 2>/dev/null
echo "=== dragon in log ==="
grep -n -i "dragon" /home/hxk/project/T113/logs/dev_v11_pack.log | tail -10
