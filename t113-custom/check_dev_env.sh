#!/bin/bash
# 开发环境自检：SDK 组件、交叉工具链、构建产物、overlay、烧录工具、FEL 状态
SDK="${T113_SDK:-/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5}"
CUSTOM="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL_GCC="$SDK/out/toolchain/gcc-linaro-5.3.1-2016.05-x86_64_arm-linux-gnueabi/bin/arm-linux-gnueabi-gcc"
BR_GCC="$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host/bin/arm-linux-gnueabi-gcc"
CLI="/mnt/d/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/openixcli.exe"
FAIL=0
ok()  { echo "  [OK] $1"; }
bad() { echo "  [!!] $1"; FAIL=$((FAIL+1)); }

echo "== 系统"
echo "  $(uname -srm) | $(nproc) vCPU | $(free -m | awk '/^Mem:/{print $2}') MiB RAM"

echo "== SDK: $SDK"
for d in \
  kernel/linux-5.4 \
  buildroot/buildroot-201902 \
  buildroot/t113_i_dshanpi_mcorew_overlay \
  device/config/chips/t113_i/configs/dshanpi_mcorew \
  out/t113_i/kernel/build/.config \
  out/t113_i/dshanpi_mcorew/buildroot/buildroot/host \
  out/t113_i/dshanpi_mcorew/buildroot/buildroot/target \
  out/t113_i/dshanpi_mcorew/buildroot/buildroot/staging; do
  if [ -e "$SDK/$d" ]; then ok "$d"; else bad "缺少 $d"; fi
done

echo "== 交叉工具链"
if [ -x "$KERNEL_GCC" ]; then
  ok "内核: $("$KERNEL_GCC" --version | head -1)"
else
  bad "内核工具链不存在: $KERNEL_GCC"
fi
if [ -x "$BR_GCC" ]; then
  ok "用户态: $("$BR_GCC" --version | head -1)"
else
  bad "buildroot 工具链不存在: $BR_GCC"
fi

echo "== overlay 源（$CUSTOM/debug-overlay）"
if bash "$CUSTOM/sync_overlay.sh" >/tmp/t113_sync_check.log 2>&1; then
  # sync_overlay 会真正复制一次，等价于同步，无害
  sed 's/^/  /' /tmp/t113_sync_check.log
else
  sed 's/^/  /' /tmp/t113_sync_check.log
  bad "overlay 语法/同步检查失败"
fi

echo "== 现有镜像"
ls -lt "$CUSTOM"/out/*.img 2>/dev/null | head -5 | sed 's/^/  /' || true
RAW="$SDK/out/t113_i_linux_dshanpi_mcorew_uart0.img"
if [ -f "$RAW" ]; then
  echo "  SDK 最近产物: $(stat -c '%y  %s B' "$RAW")"
  echo "  sha256: $(sha256sum "$RAW" | awk '{print $1}')"
else
  bad "SDK 尚无打包产物 $RAW"
fi

echo "== 烧录工具"
if [ -x "$CLI" ]; then
  ok "openixcli: $CLI"
  SCAN="$(timeout 20 "$CLI" scan 2>&1 || true)"
  LOC="$(echo "$SCAN" | grep -oE 'libusb:[0-9]+:[0-9]+' | head -1)"
  if [ -n "$LOC" ]; then
    ok "FEL 设备在线: $LOC"
  else
    bad "未发现 FEL 设备（板子未在 FEL，或重启后未进入『按 7 禁用驱动强制签名』启动）"
  fi
else
  bad "openixcli 不存在: $CLI"
fi

echo
if [ $FAIL -eq 0 ]; then
  echo "==== 环境自检全部通过 ===="
else
  echo "==== 环境自检有 $FAIL 项异常（见上 [!!]） ===="
fi
exit $FAIL
