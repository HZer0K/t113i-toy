#!/bin/bash
# 语法检查 debug-overlay 脚本并同步到 SDK buildroot overlay（可在 Windows 侧编辑，本脚本在 WSL 执行）
set -euo pipefail

SDK="${T113_SDK:-/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5}"
CUSTOM="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$CUSTOM/debug-overlay"
DST="$SDK/buildroot/t113_i_dshanpi_mcorew_overlay"

if [ ! -d "$SRC" ]; then
  echo "[FAIL] 找不到 overlay 源目录: $SRC"
  exit 1
fi
if [ ! -d "$DST" ]; then
  echo "[FAIL] 找不到 SDK overlay 目标: $DST"
  exit 1
fi

# 1) CRLF 检查（Windows 侧编辑容易带入 CR）
crlf="$(grep -rlI $'\r' "$SRC" 2>/dev/null || true)"
if [ -n "$crlf" ]; then
  echo "[FAIL] debug-overlay 中存在 CRLF 文件（请改成 LF）:"
  echo "$crlf"
  exit 1
fi

# 2) sh -n 语法检查
for f in "$SRC"/etc/init.d/*; do
  if ! sh -n "$f"; then
    echo "[FAIL] 语法错误: $f"
    exit 1
  fi
done
echo "[OK] sh -n 语法检查通过（$(ls "$SRC"/etc/init.d | wc -l) 个脚本）"

# 3) 同步到 SDK overlay
mkdir -p "$DST/etc/init.d" "$DST/etc/network"
for f in "$SRC"/etc/init.d/*; do
  install -m 755 "$f" "$DST/etc/init.d/$(basename "$f")"
done
[ -f "$SRC/etc/inittab" ] && install -m 644 "$SRC/etc/inittab" "$DST/etc/inittab"
[ -f "$SRC/etc/network/interfaces" ] && install -m 644 "$SRC/etc/network/interfaces" "$DST/etc/network/interfaces"
echo "[OK] 已同步到 $DST"
