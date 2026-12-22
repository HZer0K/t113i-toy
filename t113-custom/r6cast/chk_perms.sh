#!/bin/bash
O=/home/hxk/project/T113/r6orig
R=/home/hxk/project/T113/r6root
echo "=== key executables perms (extracted) ==="
ls -la "$O/sbin/init" "$O/bin/busybox" "$O/lib/ld-linux.so.3" "$O/etc/init.d/S99m238lvds" "$O/etc/init.d/S98test-mode" 2>&1
echo "=== setuid files in orig fs ==="
find "$O" -perm -4000 2>/dev/null | head -20
find "$O" -perm -2000 2>/dev/null | head -10
echo "=== orig ubi perms via list_files (sample) ==="
python3 -m ubireader.scripts.ubireader_list_files /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img 2>/dev/null | grep -E " /sbin/init$| /bin/busybox$| /etc/init.d/S99m238lvds$| /usr/bin/m238-drive$| /lib/ld-linux.so.3$" | head -10
echo "=== new ubi perms via list_files (sample) ==="
python3 -m ubireader.scripts.ubireader_list_files /home/hxk/project/T113/r6root_new.ubifs 2>/dev/null | grep -E " /sbin/init$| /bin/busybox$| /etc/init.d/S99m238lvds$| /usr/bin/m238-drive$| /lib/ld-linux.so.3$" | head -10
echo "=== top-level dir perms orig vs root ==="
ls -ld "$O" "$O/bin" "$O/sbin" "$O/etc" "$O/lib" "$O/usr" "$O/usr/bin" "$O/usr/lib" "$O/tmp" "$O/var" "$O/root" 2>&1
echo "=== orig mkfs roll compare: mkfs.ubifs output log had warnings? ==="
echo "=== count files ==="
find "$O" | wc -l; find "$R" | wc -l
echo "=== inittab ==="
cat "$O/etc/inittab"
