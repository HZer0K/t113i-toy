#!/bin/bash
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
echo "=== official rootfs.img info ==="
python3 -m ubireader.scripts.ubireader_display_info /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img 2>&1 | head -40
echo "=== new ubifs head ==="
python3 - <<'EOF'
import struct
for name,path in [("official","/mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/partitions/rootfs.img"),("new","/home/hxk/project/T113/r6root_new.ubifs")]:
    d=open(path,'rb').read(4096)
    print(name, "size", __import__('os').path.getsize(path))
    i=d.find(b'UBI#')
    print("  UBI# magic at", i)
    if i>=0:
        ec,vid_off,data_off = struct.unpack('>QII', d[i+8:i+28])
        print("  ec",ec,"vid_off",vid_off,"data_off",data_off)
EOF
echo "=== ubinize cfg in SDK ==="
grep -rn -A12 "peb_size\|leb_size\|min_io_size\|subpage" $SDK/build/mkcmd.sh | head -40
echo "=== sys_partition rootfs size ==="
grep -n -B2 -A12 'name *= *rootfs' /mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/files/sys_partition.fex | head -30
echo "=== files in r6root orig vs now? ==="
ls -d /home/hxk/project/T113/r6root* 2>/dev/null
echo "=== S98test-mode ==="
cat /home/hxk/project/T113/r6root/etc/init.d/S98test-mode 2>/dev/null | head -80
