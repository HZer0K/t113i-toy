#!/bin/bash
set -e
cd /home/hxk/project/T113
rm -rf r6root_fixed
mkdir -p r6root_fixed
echo "--- sudo check ---"
sudo -n true 2>/dev/null && echo SUDO_OK || echo SUDO_NO
echo "--- extract with keep-perms under fakeroot ---"
fakeroot -- python3 -m ubireader.scripts.ubireader_extract_files -k -o /home/hxk/project/T113/r6root_fixed /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img > /tmp/extract_k.log 2>&1 || echo "extract rc=$?"
tail -3 /tmp/extract_k.log
ls -la r6root_fixed/bin/busybox r6root_fixed/sbin/init r6root_fixed/etc/init.d/S99m238lvds r6root_fixed/usr/bin/m238-drive r6root_fixed/lib/ld-linux.so.3 r6root_fixed/usr/lib/libjpeg.so.8.2.2 2>&1
echo "--- count setuid ---"
find r6root_fixed -perm -4000 | head
