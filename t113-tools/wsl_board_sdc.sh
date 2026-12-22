#!/bin/bash
S=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
B="$S/device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts"
echo "=== board.dts sdc0 / mmc refs ==="
grep -n -E "sdc0|sdc1|sdc2|mmc|PF6|card" "$B" | head -40
echo "=== section around &sdc0 or sdc0 ==="
L=$(grep -n -E "&sdc0|sdc0[[:space:]]*\{" "$B" | head -1 | cut -d: -f1)
echo "L=$L"
if [ -n "$L" ]; then sed -n "$((L-2)),$((L+45))p" "$B"; fi
echo "=== aliases in dtsi/board ==="
grep -n -A 12 "aliases" "$B" | head -25
echo "=== uboot boot cmd / bootargs ==="
grep -rn -E "bootargs|console=|root=|ubi|mtdparts" "$S/device/config/chips/t113_i/configs/dshanpi_mcorew/"* 2>/dev/null | grep -v '\.dtb\|Binary' | head -25
echo "=== env.cfg in pack_out ==="
cat "$S/out/t113_i/dshanpi_mcorew/pack_out/env.cfg" 2>/dev/null | tr -d '\r' | grep -v '^#' | grep -v '^$' | head -40
