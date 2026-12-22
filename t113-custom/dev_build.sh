#!/bin/bash
# T113-i 开发构建一体化脚本（在 WSL 中运行；VS Code 默认构建任务/Ctrl+Shift+B 调用）
# 用法: dev_build.sh [tag] [--no-sync] [--no-pack] [--only-pack]
#   tag         输出镜像名后缀，默认 dev -> t113-custom/out/T113i_<tag>.img
#   --no-sync   跳过把 debug-overlay 同步到 SDK buildroot overlay
#   --no-pack   只编译，不打包
#   --only-pack 只打包并导出镜像（不编译）
#   -h|--help   显示本说明
set -uo pipefail

SDK="${T113_SDK:-/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5}"
CUSTOM="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="/home/hxk/project/T113/logs"
RAW_IMG="$SDK/out/t113_i_linux_dshanpi_mcorew_uart0.img"
TARGET_ROOT="$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target"

TAG="dev"
SYNC=1
DO_BUILD=1
DO_PACK=1
for a in "$@"; do
  case "$a" in
    --no-sync)   SYNC=0 ;;
    --no-pack)   DO_PACK=0 ;;
    --only-pack) DO_BUILD=0 ;;
    -h|--help)   sed -n '2,8p' "${BASH_SOURCE[0]}"; exit 0 ;;
    -*)          echo "未知参数: $a"; exit 2 ;;
    *)           TAG="$a" ;;
  esac
done

IMG="$CUSTOM/out/T113i_${TAG}.img"
[ -d "$SDK" ] || { echo "[ERR] SDK 不存在: $SDK"; exit 1; }
mkdir -p "$LOG_DIR" "$CUSTOM/out"
cd "$SDK" || exit 1

if [ "$SYNC" = 1 ]; then
  echo "[1/5] 同步 debug-overlay -> SDK buildroot overlay"
  bash "$CUSTOM/sync_overlay.sh" || exit 1
fi

if [ "$DO_BUILD" = 1 ]; then
  echo "[2/5] ./build.sh（日志: $LOG_DIR/dev_${TAG}_build.log）"
  LOG="$LOG_DIR/dev_${TAG}_build.log"
  ./build.sh >"$LOG" 2>&1
  RC=$?
  if [ $RC -ne 0 ]; then
    echo "[ERR] build.sh 失败 rc=$RC，最后 30 行:"
    tail -n 30 "$LOG"
    exit $RC
  fi
  echo "[OK] 编译完成"

  # 校验关键脚本已进入 target rootfs
  if [ "$SYNC" = 1 ] && [ -d "$TARGET_ROOT/etc/init.d" ]; then
    BAD=0
    for f in "$CUSTOM"/debug-overlay/etc/init.d/*; do
      n=$(basename "$f")
      a=$(md5sum "$TARGET_ROOT/etc/init.d/$n" 2>/dev/null | awk '{print $1}')
      b=$(md5sum "$f" | awk '{print $1}')
      if [ "$a" != "$b" ]; then
        echo "[WARN] target 中 $n 与源码不一致（target=$a src=$b）"
        BAD=1
      fi
    done
    [ $BAD -eq 0 ] && echo "[OK] target rootfs 脚本与源码一致"
  fi
else
  echo "[2/5] 跳过编译（--only-pack）"
fi

if [ "$DO_PACK" = 1 ]; then
  echo "[3/5] ./build.sh pack（日志: $LOG_DIR/dev_${TAG}_pack.log）"
  LOGP="$LOG_DIR/dev_${TAG}_pack.log"
  ./build.sh pack >"$LOGP" 2>&1
  RC=$?
  if [ $RC -ne 0 ]; then
    echo "[ERR] pack 失败 rc=$RC，最后 30 行:"
    tail -n 30 "$LOGP"
    exit $RC
  fi
  echo "[4/5] 导出镜像 -> $IMG"
  cp -f "$RAW_IMG" "$IMG" || exit 1
  echo "[5/5] 产物"
  ls -l "$IMG"
  HASH=$(sha256sum "$IMG" | awk '{print $1}')
  echo "sha256=$HASH"
  printf '%s\t%s\t%s\t%s\n' "$(date '+%F %T')" "$TAG" "$(stat -c %s "$IMG")" "$HASH" >> "$CUSTOM/out/BUILD_LEDGER.tsv"
  echo "[DONE] 烧录: bash $CUSTOM/flash_img.sh $IMG"
fi
