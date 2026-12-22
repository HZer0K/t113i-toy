#!/bin/bash
R=/home/hxk/project/T113/r6root
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
O=/home/hxk/project/T113/r6orig
rm -rf "$O"; mkdir -p "$O"
python3 -m ubireader.scripts.ubireader_extract_files -o "$O" /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img >/tmp/extract.log 2>&1
echo "extract rc=$?"
echo "=== rcS ==="
cat "$R/etc/init.d/rcS"
echo "=== init.d list ==="
ls "$R/etc/init.d/"
echo "=== watchdog refs ==="
grep -rln -i "watchdog\|wdt\|reboot" "$R/etc/init.d/" 2>/dev/null | head
echo "=== diff orig vs modified (first 60) ==="
diff -r --no-dereference "$O" "$R" 2>&1 | head -60
echo "=== special files in orig ==="
find "$O" -not -type f -not -type d -not -type l 2>/dev/null | head
echo "=== new ubifs info ==="
python3 -m ubireader.scripts.ubireader_display_info /home/hxk/project/T113/r6root_new.ubifs 2>&1 | grep -E "leb_cnt|leb_size|max_leb_cnt|min_io_size|default_compr|size" | head -12
echo "=== orig info ==="
python3 -m ubireader.scripts.ubireader_display_info /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img 2>&1 | grep -E "leb_cnt|leb_size|max_leb_cnt|min_io_size|default_compr" | head -12
echo "=== fbcast deps ==="
$SDK/tools/toolchain/gcc-linaro-arm-linux-gnueabi/bin/arm-linux-gnueabi-readelf -V "$R/usr/bin/fbcast" 2>/dev/null | grep -o "GLIBC_[0-9.]*" | sort -u | tail -8
echo "=== board glibc ==="
ls "$R/lib/libc.so.6" "$R/lib/libc-"* 2>/dev/null | head
strings "$R/lib/libc.so.6" 2>/dev/null | grep -E "^GLIBC_[0-9]+\.[0-9]+$" | sort -V | tail -3
echo "=== t113-test / demo scripts ==="
ls "$R/etc/t113-"* 2>/dev/null
grep -rln "t113-hotspot\|hotspot-failed\|S98test" "$R/etc" "$R/usr/bin" 2>/dev/null | head -10
