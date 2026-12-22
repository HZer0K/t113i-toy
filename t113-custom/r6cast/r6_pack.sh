#!/bin/bash
# Rebuild official R6 IMG with dragon: first baseline (official rootfs), then with fbcast rootfs
set -uo pipefail
SDK=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
DRAGON=$SDK/tools/pack/pctools/linux/eDragonEx/dragon
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/official_r6_unpack/files
IMG_CFG=$SDK/out/t113_i/dshanpi_mcorew/pack_out/image.cfg
OFFICIAL_IMG=/mnt/d/Coding/Agent/Linux/t113-tools/T113i_TEST_PLUS_HDMI_CarPlay_R6_DEMO.img
OUT_IMG=/mnt/d/Coding/Agent/Linux/t113-custom/out/T113i_r6_cast.img

file "$DRAGON" 2>/dev/null || true

build_pack() {
  local name=$1 rootfs=$2 outdir=$3
  rm -rf "$outdir"; mkdir -p "$outdir"
  cp -a "$SRC"/. "$outdir"/
  cp -f "$IMG_CFG" "$outdir/image.cfg"
  cp -f "$rootfs" "$outdir/rootfs-ubifs.fex"
  cd "$outdir" || return 1
  # run dragon with relative paths; capture result
  "$DRAGON" image.cfg sys_partition.fex > dragon.log 2>&1
  local rc=$?
  echo "== $name dragon rc=$rc =="
  tail -5 dragon.log
  ls -la *.img 2>/dev/null
  return $rc
}

echo "===== A. baseline: official rootfs ====="
build_pack base "$SRC/rootfs-ubifs.fex" /home/hxk/project/T113/r6pack_base
if [ -f /home/hxk/project/T113/r6pack_base/*.img ]; then :; fi
B=$(ls /home/hxk/project/T113/r6pack_base/*.img 2>/dev/null | head -1)
if [ -n "$B" ]; then
  echo "baseline img: $B"; sha256sum "$B" "$OFFICIAL_IMG"
else
  echo "baseline img not produced"
fi

echo "===== B. modified rootfs (fbcast + fixed key) ====="
build_pack cast /home/hxk/project/T113/r6root_new.ubifs /home/hxk/project/T113/r6pack_cast
C=$(ls /home/hxk/project/T113/r6pack_cast/*.img 2>/dev/null | head -1)
if [ -n "$C" ]; then
  echo "cast img: $C"; cp -f "$C" "$OUT_IMG"; sha256sum "$C" "$OUT_IMG"
else
  echo "cast img not produced"
fi
