# DshanPI mCore-T113iW 无屏（Headless）Tina5 定制与调试教程

> 适用对象：拿到 **百问网 DshanPI mCore-T113iW DevKit（核心板 mCoreT113-iW V1.0 + 底板 TEST PLUS V1.1）**，希望把一块全志 T113-i 开发板从「空 SPI NAND、无屏、无串口排针」做成「一根 Type-C 连电脑即可登录 / 能用 WiFi 热点 SSH / 能烧录调试」的开发者。
>
> 本文所有脚本与产物均在 `D:\Coding\Agent\Linux\t113-custom\` 中，可作为复现模板。

---

## 1. 硬件与环境速览

### 1.1 硬件事实（踩坑前先记住）

| 项目 | 说明 |
|---|---|
| SoC | Allwinner T113-i（`sun8iw20p1`，双核 A7 + RISC-V） |
| 核心板 | mCoreT113-iW V1.0：512 MiB DRAM + Winbond **W25N02KV 256 MiB SPI NAND** |
| 底板 | TEST PLUS V1.1；**无板载 USB 转串口**；无屏/无 LT9611 HDMI 模块不影响本方案 |
| 供电 | **12V DC**（DC 座）；只插 Type-C 无法稳定运行 |
| 调试口 | ① USB0 OTG（Type-C）可做 FEL 烧录 + USB gadget；② **UART0 只在 Type-C 的 SBU1/SBU2 上，普通线取不出** |
| 可借用的串口 | UART2/3 只引到板载 LED，见 1.2 |
| 网口 | RTL8211F + GMAC；**默认内核未启 `CONFIG_STMMAC_ETH`，网口不通**，本阶段不要依赖它 |
| 无线 | AIC8800D80（模块 `aic8800_bsp` + `aic8800_fdrv`，Linux 5.4 下出 `wlan0`） |
| 空片行为 | SPI NAND 为空时上电直接进 **FEL**（`VID_1f3a:efe8`） |

### 1.2 板载「可编程」LED 与 UART 引脚的对应（关键资源）

原理图上 16 颗绿色 LED 的阴极分别挂在 UART/PWM/GPIO 上，经 2.2 kΩ 电阻上拉到 3.3V，**低电平点亮、电流约 0.6 mA（很暗，属正常）**。丝印不印 LED 位号，位置在 **TF 卡槽右侧、DC 座下方、安装孔旁的竖排灯列**，最下方常亮的那颗是电源灯 LED24。

| 位号 | 网络 | SoC 引脚 | GPIO 号 | 可复用为 |
|---|---|---|---|---|
| LED26 | UART2_TX | PB0 | 32 | GPIO 输出 / ttyS2 发送 |
| LED18 | UART2_RX | PB1 | 33 | GPIO 输出 / ttyS2 接收 |
| LED25 | UART3_RX | PB6 | 38 | GPIO 输出 / ttyS3 接收 |
| LED17 | UART3_TX | PB7 | 39 | GPIO 输出 / ttyS3 发送 |

**用法要点**：
- 把对应 UART 驱动 unbind（或 DTS 关掉）后 `echo N > /sys/class/gpio/export`，`direction=out`，**`value=0` 点亮、`value=1` 熄灭**。
- 没有屏幕/串口时，这 4 颗灯就是唯一的「人机界面」。实测 LED26（PB0）与 LED25（PB6）肉眼可见，最可靠。
- 想接 CH340：只能飞线到 LED 阴极焊盘（如 LED26/LED18 对应 PB0/PB1 做 UART2），接 TXD/RXD/GND 三根，电平 3.3V，VCC 不接；CH340 本身插电脑 USB 口，不要插板子 USB-A。更省事的办法是看 **TF 卡日志**（见第 7 节）。

---

## 2. Windows 侧：FEL 驱动与烧录工具

### 2.1 让 Windows 认识 FEL 设备

1. 安装全志官方 USB 烧录驱动（`AllwinnerUSBFlashDeviceDriver`，`usbUDisc`/`USBDrv_AMD64.sys`）。
2. Win11 默认会因 **HVCI / 驱动签名级别** 拦截老驱动（设备管理器代码 3111 / 3076 / 3077 / 3004）。最稳妥的临时方案：
   - 设置 → 恢复 → 高级启动 → 疑难解答 → 高级选项 → **启动设置 → 重启 → 按 `7` 禁用驱动程序强制签名**。
   - 该模式**仅本次启动有效**，电脑重启后需重按一次。
   - Win11 若开了「内存完整性」，也建议关掉。
3. 板子进 FEL 方法：**按住 FEL 键（或短接 FEL）再点按 RESET**，然后松开。设备管理器出现 `USB 设备 (VID_1F3A&PID_EFE8)` 即成功。

> 烧录时一旦开始写，设备会从 FEL 切到 FES 再切回，这是正常流程。烧完最后一行报
> `[ERRO] Flash failed: Failed to open device: Device not found` 是**正常收尾**——板子已重启退出 FEL，前面的分区与 Boot0/Boot1 校验都已是 `[OKAY]`。

### 2.2 LYNX / openixcli 烧录命令

```powershell
$cli = "D:\APP\LYNX\app-0.1.0-rc.17-639332700788616839\bin\openixcli.exe"

# 1) 确认 FEL 在位（返回 libusb:0:4 之类的位置）
& $cli scan

# 2) 烧录整包（--device-location 用 scan 返回的位置）
& $cli flash --device-location libusb:0:4 "D:\Coding\Agent\Linux\t113-custom\out\T113i_diag_v7.img"
```

烧录成功的标志：`MBR`、`boot-resource`、`env`、`env-redund`、`boot`、`rootfs` 以及 `Boot0/Boot1` 全部 `[OKAY] ... verified`，最后打印 `All partitions flashed`。

---

## 3. WSL 编译环境搭建（Ubuntu 24.04）

### 3.1 SDK 获取与目录

- 基础 Tina5 SDK：百问网论坛帖子（百度网盘 `1A_HER2QyTk0BIVxOuGoAyQ`，提取码 `n8ii`），三个分卷（`.00`、`.01` 4 GiB + zip 内 `.02`）合并解压。
- 官方 R6 demo 差异包：`T113i_HDMI_R6_DEMO_sdk-diff.tar.gz`（配合官方镜像 `T113i_TEST_PLUS_HDMI_CarPlay_R6_DEMO.img` 做对照）。
- 工作目录（示例）：
  - SDK：`/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`
  - 差异包副本：`/home/hxk/project/T113/t113-sdk-diff`
  - 构建日志：`/home/hxk/project/T113/logs/`
  - Windows 侧工作区：`D:\Coding\Agent\Linux\t113-custom\`

### 3.2 底包缺失与修补清单（不修编不过/打不了包）

| # | 现象 | 修法 |
|---|---|---|
| 1 | 差异包在 Windows 解压后 `board.dts` 软链丢失 | 手动 `ln -s linux-5.4/board.dts device/config/chips/t113_i/configs/dshanpi_mcorew/board.dts` |
| 2 | 底包只有 `chips/t113`，没有 `chips/t113_i/{bin,tools,boot-resource,configs/default}` | `tools`、`boot-resource`、`configs/default` 从 `chips/t113` 复制；`bin/` 补入 bootloader 产物（boot0*/fes1/sboot/u-boot）与底包预置 `optee_sun8iw20p1.bin` 等 |
| 3 | Ubuntu 24.04 glibc 2.39 下 host-fakeroot 1.20.2 编不过（`_STAT_VER` 移除） | 升级 `package/fakeroot` 到 1.32.1（tarball 放 `dl/fakeroot/`） |
| 4 | host-m4 1.4.18 `SIGSTKSZ` 不是常量 | 升级 `package/m4` 到 1.4.19 |
| 5 | Python 3.12 无 `imp`（automake `py-compile` 在 host-libglib2 安装阶段报错） | 写垫片 `/usr/local/lib/python3.12/dist-packages/imp.py`（用 `importlib.util` 实现 `get_tag()`、`cache_from_source()`） |
| 6 | qt5base 5.11.3 在 GCC 13 下 `numeric_limits` 报错 | 给 `qbytearraymatcher.h` 加 `#include <limits>`，固化为 buildroot patch |
| 7 | post-build 缺 `HOST_DIR/.../sysroot/lib/libudev.so.1` | 从 `device/config/rootfs_tar/target-arm-10.3/lib/libudev.so.1*` 复制过去 |
| 8 | `./build.sh pack` 找不到 32 位工具 / 缺 busybox | `sudo apt install libc6:i386 lib32z1 libstdc++6:i386 libgcc-s1:i386 busybox`（pack 用 `unix2dos`） |
| 9 | pack 报 `can not found kernel.its` | 正常，自动回退 `boot.fex=boot.img` + `kernel.fex=uImage`，可忽略 |

其它 WSL 依赖：`python-is-python3 device-tree-compiler` 等（`sudo apt`）。WSL 无外网时 pip 装包容易卡死；渲染 PDF 图用 `gs -sDEVICE=png16m -r350`，中文字体 `/mnt/c/Windows/Fonts/msyh.ttc`。

### 3.3 第一次完整构建

```bash
cd /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
./build.sh autoconfig -o buildroot -i t113_i -b dshanpi_mcorew -n default -k linux-5.4
./build.sh bootloader     # 一般只需一次 / 改了 u-boot、boot0 才需要
./build.sh                # 增量：内核 + buildroot + 打包 rootfs
./build.sh pack           # 生成 out/t113_i_linux_dshanpi_mcorew_uart0.img
```

产物：`out/t113_i_linux_dshanpi_mcorew_uart0.img`（约 144,149,504 字节，36 个内嵌文件）。

**经验**：改 overlay 脚本时走「增量 `./build.sh` → `./build.sh pack`」即可，几十秒到几分钟；只有改内核配置/设备树才需要重编内核（`./build.sh` 会自动判断）。

---

## 4. 定制点：内核、buildroot 与 overlay

### 4.1 内核配置

- 参照 R6 差异包的 `device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4`，确认以下已开启：
  `CONFIG_USB_GADGET=y`、`CONFIG_USB_LIBCOMPOSITE=y`、`CONFIG_USB_CONFIGFS=y`、`CONFIG_USB_CONFIGFS_ACM=y`、`CONFIG_USB_CONFIGFS_RNDIS=y`、`CONFIG_USB_SUNXI_UDC0=y`、`CONFIG_USB_SUNXI_USB_MANAGER=y`。
- 与官方 R6 相比我们只额外加了 **`CONFIG_USB_CONFIGFS_ACM=y`**（原配置只有 `CONFIGFS_SERIAL`，Windows 走 usbser.sys 需要 ACM；RNDIS 是备选）。
- 设备树 `board.dts` 的 `&usbc0`：`usb_port_type = <0>`（device 模式）、`usb_detect_type = <0>`，UDC 节点名 `4100000.udc-controller`（`compatible = "allwinner,sunxi-udc"`）。
- 官方 R6 里的 `usr/bin/m238-adb` 用 configfs 建 adb gadget，是「UDC 存在且 configfs 可用」的旁证。

> ⚠️ 想让网口工作，需要另外启用 `CONFIG_STMMAC_ETH` 与 RTL8211F 相关配置；本阶段未做，所以 `eth0` 静态 IP 也不通，不要拿「网口链路」当启动判据。

### 4.2 buildroot defconfig 追加

`buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig`：

```
BR2_TARGET_GENERIC_ROOT_PASSWD="root"
BR2_PACKAGE_DROPBEAR=y
BR2_PACKAGE_DROPBEAR_DISABLE_REVERSEDNS=y
# BR2_PACKAGE_DROPBEAR_CLIENT is not set
```

### 4.3 overlay 机制（脚本怎么进镜像）

- Tina5 构建会把 `buildroot/t113_i_dshanpi_mcorew_overlay/` 覆盖到 rootfs 根。
- 我们在 Windows 侧维护 `D:\Coding\Agent\Linux\t113-custom\debug-overlay\`，用脚本同步过去并 `chmod 755`：

```bash
# build_v6.sh / build_v7.sh 核心逻辑
O=$S/buildroot/t113_i_dshanpi_mcorew_overlay
SRC=/mnt/d/Coding/Agent/Linux/t113-custom/debug-overlay
for f in S01diag S02gpio-blink S03led-pins S33wifi-ap S35aic8800 \
         S45wireless-selftest S50usb-gadget S55wifi-ap S99diag; do
  cp "$SRC/etc/init.d/$f" "$O/etc/init.d/$f"; chmod 755 "$O/etc/init.d/$f"
  sh -n "$SRC/etc/init.d/$f" || exit 1      # 先做语法检查，省一轮烧录
done
cp "$SRC/etc/inittab" "$O/etc/inittab"
cp "$SRC/etc/network/interfaces" "$O/etc/network/interfaces"
```

- `out/.../buildroot/buildroot/target/etc/init.d/` 是生成 rootfs.ubifs 的直接来源，改完同步后 `md5sum` 对比确认一致再打包。
- **踩坑提醒**：用 PowerShell 从 Windows 写 shell 脚本时务必保持 **LF 换行**、每行独立；早期有脚本被挤成一行/CRLF，在设备上静默报错（比如 `S99diag` 直接语法错），所以构建脚本里加 `sh -n`。

### 4.4 启动顺序（busybox `rcS`）

`/etc/inittab` 的 `::sysinit:/etc/init.d/rcS` 会按文件名顺序执行 `S??*`，`$i start`。我们的脚本排序：

| 脚本 | 作用 |
|---|---|
| `S01diag` | 早期快照；**挂载 FAT32 TF 卡到 `/mnt/tf`** 并写 `t113-diag.log` |
| `S02gpio-blink` | 释放 UART2 引脚、导出 gpio32/33；**LED26 主状态编码器** |
| `S03led-pins` | 释放 UART3 引脚、导出 gpio38/39 并置暗 |
| `S33wifi-ap` | **后台**加载 AIC8800 并起热点 `T113i-Diag`；结果写 `/tmp/wifi-code` |
| `S35aic8800` | 空操作（避免重复/乱序 insmod） |
| `S45wireless-selftest` | 空操作（原厂 station 自测会抢 wlan0） |
| `S50usb-gadget` | 建 configfs CDC-ACM gadget，结果写 `/tmp/usb-code` |
| `S55wifi-ap` | 空操作（已被 S33 取代） |
| `S99diag` | 晚期全量快照，汇总日志到 TF 卡并写 `DONE.TXT` |

同步顺序很重要：`S33wifi-ap` 仅启动后台子 shell 就返回，**不得阻塞 `S50`**；这点在 v5→v6 专门修过（v5 前台 insmod 若卡住会让 S50 永远不跑）。

---

## 5. USB Gadget over Type-C（configfs 最小实现）

目标：Type-C 接电脑后，Windows 出现一个 USB 串口（CDC-ACM），`/dev/ttyGS0` 直接给 root shell；可选的 RNDIS 网卡 `usb0=192.168.7.1/24`。以下是最小 ACM 版本（`S50usb-gadget` 核心），可用于任何 Linux 4.9+ 的 configfs gadget：

```sh
#!/bin/sh
# 前提：/sys/kernel/config 是 configfs 挂载点；/sys/class/udc 存在控制器
mount -t configfs none /sys/kernel/config 2>/dev/null
G=/sys/kernel/config/usb_gadget/t113
mkdir -p "$G"; cd "$G"
echo 0x1d6b > idVendor      # Linux Foundation
echo 0x0104 > idProduct
echo 0x0100 > bcdDevice
echo 0x0200 > bcdUSB

mkdir -p strings/0x409
echo "T113I-0001"     > strings/0x409/serialnumber
echo "Allwinner"      > strings/0x409/manufacturer
echo "T113i Headless" > strings/0x409/product

mkdir -p configs/c.1/strings/0x409
echo "acm" > configs/c.1/strings/0x409/configuration

mkdir -p functions/acm.usb0
ln -s functions/acm.usb0 configs/c.1/acm.usb0

UDC=$(ls /sys/class/udc | head -n1)
echo "$UDC" > UDC          # ★ 绑定点：写不进去/卡住 = 问题所在

# 绑定成功后：usb0 网卡（可选）+ ttyGS0 shell
ip link set usb0 up 2>/dev/null
ip addr add 192.168.7.1/24 dev usb0 2>/dev/null
[ -c /dev/ttyGS0 ] && setsid sh -c 'exec sh </dev/ttyGS0 >/dev/ttyGS0 2>&1' &
```

要点与排错：
- **UDC 名不要写死**：用 `ls /sys/class/udc` 取第一个；本板期望是 `4100000.udc-controller`。
- **RNDIS 版**（`functions/rndis.usb0` + OS descriptor + `configs/c.1/acm.usb0` 共存）在 Windows 需要驱动/签名配合，排查期建议先只做 ACM。
- Windows 不认识串口时检查：设备管理器是否有未知设备、是否加载 `usbser.sys`（Win10+ 自带）；用 `Get-PnpDevice | ? InstanceId -match 'VID_1D6B'` 快速确认枚举。
- 禁用开关：`touch /etc/t113-usb-gadget.disabled`，脚本检测到后直接退出，便于回退。
- 常见失败原因：① UDC 驱动未 probe（`/sys/class/udc` 为空）；② `/sys/kernel/config/usb_gadget` 不存在（configfs 未挂载/目录不在 rootfs）；③ `functions/acm.usb0` 创建失败（内核未开 `CONFIG_USB_CONFIGFS_ACM`）；④ 写 `UDC` 返回错误或被 `usb_manager`/其他 gadget 占用；⑤ 绑定成功但主机侧未枚举（USB 线只充电、Type-C 方向/CC 问题、D+/D- 通路、VBUS 检测）。

---

## 6. WiFi 热点（AIC8800，后备登录通道）

设计：开机后在后台 `insmod` AIC8800 两个模块，等 `wlan0` 出现，用 `hostapd -B` 起 5 GHz 热点，`dnsmasq` 发 DHCP，板子 `192.168.53.1`。手机连上后可 `ssh root@192.168.53.1`（root/root）。脚本见 `debug-overlay/etc/init.d/S33wifi-ap`。关键配置：

```
# /tmp/t113-ap/ap.conf
interface=wlan0
driver=nl80211
ctrl_interface=/tmp/t113-ap/ctrl
ssid=T113i-Diag
hw_mode=a
channel=36
ieee80211n=1
wmm_enabled=1
wpa=2
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
wpa_passphrase=t113diag2026
```

排查顺序（也是脚本写的结果码）：
1. `/lib/modules/$(uname -r)/`（以及去掉 `+` 后缀的目录）下有没有 `aic8800_bsp.ko`、`aic8800_fdrv.ko`；模块 `vermagic` 必须与当前内核一致。
2. `insmod` 是否成功（`dmesg | tail` 看 firmware / SDIO / USB 报错）。
3. `/sys/class/net/wlan0` 是否出现（模块里是 USB/SDIO 取决于硬件设计；本板 `wlan_busnum=1`）。
4. `hostapd` 是否返回 0（常见错：`rfkill` 没解、信道不支持、`wpa_supplicant`/`dhcpcd` 抢占）。
5. 日志同时写 `/tmp/wifi-ap.log` 与 `/mnt/tf/wifi-ap.log`。

---

## 7. 无屏调试方法论（本项目最有价值的经验）

### 7.1 分层诊断通道（由弱到强）

| 通道 | 可用性 | 说明 |
|---|---|---|
| **LED 闪烁编码** | 始终可用（需先改镜像） | 用已确认可见的 LED26/LED25 传数字；一次只能看「闪几下」，慢且易看错 |
| **TF 卡日志** | 插 FAT32 卡即得（推荐） | `S01diag` 挂 `/mnt/tf`，所有脚本双写日志 + `S99diag` 导出 `dmesg/lsmod/sysfs`；**最省试错成本** |
| **USB CDC-ACM / RNDIS** | 目标产物 | 通了一根线即终端 + 网络，甚至能 `scp` |
| **WiFi 热点 SSH** | 模块/驱动正常后 | 与 USB 相互独立的第二条数据通道 |
| **UART 飞线 + CH340** | 需要焊/夹 | UART0 在 Type-C SBU（基本不可用）；可复用 LED26/LED18（PB0/PB1=UART2）或 LED25/LED17（PB6/PB7=UART3）阴极 |
| **网口** | 当前不可用 | 内核缺 STMMAC 配置，链路永远 0 bps |

### 7.2 LED 数字编码协议（v6 采用，无 TF 卡时的兜底）

确认可见的 LED 只有 LED26（PB0）和 LED25（PB6）：

- LED25（gpio38）：`S50` 一进入就常亮 → 「USB 脚本已跑到」。
- LED26（gpio32）：主编码器，`S02` 启动后台循环，每轮读 `/tmp/usb-code` 与 `/tmp/wifi-code`：
  - 第一串脉冲 = USB 状态码 A，第二串 = WiFi 状态码 B；每串 **N 下短闪（亮 1s/灭 1s）**，串间长暗 ~7 秒，循环。
  - 码含义（A）：`1` 无 UDC；`2` configfs/usb_gadget 不可用；`3` gadget 目录失败；`4` acm 函数失败；`5` 绑定 UDC 中/失败；`6` 绑定成功；`0` 未到/未定。
  - 码含义（B）：`1` 找不到 .ko；`2` insmod 失败/卡住；`3` 无 wlan0；`4` hostapd 失败/卡住；`5` 热点成功。
- 关键技巧：**在可能卡死的步骤前先写「中间码」**（如写 UDC 前先 `code 5`），如果永远停在 5 就证明是内核 bind 卡住，而不是后面的逻辑错。
- 初始两码皆 0 时 LED26 常亮（表示到了 S02 但脚本还没给结果）。

### 7.3 TF 卡日志布局（v7）

将 TF 卡格式化为 **FAT32**（exFAT/NTFS 挂不上；注意卡可能显示为 `/dev/mmcblk0p1` 或整卡 `/dev/mmcblk0`，`S01diag` 两个都试）。开机后卡根目录会出现：

| 文件 | 内容 |
|---|---|
| `t113-diag.log` | 早期 + 晚期快照（cmdline、uname、mounts、gadget 树、net、dmesg tail…） |
| `usb-gadget.log` | S50 全过程日志（含 UDC 列表、每步 code、bind rc、dmesg 片段） |
| `wifi-ap.log` | WiFi 后台任务日志（release、modules 目录、insmod、wlan0、hostapd） |
| `dmesg-full.txt` / `dmesg-usb.txt` / `dmesg-wifi.txt` | 完整/相关内核日志 |
| `lsmod.txt`、`gpio-blink.log`、`led-pins.log` | 模块与 GPIO 导出结果 |
| `DONE.TXT` | 出现即说明 `S99diag` 已跑完，可以拔卡 |

拔卡前先断电再拔（或至少 `sync` 后等几秒），把卡插电脑直接读文本即可。

### 7.4 镜像迭代版本管理

- 每次改动生成新文件名 `T113i_diag_vN.img` 并记录 `sha256sum` 到日志里（避免烧错旧包）。
- 烧录日志（`flash*.log`）、监控日志（`watch*.log`）与镜像放同目录，方便回溯。
- 脚本改动一律先在 Windows 侧 `debug-overlay/` 改，再用 `build_vN.sh` 同步 + `sh -n` 语法检查 + md5 核对 + pack。

---

## 8. 从零复现本方案（Checklist）

1. **Windows**：按 7 禁用驱动强制签名启动；装全志 FEL 驱动；`openixcli scan` 能列出 FEL。
2. **WSL**：解压 SDK 到 `/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`；应用 R6 差异包；按 3.2 修好 9 个坑。
3. **定制**：内核 `config-5.4` 加 `CONFIG_USB_CONFIGFS_ACM=y`；buildroot defconfig 加 dropbear + root 密码；`chips/t113_i` 目录补齐。
4. **overlay**：把 `debug-overlay/` 下 9 个脚本 + `inittab` + `network/interfaces` 同步到 `buildroot/t113_i_dshanpi_mcorew_overlay/`。
5. **构建**：`./build.sh` → `./build.sh pack` → 复制并记录 `sha256`。
6. **准备 TF 卡**：FAT32、空白即可；插板子 TF 槽。
7. **烧录**：按住 FEL 点 RESET → `openixcli flash` → 等 verify OK → 上电/重启。
8. **取日志**：等 60s → 断电 → 拔卡插电脑读 `DONE.TXT`、`usb-gadget.log`、`wifi-ap.log`、`dmesg-full.txt`。
9. **按码/日志定位**：USB 看 `/sys/class/udc`、configfs 树、bind rc、dmesg 的 `udc/sunxi_usb/gadget`；WiFi 看模块存在性、insmod 报错、wlan0 是否出现、hostapd rc。

---

## 9. 常见问题速查（FAQ）

| 现象 | 判断/处理 |
|---|---|
| 烧录末尾 `Failed to open device: Device not found` | 正常，设备已重启退出 FEL，前面全是 `[OKAY]` |
| 重启后电脑完全没有新 USB 设备 | 先确认板子是否真进系统：看 LED26 是否按脚本闪（或 TF 卡有 `DONE.TXT`）；再看 gadget 日志 |
| 设备管理器 FEL 设备感叹号 39/31xx | 不在「禁用驱动强制签名」启动状态；重启按 7 |
| 板子只有电源灯亮、没有任何闪烁 | 卡在 Boot0/U-Boot/内核/挂载 rootfs，不在 S50；查 `diag-early.log` / 重新烧录并核对 rootfs |
| 看到 LED 闪但很弱 | 正常，2.2 kΩ 限流约 0.6 mA；贴近看/遮光看 |
| 找不到 LED18/LED26 | 丝印不印位号；它们在 TF 卡槽右侧、DC 座下方竖排灯列；电源灯在最下面常亮 |
| 网口一直 0 bps | 预期：内核未开 STMMAC；不要用网口判断系统是否启动 |
| 热点搜不到 | 看 TF 的 `wifi-ap.log`：模块找不到/insmod 失败/无 wlan0/hostapd 失败，各有对应码 |
| CH340 接上没反应 | 只能接 LED 阴极焊盘（不是排针）；TXD/RXD 交叉、共地、3.3V 电平；或干脆用 TF 卡日志 |
| 脚本改了没生效 | 检查：是否同步到 `buildroot/t113_i_dshanpi_mcorew_overlay`、是否 `chmod 755`、是否 LF 换行、`target/etc/init.d/` md5 是否一致、是否忘了重新 pack |

---

## 10. 关键文件索引

| 路径 | 说明 |
|---|---|
| `D:\Coding\Agent\Linux\t113-custom\debug-overlay\` | 源 overlay（脚本 + inittab + interfaces） |
| `t113-custom/build_v7.sh` / `pack_v6.sh` | 同步 overlay + 构建 + 校验 + 打包脚本模板 |
| `t113-custom\out\T113i_diag_v*.img` | 各版本镜像（见 `PROGRESS.md` 的 sha256 表） |
| `t113-custom\led18_led26_marked.png` / `led_col_marked.png` | 原理图 LED 位号与板子灯列标注图 |
| `t113-custom\flash*.log` / `watch*.log` | 烧录与枚举监控日志 |
| `t113-custom\README.md` | 最早的 SDK 修补与构建笔记 |
| `t113-custom\PROGRESS.md` | 本项目实施进展、版本演进与当前阻塞点 |
