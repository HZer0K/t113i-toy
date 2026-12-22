#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
echo "--- logs build12/build13 etc ---"
ls -la /home/hxk/project/T113/logs/ | grep -E "build12|pack11|build10|build11"
echo "--- build12 head/tail ---"
if [ -f /home/hxk/project/T113/logs/build12.log ]; then
  echo "lines=$(wc -l < /home/hxk/project/T113/logs/build12.log)"
  grep -n -iE "S01diag|overlay|cp |rootfs|tar|mkfs|ubifs|error|ERROR" /home/hxk/project/T113/logs/build12.log | tail -40
fi
echo "--- pack11 references to rootfs ---"
grep -n -iE "rootfs|ubifs|FilePath|FileLength" /home/hxk/project/T113/logs/pack11.log | head -35
echo "--- images dir ---"
find "$S/out/t113_i/dshanpi_mcorew" -maxdepth 5 -iname "*rootfs*" -printf "%TY-%Tm-%Td %TH:%TM %10s %p\n" 2>/dev/null | head -20
echo "--- target mnt/tf ---"
T=$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target
ls -la "$T/mnt/" "$T/mnt/tf" 2>&1
echo "--- rootfs overlay root dirs ---"
ls -la "$S/out/t113_i/dshanpi_mcorew/buildroot/buildroot/" | head
