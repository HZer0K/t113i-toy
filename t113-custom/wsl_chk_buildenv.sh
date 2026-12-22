#!/bin/bash
HOST=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host
SYS=$HOST/arm-buildroot-linux-gnueabi/sysroot
echo "=== libjpeg files ==="; ls -la "$SYS/usr/lib"/libjpeg* 2>/dev/null
echo "=== jpeg_mem_dest in header ==="; grep -n "jpeg_mem_dest" "$SYS/usr/include/jpeglib.h" | head -3
echo "=== rootfs ld/libc ==="; ls -la /home/hxk/project/T113/r6root/lib/ | head -20
echo "=== fakeroot ==="; which fakeroot; fakeroot --version 2>&1 | head -2
echo "=== mkfs.ubifs ==="; file /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/build/bin/mkfs.ubifs 2>/dev/null | head -2
echo "=== rootfs /home/hxk/project/T113/r6root usr/bin m238/t113 ==="; ls /home/hxk/project/T113/r6root/usr/bin/ | grep -E "m238|t113|dropbear|ssh|httpd|ffmpeg|vnc" | head -20
echo "=== r6root /etc/network ==="; ls /home/hxk/project/T113/r6root/etc/ | head -30
