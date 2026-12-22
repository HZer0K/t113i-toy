#!/bin/bash
V=/home/hxk/project/T113/r6verify_perm2
rm -rf "$V"; mkdir -p "$V"
fakeroot -- python3 -m ubireader.scripts.ubireader_extract_files -k -o "$V" /home/hxk/project/T113/r6root_new.ubifs >/tmp/v2.log 2>&1
echo "rc=$?"
ls -la "$V/bin/busybox" "$V/etc/init.d/S45fbcast" "$V/usr/bin/fbcast" "$V/usr/bin/t113-hotspot" "$V/usr/lib/libjpeg.so.8.2.2" "$V/usr/lib/libjpeg.so.8" 2>&1
if [ -x "$V/bin/busybox" ] && [ -x "$V/etc/init.d/S45fbcast" ] && [ -x "$V/usr/bin/fbcast" ] && [ -x "$V/usr/bin/t113-hotspot" ]; then echo "PERMS_OK"; else echo "PERMS_BAD"; fi
