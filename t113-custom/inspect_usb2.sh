#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== rest of Kconfig ==="
sed -n '70,140p' $K/Kconfig
echo
echo "=== Makefiles ==="
cat $K/Makefile
echo
echo "=== udc Makefile ==="
cat $K/udc/Makefile 2>/dev/null
echo
echo "=== misc Makefile ==="
cat $K/misc/Makefile 2>/dev/null
echo
echo "=== manager Makefile ==="
cat $K/manager/Makefile 2>/dev/null
