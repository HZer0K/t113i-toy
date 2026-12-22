#!/bin/bash
# Rebuild R6 IMG with the patched rootfs (fbcast + fixed hotspot key)
set -uo pipefail
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
DRAGON=$SDK/tools/pack/pctools/linux/eDragonEx/dragon
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/files
IMG_CFG=$SDK/out/t113_i/dshanpi_mcorew/pack_out/image.cfg
OUT_IMG=/mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_r6_cast.img
outdir=/home/hxk/project/T113/r6pack_cast
rm -rf "$outdir"; mkdir -p "$outdir"
cp -a "$SRC"/. "$outdir"/
cp -f "$IMG_CFG" "$outdir/image.cfg"
cp -f /home/hxk/project/T113/r6root_new.ubifs "$outdir/rootfs-ubifs.fex"
cd "$outdir" || exit 1
"$DRAGON" image.cfg sys_partition.fex > dragon.log 2>&1
rc=$?
echo "dragon rc=$rc"
tail -4 dragon.log
ls -la *.img 2>/dev/null
if [ $rc -eq 0 ]; then
  C=$(ls "$outdir"/*.img 2>/dev/null | head -1)
  if [ -n "$C" ]; then
    cp -f "$C" "$OUT_IMG"
    sha256sum "$OUT_IMG"
    stat -c%s "$OUT_IMG"
  fi
fi
