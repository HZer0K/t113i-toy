#!/bin/bash
# 用 openixcli 烧录镜像（WSL 调用 Windows 侧 openixcli.exe）
# 用法: flash_img.sh <镜像路径> [--yes]
#   镜像路径支持 WSL 路径 /mnt/d/... 或 Windows 路径 D:\...
set -u

CLI="/mnt/d/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/openixcli.exe"
IMG="${1:-}"
YES=0
[ "${2:-}" = "--yes" ] && YES=1

if [ -z "$IMG" ]; then
  echo "用法: flash_img.sh <镜像 .img> [--yes]"
  exit 2
fi
if [ ! -x "$CLI" ]; then
  echo "[ERR] 找不到 openixcli: $CLI"
  exit 1
fi

# 转成 Windows 路径（openixcli 是 Windows exe）
case "$IMG" in
  /mnt/*) WINIMG="$(wslpath -w "$IMG")" ;;
  *)
    if [ -f "$IMG" ]; then WINIMG="$(wslpath -w "$IMG")"; else WINIMG="$IMG"; fi ;;
esac
if [ ! -f "$IMG" ]; then
  echo "[ERR] 镜像不存在: $IMG"
  exit 1
fi

SCAN="$(timeout 20 "$CLI" scan 2>&1 || true)"
LOC="$(echo "$SCAN" | grep -oE 'libusb:[0-9]+:[0-9]+' | head -1)"
if [ -z "$LOC" ]; then
  echo "$SCAN"
  echo "[ERR] 未发现 FEL 设备（VID_1f3a:efe8）。检查："
  echo "  1) 板子供电 12V，按住 FEL 再点按 RESET 进入 FEL；"
  echo "  2) 电脑重启后需重新进入『高级启动 → 启动设置 → 按 7 禁用驱动程序强制签名』，否则驱动代码 39。"
  exit 1
fi
echo "[OK] FEL 位置: $LOC"
echo "[OK] 镜像: $WINIMG ($(stat -c %s "$IMG") B)"
echo "[OK] sha256: $(sha256sum "$IMG" | awk '{print $1}')"
if [ "$YES" != 1 ]; then
  read -r -p "开始烧录? [y/N] " a
  case "$a" in y|Y) ;; *) echo "已取消"; exit 1 ;; esac
fi

"$CLI" flash --device-location "$LOC" "$WINIMG"
RC=$?
echo "[DONE] openixcli rc=$RC（末尾 'Device not found' 属正常收尾；以各分区 [OKAY] verified 为准）"
exit $RC
