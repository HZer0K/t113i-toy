#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
B="$S/out/t113_i/dshanpi_mcorew/buildroot"
ls -la "$B/rootfs.ubifs" "$B/rootfs.squashfs" "$B/rootfs.ext4" 2>&1
echo "=== v8 marker in rootfs.ubifs? ==="
grep -a -c "robust background TF mount (v8)" "$B/rootfs.ubifs" 2>/dev/null
echo "=== 'v8' near S01diag? count of (v7) vs (v8) markers ==="
grep -a -o "Early boot snapshot[^\"]\{0,40\}" "$B/rootfs.ubifs" 2>/dev/null | head -3
echo "=== v8 build/pack logs ==="
ls -la /home/hxk/project/T113/logs/ | grep -E "dev_v8"
tail -25 /home/hxk/project/T113/logs/dev_v8_pack.log 2>/dev/null
echo "=== rootfs size in dev_v8_build.log ==="
grep -iE "rootfs|ubifs|mkfs" /home/hxk/project/T113/logs/dev_v8_build.log 2>/dev/null | tail -15
echo "=== populated target? rootfs.tar mtime ==="
ls -la "$B/buildroot/images/rootfs.tar" "$B/rootfs.ubifs" 2>&1
