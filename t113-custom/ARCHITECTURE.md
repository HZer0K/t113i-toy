# T113-i 系统架构文档（DshanPI mCore-T113iW / TEST PLUS V1.1）

> 适用分支：R6 HDMI demo 基线 + `t113-custom` headless 调试层 · Linux 5.4.61 · Buildroot 2019.02 · Qt 5.11.3
> 编写日期：2026-12-20 · 对应代码：WSL `/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`（底包 + R6 overlay + 本仓库 overlay）
> 关联文档：[TUTORIAL.md](TUTORIAL.md)（环境/复现/排障）、[DEV_ENV.md](DEV_ENV.md)（VS Code 工作区与任务）、[PROGRESS.md](PROGRESS.md)（当前调试进展）、`t113-sdk-diff/README.md`（R6 交付基线）
>
> 图表说明：本文内嵌 **Mermaid** 图，可直接粘贴到 [draw.io](https://app.diagrams.net/)（`Arrange → Insert → Advanced → Mermaid`）或 [Excalidraw](https://excalidraw.com/)（菜单 `Mermaid to Excalidraw`）二次编辑；同内容可编辑源文件在 [`diagrams/`](diagrams/) 目录（`.drawio`，用 draw.io / diagrams.net 打开）。

---

## 目录

1. [系统总览](#1-系统总览)
2. [镜像、分区与启动参数](#2-镜像分区与启动参数)
3. [构建体系与源码叠加关系](#3-构建体系与源码叠加关系)
4. [启动链路（Boot Chain）](#4-启动链路boot-chain)
5. [内核层架构（Linux 5.4.61）](#5-内核层架构linux-5461)
6. [根文件系统与用户态架构](#6-根文件系统与用户态架构)
7. [子系统详解](#7-子系统详解)
8. [无屏调试与取证体系（t113-custom 层）](#8-无屏调试与取证体系t113-custom-层)
9. [当前状态与未决问题](#9-当前状态与未决问题)
10. [二次开发修改指南](#10-二次开发修改指南)
11. [路径速查表](#11-路径速查表)

---

## 1. 系统总览

### 1.1 硬件组成

| 部件 | 规格 / 型号 | 软件对应 | 备注 |
|---|---|---|---|
| SoC | Allwinner T113-i（`sun8iw20p1`）：2×Cortex-A7 + RISC-V C906 / DSP 协处理器 | `kernel/linux-5.4`（ARM32）、`rtos/`（`t113_i_c906` FreeRTOS 工程、`amp_dsp0.bin` / `amp_rv0.bin`） | 协处理器固件走 `dsp0` 分区与 `/lib/firmware` |
| 核心板 | mCoreT113-iW V1.0：512 MiB DRAM + Winbond **W25N02KV** 256 MiB SPI NAND | `MTD_UBI` + `UBIFS` + 厂商 SPI NAND 驱动（`id.c` 补型号） | SPI0 单线读写，24 MHz（R6 基线设定） |
| 底板 | TEST PLUS V1.1（12 V DC 供电） | `device/config/chips/t113_i/configs/dshanpi_mcorew/*` | 无屏、无板载 USB 串口芯片 |
| Wi-Fi / BT | AIC8800D80：**SDIO Wi-Fi**（SDC1）+ **UART1 蓝牙** | 内核模块 `aic8800_bsp.ko` / `aic8800_fdrv.ko` / `aic8800_btlpm.ko`；固件 `/lib/firmware/aic8800d80/` | 控制脚：`wlan_regon=PB12`、`wlan_hostwake=PG10`、`bt_rst_n=PG18`、`bt_wake=PG16`、`bt_hostwake=PG17` |
| 显示 | MIPI DSI 4-lane → **LT9611** 桥 → HDMI 1080p（无板载屏） | `CONFIG_LCD_SUPPORT_TESTPLUS_LT9611`（`testplus_lt9611.c`）+ 用户态 `lt9611ctl`（I2C-2：PD20/21，复位 PE17） | 无 DCS 屏、无背光；桥片寄存器由用户态初始化 |
| 音频 | T113 内部 codec 差分 LINEOUTL/R → U1/U16 **AW8010** → J4/J5 喇叭 | `S47testplus-audio`（amixer）；`SND_SOC_SUNXI_*`、`sun8iw20` codec、i2s0 machine | 功放 SHUTDOWN# 硬件上拉，无 PA 使能 GPIO（`pa-pin-max = <0>`） |
| 有线网 | RTL8211F（GMAC0 / RGMII） | 当前内核 **未启用 STMMAC**，网口不可用 | 不要用网口 0 bps 当作启动判据 |
| USB | USB0 = Device（Type-C，FEL / gadget）；USB1 = Host（EHCI/OHCI） | `sunxi-udc` + `usb_manager`；`sunxi HCD/EHCI/OHCI` | USB0 DTS：`usb_port_type=<0>`（仅 device），`usb_detect_type=<0>` |
| 存储/扩展 | TF 卡（SDC0，PF0~PF5 + 检卡 PF6）、SPI1（PD10~13）、CAN、GPADC、PWM | 内核 MMC/SPI/CAN 驱动 | TF 卡用于 FAT32 诊断日志 |
| 按键/灯 | 4 颗可用 LED 复用自 UART 引脚（见 §8.1）；PD15~PD18 四颗 GPIO LED（`leds` 节点） | `/sys/class/gpio` | 丝印不印位号，位置在 TF 卡槽右侧、DC 座下方竖列 |

### 1.2 引脚 / 复用要点（DTS：`board.dts`）

| 功能 | 引脚 | 说明 |
|---|---|---|
| UART0（Linux console `ttyS0`, 115200） | PB8 TX / PB9 RX | 只引到 USB-C 的 SBU1/SBU2，普通线取不出 |
| UART2 / UART3 | PB0/PB1、PB6/PB7 | 只引到 LED26/LED18、LED25/LED17 阴极（2.2 kΩ 上拉 3V3，低电平点亮） |
| SPI0 NAND | PC2~PC7 | W25N02KV |
| SDC1 Wi-Fi | PG0~PG5 + PG11（CLK_FANOUT1） | `&sdc1` 4-bit、SDIO IRQ |
| TWI2（LT9611） | PD20 SCL / PD21 SDA | 100 kHz；用户态 `lt9611ctl` 使用 `/dev/i2c-2` |
| LT9611 复位 / 中断 | PE17（RST_N 低有效）/ PB10 | 驱动侧只负责复位与 DSI 时序 |
| I2S0 / 内部 codec | 专用模拟输出脚 | `i2s0_mach` + `sun8iw20` codec |
| GMAC0 | PE0~PE15 RGMII + PE16 复位 | 驱动未编入 |

### 1.3 系统分层架构图

```mermaid
flowchart TB
  subgraph ACC["访问 / 调试通道"]
    A1["HDMI 1080p<br/>LT9611"]
    A2["USB0 Device (Type-C)<br/>FEL / ACM / RNDIS / ADB"]
    A3["WiFi AP wlan0<br/>192.168.53.1 / 192.168.7.1"]
    A4["TF 卡 /mnt/tf<br/>诊断日志"]
    A5["UART0 ttyS0<br/>SBU 串口"]
  end

  subgraph APP["用户态应用 (/usr/bin, /etc/init.d)"]
    U1["m238-drive<br/>Qt5 linuxfb 车机主页"]
    U2["t113-discover<br/>BlueZ 发现 + SSP 配对"]
    U3["t113-wireless<br/>AllPlay CarPlay 接收端"]
    U4["t113-hotspot / S33wifi-ap<br/>hostapd + dnsmasq"]
    U5["S47testplus-audio<br/>amixer 音频路由"]
    U6["m238-control / m238-adb<br/>t113-test / m238-lvds-test"]
    U7["调试 overlay 脚本<br/>S01diag / S02gpio-blink / S50usb-gadget / S99diag"]
  end

  subgraph SYS["系统服务与库 (Buildroot rootfs)"]
    S1["busybox init → inittab → rcS → S??*"]
    S2["BlueZ5 / D-Bus"]
    S3["ALSA (libasound) / 全志媒体库<br/>libsdk_player / libsdk_base / cedarx"]
    S4["dropbear / dnsmasq / dhcpcd / wpa_supplicant"]
    S5["Qt 5.11.3 (Core/Gui/Widgets/Network, linuxfb)"]
  end

  subgraph KER["Linux 5.4.61 内核 (sun8iw20p1)"]
    K1["disp2 + testplus_lt9611<br/>DSI 4-lane 输出"]
    K2["sunxi-udc + usb_manager<br/>UDC 4100000.udc-controller"]
    K3["aic8800_bsp / aic8800_fdrv<br/>SDIO WiFi 模块"]
    K4["BT HCI UART1 + rfkill-gpio"]
    K5["sunxi 内部 codec / I2S / ALSA SoC"]
    K6["SPI NAND + MTD/UBI/UBIFS<br/>VFAT / SDC0 TF"]
  end

  subgraph HW["硬件 (mCore-T113iW V1.0 + TEST PLUS V1.1)"]
    H1["T113-i: 2×A7 + C906"]
    H2["512MiB DRAM + 256MiB SPI NAND"]
    H3["AIC8800D80 (SDIO + UART1)"]
    H4["LT9611 DSI→HDMI"]
    H5["AW8010 ×2 功放 J4/J5"]
    H6["RTL8211F / TF / LED / USB"]
  end

  A1 --- U1
  A2 --- U7
  A3 --- U4
  A4 --- U7
  A5 --- S1
  U1 --> S5
  U1 --> S2
  U1 --> U2
  U1 --> U3
  U2 --> S2
  U3 --> S3
  U3 --> U4
  U5 --> S3
  U7 --> S1
  U4 --> K3
  U3 --> K3
  S1 --> S2
  S1 --> S4
  S4 --> K3
  S5 --> K1
  S3 --> K5
  U7 --> K2
  K1 --> H4
  K2 --> H1
  K3 --> H3
  K4 --> H3
  K5 --> H5
  K6 --> H2
  H1 --- H2
```

> draw.io 源文件：[diagrams/01-system-architecture.drawio](diagrams/01-system-architecture.drawio)

---

## 2. 镜像、分区与启动参数

### 2.1 SPI NAND 分区（`device/config/chips/t113_i/configs/dshanpi_mcorew/sys_partition.fex`）

| 分区 | 大小（512 B 扇区） | 约 | 镜像文件 | 用途 |
|---|---|---|---|---|
| MBR | 252 | 126 KiB | — | 全志分区表 |
| `boot-resource` | 34272 | 16.7 MiB | `boot-resource.fex` | 开机 logo / 启动资源 |
| `env` | 504 | 252 KiB | `env.fex` | U-Boot 环境变量（含 `bootargs` 模板） |
| `env-redund` | 504 | 252 KiB | `env.fex` | 冗余环境 |
| `boot` | 20160 | 9.8 MiB | `boot.fex` | 内核 uImage + DTB（boot.img） |
| `rootfs` | 191520 | 93.5 MiB | `rootfs-ubifs.fex` | UBIFS 根文件系统（`ubi0_5`） |
| `dsp0` | 2016 | 1 MiB | `amp_dsp0.fex`（可选） | 协处理器固件 |
| `private` | 2016 | 1 MiB | — | 私有数据 |
| `UDISK` | 剩余 | — | — | 用户数据区（MTD UBI 用户卷或裸区） |

### 2.2 启动参数（`buildroot/env.cfg`，pack 实际使用这一份）

| 变量 | 值 | 含义 |
|---|---|---|
| `console` | `ttyS0,115200` | 内核 console；v4 起不再用 `ttyS2` 做 console（避免与 LED GPIO 冲突） |
| `nand_root` / `rootfstype` | `ubi0_5` / `ubifs,rw` | UBIFS 根分区只读镜像 + 运行时 rw |
| `init` | `/init` | busybox init（`/init -> bin/busybox`） |
| `loglevel` / `cma` | `8` / `48M` | 日志级别 / CMA 大小（视频解码用） |
| `mtd_name` | `sys` | UBI 挂在 MTD 分区名 |
| `bootcmd` | `run setargs_nand boot_normal` | U-Boot 默认从 NAND 读 `boot` 分区 `bootm` |
| `setargs_nand` | 展开为 `bootargs ... root=${nand_root} rootfstype=${rootfstype} ...` | kernel cmdline 模板 |

> 开机后板端可用 `/proc/cmdline` 核对实际生效值。固件是整包 `out/t113_i_linux_dshanpi_mcorew_uart0.img`（≈138 MiB，`build.sh pack` 生成），经 FEL+FES 由 `openixcli flash` 写入。

---

## 3. 构建体系与源码叠加关系

### 3.1 SDK 目录结构

| 路径（相对 `$SDK = /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`） | 角色 |
|---|---|
| `build.sh`、`build/mkcommon.sh`、`build/mkcmd.sh` | 顶层构建入口：`autoconfig` / `bootloader` / `menuconfig` / 默认编译 / `pack` |
| `brandy/brandy-2.0/`（`spl-pub`、`u-boot-2018`） | Boot0（SPL）与 U-Boot 2018 |
| `kernel/linux-5.4/` | 内核源码（5.4.61），AIC8800 驱动、disp2、testplus_lt9611 等在此 |
| `kernel/linux-5.4/out → ../../out/t113_i/kernel/build` | 内核 out-of-tree 构建目录（`.config`、`include/generated` 等） |
| `buildroot/buildroot-201902/` | Buildroot；`configs/sun8iw20p1_testplus_hdmi_defconfig`、`board/m238hvn03-lvds/`、`output/..` 在 `out/` |
| `buildroot/t113_i_dshanpi_mcorew_overlay/` | 第一层 rootfs overlay（我们的调试脚本放在这里） |
| `device/config/chips/t113_i/configs/dshanpi_mcorew/` | 板级配置：`board.dts`、`uboot-board.dts`、`linux-5.4/config-5.4`、`buildroot/env.cfg`、`sys_partition.fex`、`BoardConfig.mk`、`bsp/` |
| `device/config/chips/t113_i/bin/` | 预置 bin：`boot0_*`、`fes1`、`u-boot`、`sboot`、`optee`、`amp_*` |
| `device/config/chips/t113_i/configs/default/` | 通用打包配置（`image.cfg` 等，从 `t113` 复制补齐） |
| `rtos/`、`platform/`、`bsp/`、`prebuilt/`、`tools/` | 协处理器 RTOS、厂商平台层、固件、预置工具 |
| `out/toolchain/gcc-linaro-5.3.1-2016.05-x86_64_arm-linux-gnueabi/` | 内核 / U-Boot 交叉工具链（GCC 5.3.1） |
| `out/t113_i/kernel/build/` | 内核构建产物：`arch/arm/boot/Image`、`zImage`、`uImage`、`*.ko`、`System.map` |
| `out/t113_i/dshanpi_mcorew/buildroot/buildroot/{host,target,staging,images}` | Buildroot 输出：`host/bin/arm-linux-gnueabi-gcc`（GCC 7.3.1）、`target/` 暂存 rootfs、`staging/` sysroot |
| `out/t113_i_linux_dshanpi_mcorew_uart0.img` | 最终整机镜像 |

### 3.2 三层源码叠加（谁覆盖谁）

```mermaid
flowchart LR
  subgraph BASE["① 公开底包 Tina5 SDK (17G)"]
    B1["kernel/linux-5.4 原始<br/>buildroot-2019.02 原始<br/>device 默认配置"]
  end
  subgraph R6["② R6 差异包 t113-sdk-diff/overlay (267 文件)"]
    R1["apply_overlay.sh 覆盖/新增：<br/>aic8800 驱动、testplus_lt9611.c、spinand id.c<br/>board.dts/env.cfg/分区表、m238hvn03-lvds/ 用户态源码<br/>buildroot dl 缓存、qt5 补丁、aic8800 固件、rtos c906"]
  end
  subgraph CUS["③ t113-custom（本项目热改动）"]
    C1["debug-overlay 脚本（sync_overlay.sh 覆盖进<br/>buildroot/t113_i_dshanpi_mcorew_overlay）<br/>config-5.4 加 CONFIG_USB_CONFIGFS_ACM=y<br/>defconfig 加 dropbear/root 密码<br/>env.cfg console=ttyS0"]
  end
  BASE --> R6 --> CUS
  CUS --> OUT["out/ 构建产物<br/>+ build.sh pack → 整机 img"]
```

**R6 差异包覆盖的源码位置（`t113-sdk-diff/overlay/`，由 `./scripts/apply_overlay.sh "$SDK"` 应用）**

| 子目录 | 覆盖内容 |
|---|---|
| `overlay/brandy/` | `u-boot-2018/configs/sun8iw20p1_auto_t113_i_defconfig`、soc-system.dts |
| `overlay/kernel/linux-5.4/drivers/` | `net/wireless/aic8800/*`（bsp/fdrv/btlpm/btusb）、`mtd/awnand/spinand/physic/id.c`（W25N02KV）、`pwm/pwm-sunxi-group.c`、`video/.../disp2/.../de_dsi.c`、`de_lcd_sun50iw10.c`、`disp_al.c`、`lcd/testplus_lt9611.c`、`lcd/panels.c` |
| `overlay/buildroot/buildroot-201902/board/m238hvn03-lvds/` | 用户态全部自研代码：`cockpit/drive.cpp`（Qt 主页）、`wireless/*`（CarPlay 接收端/discover/适配脚本）、`projection.cpp`、`lt9611ctl.c`、`t113-timeout.c`、`m238-fb-bars.c`、`post-build.sh`、`rootfs-overlay/`（S98/S99/S32/S47/S25 及 `m238-*`、`t113-*` 脚本） |
| `overlay/buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig` | 测试板 buildroot 配置 |
| `overlay/buildroot/buildroot-201902/package/qt5/...`、`dl/*` | Qt5 补丁与离线 tarball（dejavu、qt5quickcontrols2、squashfs、jpeg-turbo 等） |
| `overlay/buildroot/t113_i_dshanpi_mcorew_overlay/` | `etc/profile.d/qt5.sh`、`etc/wpa_supplicant.conf`、`usr/bin/qt5-smoke-test` 等基础文件（我们的调试脚本覆盖同名 `etc/init.d/*`） |
| `overlay/device/config/chips/t113_i/configs/dshanpi_mcorew/` | `board.dts`、`uboot-board.dts`、`config-5.4`、`env.cfg`、`sys_partition.fex`、`BoardConfig.mk`、`sys_config.fex`、`quick_config.json`、`buildroot/*` |
| `overlay/platform/allwinner/wireless/firmware/aic8800/aic8800d80/` | 固件：`fmacfw_8800d80_u02.bin`、`lmacfw_rf_8800d80_u02.bin`、`fw_adid/patch/patch_table`、`aic_userconfig_8800d80.txt` |
| `overlay/rtos/lichee/rtos/projects/t113_i_c906/dshanpi_mcorew/` | C906 FreeRTOS 工程（`amp_dsp0.bin` 来源） |

**本项目（`t113-custom`）相对「底包 + R6」的全部增量**

| # | 改动 | 位置 |
|---|---|---|
| 1 | 内核 `CONFIG_USB_CONFIGFS_ACM=y`（原只有 SERIAL） | `device/config/.../linux-5.4/config-5.4`（及生成的 `out/t113_i/kernel/build/.config`） |
| 2 | buildroot `BR2_TARGET_GENERIC_ROOT_PASSWD="root"`、`BR2_PACKAGE_DROPBEAR=y`（关闭 reversedns） | `buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig` |
| 3 | 调试 overlay 脚本（S01/S02/S03/S33/S35/S45/S50/S55/S99、inittab、network/interfaces） | `t113-custom/debug-overlay/` → `sync_overlay.sh` → `buildroot/t113_i_dshanpi_mcorew_overlay/etc/` |
| 4 | 补齐底包缺件：`board.dts` 软链，`chips/t113_i/{bin,configs/default,tools,boot-resource}`，`env.cfg` | `device/config/chips/t113_i/` |
| 5 | Ubuntu 24.04 编译适配：fakeroot 1.20.2→1.32.1、m4 1.4.18→1.4.19、python3.12 `imp` 垫片、qt5base `<limits>` 补丁、post-build 复制 `libudev.so.1`、host busybox + i386 运行库 | 见 `t113-custom/README.md`、`TUTORIAL.md` §3 |

### 3.3 构建流水线

```mermaid
flowchart TB
  DEV["开发者改代码<br/>t113-custom/debug-overlay 或 SDK 源码"] --> SYNC["sync_overlay.sh<br/>CRLF 检查 + sh -n + install 到 SDK overlay"]
  SYNC --> B0["dev_build.sh &lt;tag&gt;"]
  B0 --> B1["./build.sh<br/>Kernel: make O=out/t113_i/kernel/build<br/>Buildroot: make O=out/t113_i/dshanpi_mcorew/buildroot/buildroot"]
  B1 --> B2["target rootfs 校验<br/>md5 比对 overlay 脚本"]
  B2 --> B3["./build.sh pack<br/>boot.fex / rootfs-ubifs.fex / env.fex / ..."]
  B3 --> B4["out/t113_i_linux_dshanpi_mcorew_uart0.img"]
  B4 --> B5["复制为 t113-custom/out/T113i_&lt;tag&gt;.img<br/>记录 sha256 → out/BUILD_LEDGER.tsv"]
  B5 --> FL["flash_img.sh<br/>openixcli scan → flash --device-location"]
  FL --> BOARD["板子 SPI NAND"]
```

常用命令（等价于 VS Code 任务，详见 [DEV_ENV.md](DEV_ENV.md)）：

```bash
cd /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
./build.sh autoconfig -o buildroot -i t113_i -b dshanpi_mcorew -n default -k linux-5.4   # 首次切换配置
./build.sh bootloader        # 需要改 Boot0/U-Boot 时
bash /mnt/d/Coding/Agent/Linux/t113-custom/dev_build.sh v8      # 同步 overlay + 编译 + 打包 + 导出
./build.sh menuconfig        # 内核配置（注意：./build.sh -h 不是帮助，会直接开跑构建）
./build.sh pack              # 仅重新打包
```

### 3.4 构建产物（`$SDK/out/`）

| 产物 | 路径 |
|---|---|
| 内核 | `out/t113_i/kernel/build/{arch/arm/boot/Image,zImage,uImage}`、`vmlinux` |
| 模块 | `out/t113_i/kernel/build/**/*.ko` → `out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/lib/modules/5.4.61/`（`aic8800_bsp.ko`、`aic8800_fdrv.ko`、`aic8800_btlpm.ko`、`md5.ko`、`ov5640.ko`、`vin_*.ko`、`sunxi-ce.ko` 等） |
| target rootfs | `out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/`（暂存目录，buildroot 把 overlay/post-build 产物写到这里） |
| 根文件系统 | `out/t113_i/dshanpi_mcorew/buildroot/buildroot/images/rootfs.ubifs` 等 |
| 整机镜像 | `out/t113_i_linux_dshanpi_mcorew_uart0.img` → 复制到 `t113-custom/out/T113i_<tag>.img` |

---

## 4. 启动链路（Boot Chain）

### 4.1 从 FEL 到用户态

```mermaid
flowchart TB
  P0["上电 / 复位"] --> P1{"SPI NAND 可启动?"}
  P1 -- "空片/校验失败" --> FEL["BootROM → FEL 模式<br/>USB VID_1f3a PID_efe8"]
  P1 -- "有 Boot0" --> B0["Boot0 (SPL: boot0_nand_sun8iw20p1.bin)<br/>初始化 DRAM → 加载 U-Boot"]
  B0 --> UB["U-Boot 2018 (brandy-2.0)<br/>boot_clock 1008MHz, storage auto"]
  UB --> UB2{"bootcmd<br/>env.cfg"}
  UB2 -- "默认" --> KN["从 NAND boot 分区读 boot.fex<br/>bootm → 解压 uImage(Kernel+DTB)"]
  KN --> K1["Linux 5.4.61 启动<br/>cmdline: console=ttyS0,115200 root=ubi0_5 ubifs,rw cma=48M"]
  K1 --> K2["内核初始化：UBI attach → UBIFS rootfs → /init"]
  K2 --> INIT["busybox init 读 /etc/inittab"]
  INIT --> RC["sysinit: mount proc / remount rw / mount -a / swapon / hostname"]
  RC --> RCS["/etc/init.d/rcS → 顺序执行 S??* start"]
  RCS --> SVC["服务与应用（见 4.3 / §6）"]
  SVC --> GETTY["ttyS0 getty (respawn)<br/>+ S99m238lvds 起 Qt"]
```

> FEL 烧录流程：板子进 FEL → `openixcli flash` 下载 FES1(BootROM 阶段) → 加载 U-Boot → 写 MBR/各分区/Boot0/Boot1 → 校验 `[OKAY] verified` → 重启从 NAND 启动。
> Windows 侧 FEL 驱动在 Win11 受驱动签名策略限制，需在「高级启动 → 启动设置 → 按 7 禁用驱动程序强制签名」的那次启动中操作（重启失效）。

### 4.2 启动脚本执行顺序（`rcS` 按文件名排序依次 `start`；`rcK` 逆序 `stop`）

| 序号 | 脚本 | 来源 | 作用 | 当前状态（headless 调试 overlay） |
|---|---|---|---|---|
| 1 | `S01diag` | **t113-custom** | 早期快照：cmdline/uname/udc/ttyGS/mmcblk/net/mounts → `/tmp/diag-early.log` + `ttyS2`；循环 15 s 尝试挂载 FAT32 TF 卡到 `/mnt/tf` | 启用（v7） |
| 2 | `S01syslogd` | buildroot | syslogd | 启用 |
| 3 | `S02gpio-blink` | **t113-custom** | 释放 UART2(PB0/PB1) → GPIO32/33，按 `/tmp/usb-code`、`/tmp/wifi-code` 在 LED26 上双段脉冲编码 | 启用（v6/v7） |
| 4 | `S02klogd` | buildroot | klogd | 启用 |
| 5 | `S03led-pins` | **t113-custom** | 释放 UART3(PB6/PB7) → GPIO38/39，初始熄灭 | 启用 |
| 6 | `S20urandom` | buildroot | 随机数种子 | 启用 |
| 7 | `S25cedar_dev` | R6 rootfs-overlay | 创建 `/dev/cedar_dev`（VE 硬解节点） | 启用 |
| 8 | `S30dbus` | buildroot | 启动 system message bus | 启用 |
| 9 | `S32lt9611` | R6 rootfs-overlay | 等 `/dev/i2c-2` 与 `/dev/fb0` 后 `lt9611ctl init`（最多 3 次） | 启用（无 HDMI 时失败重试） |
| 10 | `S33wifi-ap` | **t113-custom** | **后台子 shell**：加载 `aic8800_bsp.ko`+`aic8800_fdrv.ko` → 等 `wlan0` → 起 hostapd AP `T113i-Diag/113diag2026`（5 GHz ch36）+ dnsmasq（192.168.53.1，.20~.35）；状态码写 `/tmp/wifi-code` | 启用（v7） |
| 11 | `S35aic8800` | R6 overlay→置空 | 原加载模块（已并入 S33） | no-op |
| 12 | `S40network` | buildroot | `ifup -a`（`/etc/network/interfaces`：lo + eth0 192.168.9.1/24） | 启用（eth0 无驱动） |
| 13 | `S41dhcpcd` | buildroot | dhcpcd | 启用 |
| 14 | `S45wireless-selftest` | R6→置空 | 原 station 自测（会与 AP 抢 wlan0） | no-op |
| 15 | `S47testplus-audio` | R6 rootfs-overlay | `amixer` 配置内部 codec → LINEOUT differ → AW8010 | 启用 |
| 16 | `S50dropbear` | buildroot | SSH 服务（root/root，-R 自动主机密钥） | 启用（需网络通） |
| 17 | `S50usb-gadget` | **t113-custom** | LED25 常亮标记到达；configfs 建 `t113` gadget（`acm.usb0`）→ 写 UDC 绑定 → usb0 192.168.7.1/24 → `/dev/ttyGS0` 起 root shell；状态码写 `/tmp/usb-code` | 启用（v7） |
| 18 | `S55wifi-ap` | R6→置空 | 原 WiFi AP 脚本 | no-op |
| 19 | `S80dnsmasq` | buildroot | 系统 dnsmasq（`/etc/dnsmasq.conf` 存在才起） | 启用 |
| 20 | `S98test-mode` | R6 rootfs-overlay | 仅当存在 `/etc/t113-test-mode` 或 `/etc/t113-demo-mode`：可选 `m238-adb` → 等 wlan0 → 蓝牙上电 → `t113-hotspot start` ×3 | 仅测试固件触发 |
| 21 | `S99diag` | **t113-custom** | 晚期快照：汇总 `/tmp` 日志 + lsmod/dmesg/挂载/sysfs → `/mnt/tf/t113-diag.log`、`dmesg-full.txt`、`DONE.TXT` | 启用（v7） |
| 22 | `S99m238lvds` | R6 rootfs-overlay | `m238-lvds-test normal` → `QT_QPA_PLATFORM=linuxfb:fb=/dev/fb0` 启 `m238-drive`，FIFO `/run/m238-drive/keys` | 启用（有 HDMI/fb0 才有画面） |

> busybox init 规则：`*.sh` 脚本会被 `source` 在当前 shell 执行；无后缀脚本 fork 执行（`$i start`）。因此脚本必须实现 `start/stop` 或至少 `start`。`/etc/t113-usb-gadget.disabled` 可禁用 USB gadget 脚本。

---

## 5. 内核层架构（Linux 5.4.61）

### 5.1 关键内核配置（`device/config/.../linux-5.4/config-5.4` → `out/t113_i/kernel/build/.config`）

| 领域 | 关键配置 | 说明 |
|---|---|---|
| 架构 | `CONFIG_ARM=y`、`CONFIG_ARCH_SUNXI=y` | ARMv7 32 位，多平台 Allwinner |
| USB Gadget | `CONFIG_USB_GADGET=y`、`CONFIG_USB_LIBCOMPOSITE=y`、`CONFIG_CONFIGFS_FS=y`、`CONFIG_USB_CONFIGFS=y`、`CONFIG_USB_CONFIGFS_SERIAL=y`、**`CONFIG_USB_CONFIGFS_ACM=y`（本项目新增）**、`CONFIG_USB_CONFIGFS_RNDIS=y`、`CONFIG_USB_CONFIGFS_F_FS=y`、`CONFIG_USB_CONFIGFS_MASS_STORAGE=y`、`CONFIG_USB_CONFIGFS_F_HID=y` | configfs 用户态 gadget 能力 |
| USB UDC / 控制 | `CONFIG_USB_SUNXI_UDC0=y`、`CONFIG_USB_SUNXI_USB=y`、`CONFIG_USB_SUNXI_USB_MANAGER=y`、`CONFIG_USB_SUNXI_USB_ADB=y` | 控制器 `4100000.udc-controller`；`usb_manager` 管角色/供电 |
| USB Host | `CONFIG_USB_SUNXI_HCD=y`、`CONFIG_USB_SUNXI_EHCI0/1=y`、`CONFIG_USB_SUNXI_OHCI0/1=y`、`CONFIG_USB_SUNXI_HCI=y` | USB1 Host（AutoKit 盒子等） |
| 未启用 | `# CONFIG_USB_OTG is not set`、`# CONFIG_USB_ACM is not set` | 无 OTG 角色切换；无 host 侧 acm 模拟 |
| Wi-Fi | `CONFIG_WLAN=y`、`CONFIG_AIC_WLAN_SUPPORT=y`、`CONFIG_AIC8800_WLAN_SUPPORT=m`、`CONFIG_AIC_FW_PATH="/lib/firmware/aic8800d80"`、`CONFIG_CFG80211=y` | `aic8800_bsp.ko`（SDIO 总线/BSP）+ `aic8800_fdrv.ko`（FullMAC 驱动，注册 `wlan0`） |
| 蓝牙 | `CONFIG_BT=y`、`CONFIG_BT_RFCOMM=y`、`CONFIG_BT_HCIUART=y`、`CONFIG_BT_HCIUART_H4=y`、`CONFIG_RFKILL=y`、`CONFIG_RFKILL_GPIO=y`、`CONFIG_AIC8800_BTLPM_SUPPORT=m` | UART1 H4 + `aic8800_btlpm.ko`（LPM 电源管理）→ `hci0` |
| 显示 | `CONFIG_DISP2_SUNXI=y`、`CONFIG_LCD_SUPPORT_TESTPLUS_LT9611=y`、`CONFIG_FB=y`、`CONFIG_DMA_SHARED_BUFFER=y` | sunxi disp2 DE + DSI 4-lane；`testplus_lt9611.c` 作为 panel 驱动 |
| 音频 | `CONFIG_SND_SOC=y`、`CONFIG_SND_SOC_SUNXI_PCM/MACH/COMMON/INTERNALCODEC/y`、`CONFIG_SND_SOC_SUNXI_SUN8IW20_CODEC=y`、`CONFIG_SND_SOC_SUNXI_I2S=y`、`CONFIG_SND_SOC_SUNXI_AAUDIO=y`、`CONFIG_SND_USB=y`（USB 音频） | ALSA SoC card0 |
| 存储 | `CONFIG_MTD_UBI=y`、`CONFIG_MTD_UBI_BLOCK=y`、`CONFIG_MTD_BLOCK=y`、`UBIFS_FS`、`CONFIG_FAT_FS=y`、`CONFIG_VFAT_FS=y`、`CONFIG_EXFAT_FS=y`、`CONFIG_MSDOS_FS=y` | rootfs 与 TF 卡 |
| 视频 | `CONFIG_VIDEO_DEV=y`、`CONFIG_VIN_IOMMU=y`、`CONFIG_MEDIA_*`、厂商 `cedarx`/`aw_streamplayer` 库（用户态） | H.264 硬解经 `libsdk_player` / `/dev/cedar_dev` |
| 其他 | `CONFIG_DEVTMPFS=y`、`CONFIG_DEVTMPFS_MOUNT=y`、`CONFIG_CMA=y`（`cma=48M`）、`CONFIG_TTY/SERIAL_SUNXI`、`CONFIG_PANIC_ON_OOPS`（`panic=10`） | — |
| 缺失项 | **STMMAC / GMAC0 驱动未开启**；JTAG/其他调试选项按底包默认 | 有线网口不可用 |

### 5.2 设备树结构（`device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/board.dts`，1797 行；U-Boot 侧 `uboot-board.dts`）

| 节点 | 关键属性 | 作用 |
|---|---|---|
| `&usbc0` | `usb_port_type=<0>`（device）、`usb_detect_type=<0>`、`usb_detect_mode=<0>`、`usb_wakeup_suspend=0`、`usb_serial_number="20080411"` | **仅 Device 模式**（不做 OTG 切换）；对应 Type-C 口 |
| `&usbc1` | `usb_regulator_io="nocare"` | 第二路 USB 控制器 |
| `&ehci0/1`、`&ohci0/1` | `drvvbus-supply=<&reg_usb1_vbus>` | USB Host 供电 |
| `&sdc1` | 4-bit、`no-mmc`、`no-sd`、`cap-sdio-irq`、`max-frequency=150MHz`、`status="okay"` | **AIC8800 SDIO Wi-Fi**（PG0~PG5） |
| `rfkill@0` → `wlan@0` / `bt` | `wlan_regon=PB12`、`wlan_hostwake=PG10`、`bt_rst_n=PG18`、`bt_wake=PG16`、`bt_hostwake=PG17`、`pinctrl wlan_pins_a(PG11 clk_fanout1)` | 无线使能/唤醒/复位 |
| `&uart1` | `pinctrl-0/1 = uart1_pins_a/b`（PG6~PG9） | 蓝牙 H4 传输 |
| `&twi2` | 100 kHz、PD20/21、`status="okay"` | LT9611 控制接口（用户态 `lt9611ctl` 用 `/dev/i2c-2`） |
| `&spi0` | `spi0_cs_number=1`、`spi-nand@0 compatible="spi-nand"` | SPI NAND |
| `&disp` / `lcd0` 参数区 | `lcd_if` 等由 `testplus_lt9611.c` 驱动填 panel 参数；`disp` sysfs `/sys/class/disp/disp/attr/*` | DSI 4-lane → LT9611；`colorbar`/`disp` 用于 TCON 测试图 |
| `&i2s0_plat` / `i2s0_mach` | slot 2×32bit、`capture-only` 注释等 | 音频（内部 codec） |
| `leds` | `led-2..led-7`：PD15~PD18，`GPIO_ACTIVE_LOW` | 4 颗面板 LED |
| `&gmac0` | RGMII、PE0~PE15、PE16 复位 | 有线以太网（驱动未编入） |
| `uboot-board.dts` | `optree shm 0x41900000`、`boot_clock=1008MHz`、`storage_type=0xffffffff`（自动）、`eraseflag=1`、`debug_mode=1` | U-Boot 平台参数 |

### 5.3 关键内核驱动与 R6 补丁

| 驱动/文件 | 作用 |
|---|---|
| `drivers/net/wireless/aic8800/{aic8800_bsp,aic8800_fdrv,aic8800_btlpm,aic8800_btusb}` | AIC8800D80 SDIO Wi-Fi 与蓝牙 LPM；`aic8800_bsp` 负责固件下载/总线、`aic8800_fdrv` 注册 `wlan0`（CFG80211 FullMAC）。4 个方向（D80/DC/SDIO/USB）兼容代码全部编入模块，运行时按芯片 ID 选择 |
| `drivers/video/.../disp2/disp/lcd/testplus_lt9611.c` | R6 新增：TEST PLUS V1.1 J9→LT9611 的「无 DCS 面板」驱动（复位 PE17、DSI 时序、panel 参数 `default_panel`）；不点亮背光 |
| `disp2/.../lowlevel_v2x/{de_dsi.c,de_lcd_sun50iw10.c,disp_al.c}` | R6 调整 DSI/DISP 低层适配 |
| `drivers/mtd/awnand/spinand/physic/id.c` | R6 补 W25N02KV 型号识别与参数（SPI0 单线 24 MHz） |
| `drivers/pwm/pwm-sunxi-group.c` | R6 新增 PWM 组支持（背光/引脚） |
| `drivers/media/platform/sunxi-vin/*`（模块 `vin_io.ko`、`vin_v4l2.ko`、`ov5640.ko`、`actuator.ko`） | 摄像头输入（当前未用） |
| `crypto/sunxi-ce`（`sunxi-ce.ko`）、`crypto/md5.ko`、`crypto/sha1_generic.ko` | 硬件加解密，供媒体/安全使用 |
| `rtos/lichee/rtos/projects/t113_i_c906/dshanpi_mcorew` | RISC-V C906 FreeRTOS 工程（`amp_dsp0.bin` / `amp_rv0.bin`，写 `dsp0` 分区或 `/lib/firmware`） |

### 5.4 运行时设备/节点速查

| 节点 | 说明 |
|---|---|
| `/dev/fb0` | disp2 linuxfb 帧缓冲（1920×1080） |
| `/sys/class/disp/disp/attr/{disp,colorbar,sys}` | 显示控制：`disp` 0=输出、`colorbar` 0=正常画面 1=色条等（`m238-lvds-test`） |
| `/dev/i2c-2` | TWI2 → LT9611 |
| `/dev/ttyGS0` / `/dev/usb-ffs/adb` | ACM gadget 串口 / ADB FunctionFS 挂载点（`m238-adb` 创建） |
| `/sys/class/udc/4100000.udc-controller` | sunxi UDC；gadget 绑定写该名字到 `/sys/kernel/config/usb_gadget/<g>/UDC` |
| `/sys/kernel/config/usb_gadget/` | configfs gadget 根（需 `mount -t configfs none /sys/kernel/config`） |
| `/sys/class/net/{wlan0,eth0,usb0,lo}` | 网卡 |
| `/lib/modules/5.4.61/` | 模块目录（`aic8800_bsp.ko`、`aic8800_fdrv.ko`、`aic8800_btlpm.ko`、`sunxi-ce.ko`、`vin_*.ko` 等） |
| `/lib/firmware/aic8800d80/` | Wi-Fi 固件（fmacfw / lmacfw_rf / fw_adid / fw_patch / patch_table / userconfig） |
| `/dev/mmcblk0`、`/dev/mmcblk0p1` | TF 卡（FAT32） |
| `/proc/asound/card0/pcm0p/sub0/status` | 音频播放状态（CarPlay 音频用） |

---

## 6. 根文件系统与用户态架构

### 6.1 根文件系统组成

- 生成方式：Buildroot 2019.02 外部工具链（`BR2_TOOLCHAIN_EXTERNAL=y`，Linaro GCC 7.3.1，`host/bin/arm-linux-gnueabi-*`）→ `target/` → `mkfs.ubifs` → `rootfs.ubifs` → pack 成 `rootfs-ubifs.fex`。
- 配置：`buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig`（hostname `kunos`，getty `ttyS0@115200`）。
- rootfs overlay 叠加顺序（defconfig `BR2_ROOTFS_OVERLAY`）：
  1. `buildroot/t113_i_dshanpi_mcorew_overlay`（基础 overlay + **我们的调试脚本**）
  2. `buildroot/buildroot-201902/board/m238hvn03-lvds/rootfs-overlay`（R6 用户态脚本：`S25cedar_dev`、`S32lt9611`、`S47testplus-audio`、`S98test-mode`、`S99m238lvds`，`usr/bin/{m238-adb,m238-control,m238-lvds-test,t113-hotspot,t113-test}`）
- post-build 脚本：`board/m238hvn03-lvds/post-build.sh`（编译 C/C++ 程序并安装到 target，见 §6.4）。
- 关键软件包：`busybox`、`dbus`、`bluez5_utils`（含工具/实验插件）、`bluez-alsa`、`alsa-utils`、`qt5`（Widgets/base/QuickControls2，QPA=linuxfb）、`faad2`、`opus`、`hostapd`、`wpa_supplicant`（AP/hotspot 支持）、`dnsmasq`、`dhcpcd`、`iproute2`、`iw`、`dropbear`、`android-tools`（`adbd`）、厂商媒体/显示测试包（`sdk_player`、`tplayer`、`cedarx` 等）。

### 6.2 自研用户态组件清单

| 程序 | 语言/构建 | 源码 | 功能与接口 |
|---|---|---|---|
| `m238-drive` | C++14 / Qt5 Widgets+Network | `board/m238hvn03-lvds/cockpit/drive.cpp`（508 行） | 车机主页（Qt linuxfb 全屏）：时间、四入口 CarPlay/Android Auto/CarLife/ICCOA、状态面板；读 `/run/m238-drive/keys` FIFO 接收 `m238-control` 指令；探测 USB 接收盒（VID `1314`，PID `1520/1521`）；拉起 `t113-discover` 等子进程；资源 `alpine.png`、`DriveSC.ttf`、`Clock.ttf` 在 `/usr/share/m238-drive/` |
| `t113-discover` | C / D-Bus | `wireless/discover.c`（200 行） | 通过 BlueZ D-Bus 注册 Agent（`DisplayYesNo` 数字比较）与 Profile：iAP2 UUID `00000000-deca-fade-deca-deafdecacaff`、CarPlay UUID `ec884348-cd41-40a2-9727-575d50bf1fd3`；发布服务 5 分钟、确认窗口 120 秒；`NewConnection` 将 RFCOMM fd 交给 `t113-wireless --incoming-fd` |
| `t113-wireless` | C++17（AllPlay 9086b0d + 适配层） | `wireless/receiver.cpp`（219 行）、`mdns.cpp`、`audio-output.h`、`projection-output.h`，上游 `AllPlay` 源码经 `wireless/build.sh` 打补丁构建 | CarPlay 接收端：iAP2 认证（需 `/etc/t113-mfi` 身份，0700/0600）、Wi-Fi 配置下发、mDNS、RTSP/TCP 7000、H.264 Annex B → `AWStreamPlayer` 硬解上屏、AAC→FAAD2→ALSA 音频线程、触摸 HID 回传（`/run/t113-wireless/input` 写 `x y down`）；状态写 `/run/t113-wireless/state`、日志 `/run/t113-wireless/receiver.log` |
| `t113-hotspot` | sh | `rootfs-overlay/usr/bin/t113-hotspot` | AP 启停：随机 WPA2 口令写入 `/run/t113-wireless/ap.conf`，SSID `T113i-Drive`、5 GHz ch36、`192.168.53.1/24` + dnsmasq（.20~.35，无网关/DNS）；`start/status/stop` |
| `m238-adb` | sh | `rootfs-overlay/usr/bin/m238-adb` | configfs 建 `video_adb` gadget（VID `0x18d1`/PID `0xd001`，`ffs.adb`），挂载 FunctionFS 到 `/dev/usb-ffs/adb`，启动 `adbd` 并绑定 UDC `4100000.udc-controller`；R6 demo 默认不开，测试固件由 `S98test-mode` 调用 |
| `m238-control` | sh | `rootfs-overlay/usr/bin/m238-control` | 向 `/run/m238-drive/keys` 写命令：`home/back/carplay/auto/carlife/iccoa/info/left/right/ok/del/1080p/720p/ip <ip>` |
| `m238-lvds-test` | sh | `rootfs-overlay/usr/bin/m238-lvds-test` | TCON 测试图控制：写 `/sys/class/disp/disp/attr/{disp,colorbar}`，`normal/bars/gray/checker/black/white/grid/status` |
| `lt9611ctl` | C | `board/m238hvn03-lvds/lt9611ctl.c`（151 行） | I2C-2 访问 LT9611：`init/status/edid/...`，完成 DSI→HDMI 桥初始化（与内核 `testplus_lt9611.c` 配合） |
| `m238-projection` | C++11 | `projection.cpp`（372 行） | 备用投屏接收：AutoKit USB 盒 / 旧版 CarLife v1 / 本地回放（`--relay/--usb/--carlife/--720p`） |
| `t113-test` | sh | `rootfs-overlay/usr/bin/t113-test` | 测试固件诊断入口：`status/bars/normal/audio`（不打印身份/密码） |
| `m238-fb-bars`、`t113-timeout` | C | `m238-fb-bars.c`、`t113-timeout.c` | 帧缓冲色条测试、带超时的命令执行 |
| `t113-wireless-selftest` / `S45wireless-selftest` | sh | overlay / R6 | 站点模式 WiFi + 蓝牙自测（debug overlay 已置空，避免与 AP 冲突） |

### 6.3 启动后的服务关系图

```mermaid
flowchart LR
  INIT["busybox init (inittab)"] --> RCS["rcS"]
  RCS --> S01["S01diag<br/>挂 TF + 早期快照"]
  RCS --> S02["S02gpio-blink<br/>LED26 状态编码"]
  RCS --> S03["S03led-pins<br/>导出 LED25/17"]
  RCS --> S25["S25cedar_dev<br/>/dev/cedar_dev"]
  RCS --> S30["S30dbus"]
  RCS --> S32["S32lt9611 → lt9611ctl init"]
  RCS --> S33["S33wifi-ap (后台)<br/>insmod aic8800 → hostapd/dnsmasq"]
  RCS --> S40["S40network ifup -a"]
  RCS --> S47["S47testplus-audio amixer"]
  RCS --> S50["S50dropbear"]
  RCS --> S50U["S50usb-gadget<br/>configfs acm → ttyGS0 shell"]
  RCS --> S80["S80dnsmasq"]
  RCS --> S99M["S99m238lvds<br/>m238-drive (Qt)"]
  RCS --> S99D["S99diag<br/>晚期快照/汇总"]
  S99M --> QTD["m238-drive"]
  QTD --> DISC["t113-discover"]
  DISC --> RECV["t113-wireless"]
  RECV --> HOT["热点 /run/t113-wireless/ap.conf"]
  S33 -.-> HOT
  QTD -.->|"FIFO /run/m238-drive/keys"| CTRL["m238-control"]
  QTD -.->|读取状态文件| RECV
```

### 6.4 post-build 交叉编译产物（`board/m238hvn03-lvds/post-build.sh`）

| 产物 | 编译器 | 关键参数 / 依赖 |
|---|---|---|
| `usr/bin/m238-fb-bars` | `host/bin/arm-linux-gnueabi-gcc` | `-O2 -s -Wall -Wextra -Werror` |
| `usr/bin/t113-timeout` | 同上 | `-std=c99` |
| `usr/bin/m238-projection` | `host/bin/arm-linux-gnueabi-g++` | `-std=c++11 -lsdk_player -lsdk_base -lasound -pthread` |
| `usr/bin/m238-drive` | g++ + Qt sysroot `sysroot/usr/include/qt5` | `-std=c++14 -fPIC -lQt5Widgets -lQt5Network -lQt5Gui -lQt5Core -pthread`；资源安装到 `/usr/share/m238-drive/` |
| `usr/bin/lt9611ctl` | gcc | — |
| `usr/lib/libudev.so.1` | 拷贝 | 来自工具链 sysroot（Qt/dhcpcd dlopen 需要） |
| `usr/bin/t113-discover` | gcc | `-ldbus-1`（`staging/usr/include/dbus-1.0` + `sys/lib/dbus-1.0/include`） |
| `usr/bin/t113-wireless` + `libfaad.so.2` + `libopus.so.0` | 可选（仅当 `T113_WIRELESS_BUILD=/abs/out` 导出时由 `wireless/install.sh` 安装） | `wireless/build.sh` 把 AllPlay 源码打到临时目录，`adapt-allplay.py` 适配 GCC7/模型名「T113i / Dshan」，链接 `-lsdk_player -lsdk_base -lasound -lfaad -lopus -lcrypto -lbluetooth -ldbus-1 -latomic` |

---

## 7. 子系统详解

### 7.1 显示链路（DSI → LT9611 → HDMI）

```mermaid
flowchart LR
  APP["m238-drive (Qt linuxfb)<br/>/dev/fb0"] --> DISP["内核 disp2 / DE<br/>/sys/class/disp/disp/attr"]
  DISP --> DSI["DSI 4-lane<br/>de_dsi.c / de_lcd_sun50iw10.c"]
  DSI --> LT["LT9611 桥<br/>I2C-2 (PD20/21) + RST PE17"]
  LT --> HD["HDMI 1080p 输出"]
  CFG["testplus_lt9611.c<br/>panel 参数 + 复位时序"] --> DSI
  CTL["lt9611ctl init<br/>(S32lt9611)"] --> LT
  TEST["m238-lvds-test bars/normal<br/>colorbar sysfs"] --> DISP
  CTRL["m238-control<br/>FIFO /run/m238-drive/keys"] --> APP
```

| 阶段 | 实现 | 说明 |
|---|---|---|
| 内核显示初始化 | `testplus_lt9611.c`（R6 新增） | 无 DCS 屏、无背光；只做 reset（PE17 低有效）与 DSI 4-lane 时序；导出 `disp`/`colorbar` sysfs |
| 用户态桥片初始化 | `S32lt9611` → `lt9611ctl init` | 等 `/dev/i2c-2` 与 `/dev/fb0`，最多重试 3 次；完成 LT9611 寄存器配置（HDMI 输出、EDID 等） |
| 帧缓冲与 GUI | `S99m238lvds` | 先 `m238-lvds-test normal`（colorbar=0），再 `QT_QPA_PLATFORM=linuxfb:fb=/dev/fb0`、`unset QT_QPA_FB_HIDECURSOR`（不 unset 会导致本机 Qt 5.11 崩溃）、`XDG_RUNTIME_DIR=/run/m238-drive`，`nohup m238-drive` 并等 `/run/m238-drive/keys` FIFO 出现 |
| 控制入口 | `m238-control <cmd>` | 写 FIFO：`home/back/carplay/auto/carlife/iccoa/info/left/right/ok/del/1080p/720p/ip <IPv4>`；进程校验 `/proc/<pid>/exe == /usr/bin/m238-drive` |
| 测试图 | `m238-lvds-test {status,bars,gray,checker,black,white,grid,normal}` | 绕过应用直接打 TCON 测试图；恢复用 `normal` |
| 视频上屏 | `t113-wireless` → `libsdk_player`/`AWStreamPlayer` → DE 视频层 | 目标 1920×1080，重复 SPS/PPS 不重建解码器 |

### 7.2 音频链路

```mermaid
flowchart LR
  subgraph SRC["音源"]
    CAR["CarPlay AAC-LC 48k 立体声"]
    LOC["本地测试 aplay (t113-test audio)"]
  end
  subgraph SW["用户态"]
    DEC["t113-wireless 音频线程<br/>FAAD2 解码 + 有界队列<br/>起播预缓冲 ~512ms / ALSA 缓冲 200ms"]
    MIX["S47testplus-audio<br/>amixer cset 路由"]
    ALSA["ALSA libasound<br/>hw:0,0 (card0 pcm0p)"]
  end
  subgraph HW["硬件链路"]
    CODEC["T113 内部 codec<br/>LINEOUTL/LN RP/RN 差分 (differ)"]
    PA["U1/U16 AW8010 功放<br/>SHUTDOWN# 硬件上拉常开"]
    SPK["J4/J5 喇叭端子"]
  end
  CAR --> DEC --> ALSA --> CODEC --> PA --> SPK
  LOC --> ALSA
  MIX --> CODEC
```

`S47testplus-audio` 实际执行的控制项：

```
DAC Digital Volume=63, DACL Volume=160, DACR Volume=160, LINEOUT Volume=20,
LINEOUTL/R Output Select=differ, HPOUT Switch=off, LINEOUTL/LINEOUTR/SPK Switch=on
```

- 音频路径仅一条输出实例；**未实现**多流混音、麦克风回传、Siri/通话音频、HDMI 音频、基于 RTP 时间戳的音画同步。
- 观测计数：`t113-wireless` 日志中 `Audio decoded=`、ALSA 欠载/队列丢弃计数；`t113-test status` 查看 `/proc/asound/card0/pcm0p/sub0/status`。

### 7.3 无线 CarPlay 端到端链路

```mermaid
sequenceDiagram
  autonumber
  participant UI as m238-drive Qt 主页
  participant DISC as t113-discover BlueZ-D-Bus
  participant PH as iPhone
  participant AP as hostapd+dnsmasq wlan0-AP
  participant RX as t113-wireless AllPlay
  participant AV as 显示/音频/输入

  UI->>DISC: 启动/发布 5 分钟发现窗口 (iAP2+CarPlay SDP)
  PH-->>DISC: 蓝牙扫描/选择 T113i-Drive
  DISC->>PH: SSP 数字比较 (120s 确认窗口, m238-control ok)
  PH-->>DISC: 配对 & NewConnection (RFCOMM)
  DISC->>RX: 移交 RFCOMM fd (--incoming-fd)
  RX->>PH: iAP2 认证 (0xAA00/0xAA02/0xAA05, 需 /etc/t113-mfi 身份)
  PH-->>RX: 0x1D02 identification accepted, 0x4E0D/0x4300 无线可用
  RX-->>PH: 下发 Wi-Fi 配置 (SSID/PSK/信道/BSSID)
  PH->>AP: 关联 5GHz 热点 (ch36, WPA2)
  AP-->>PH: DHCP 192.168.53.20~35
  RX->>PH: mDNS 宣告 + RTSP/TCP 7000 建链 (0x4300 请求后)
  PH-->>RX: H.264 Annex B 视频 + AAC 音频 + HID 触摸通道
  RX->>AV: 视频→AWStreamPlayer/DE 图层; 音频→FAAD2→ALSA; 触摸←/run/t113-wireless/input
  RX->>UI: 状态文件 /run/t113-wireless/state
```

| 环节 | 组件 | 关键点 |
|---|---|---|
| 蓝牙发现与配对 | `t113-discover` + BlueZ | Agent `DisplayYesNo`；Profile UUID 见 §6.2；结束后只关闭 discoverable/pairable，保留注册与已配对连接 |
| 认证 | `t113-wireless`（AllPlay `core/projection/carplay/iap2` + `mfi`） | 产品身份在板端 `/etc/t113-mfi`（0700/0600），不进源码/镜像；缺身份时诊断模式直接失败退出（`MFi identity required`） |
| 热点 | `t113-hotspot`（R6）或 `S33wifi-ap`（我们的调试版，SSID `T113i-Diag`/口令 `t113diag2026`） | `t113-hotspot` 随机 WPA2 口令（读 `/run/t113-wireless/ap.conf`）；`S33wifi-ap` 固定测试口令，仅用于无屏调试取证 |
| 无线握手 | `build.sh` 给 AllPlay 打的补丁 | `bt_task.cpp` 携带实际 AP 信道 `c.channel`；`device_identity.cpp` 用 GCC7 兼容 `tinyfs.h`；`net_posix.cpp` 修复 IPv4 mapped 地址；设备型号改为 `T113i/Dshan` |
| 视频 | `receiver.cpp` → `AWStreamPlayer` | 相同 SPS/PPS 保留解码器与图层；分辨率切换才会重建 |
| 音频 | `audio-output.h` | 独立解码/写声卡线程 + 有界队列；128 kbps AAC 起播预缓冲；保留短 AAC 静音帧 |
| 触摸/按键 | `/run/t113-wireless/input` | 写入 `x y down`（1920×1080 坐标，down=1/0）；无实体触摸硬件 |
| 状态 | `/run/t113-wireless/state` | `pairing/authenticated/wifi/streaming/...`，供 Qt 显示 |

### 7.4 USB 子系统（Device / Gadget / ADB / Host）

```mermaid
flowchart TB
  subgraph ROLE["USB0 (Type-C) — 仅 Device (usb_port_type=0)"]
    BR["BootROM/FEL (烧录)<br/>VID 1f3a PID efe8"] -. 烧录期 .-> FES["FES1 → U-Boot"]
    UDC["sunxi-udc<br/>/sys/class/udc/4100000.udc-controller"]
    subgraph CFGFS["configfs /sys/kernel/config/usb_gadget"]
      G1["t113 (S50usb-gadget)<br/>acm.usb0 (CDC-ACM)<br/>VID 1d6b PID 0104"]
      G2["video_adb (m238-adb)<br/>ffs.adb (FunctionFS)<br/>VID 18d1 PID d001"]
    end
    G1 --> UDC
    G2 --> UDC
    UDC --> ACM["/dev/ttyGS0<br/>root shell (免登录)"]
    UDC --> ADB["adbd ↔ /dev/usb-ffs/adb"]
  end
  subgraph HOST["USB1 — Host (EHCI/OHCI 0/1)"]
    HCD["sunxi HCD<br/>AutoKit 接收盒 / 键鼠"]
  end
  USB["PC / 接收盒 / 手机"] <--> ACM
  USB <--> ADB
  USB <--> FES
  HOST <--> HCD
```

**我们的 `S50usb-gadget` 执行步骤（v7）**

1. LED25(GPIO38) 置 0 点亮 → 写 `/tmp/usb-code=1`（标记 S50 已到达）。
2. 若存在 `/etc/t113-usb-gadget.disabled` 则退出。
3. 挂载 configfs（`mount -t configfs none /sys/kernel/config`）；不存在 `usb_gadget` 目录 → code=2。
4. 最多等 20 s 等 `/sys/class/udc/*` 出现；为空 → code=1，并导出 `/sys/class/udc`、平台设备、`of_node/compatible`、dmesg 过滤结果（USB/UDC/gadget/sunxi_usb）→ TF 卡 `dmesg-usb.txt`。
5. `mkdir /sys/kernel/config/usb_gadget/t113`（失败 code=3）；设 `idVendor=0x1d6b`、`idProduct=0x0104`、`bcdDevice=0x0100`、`bcdUSB=0x0200`；strings（serial `T113I-0001`、manufacturer `Allwinner`、product `T113i Headless`）。
6. `mkdir functions/acm.usb0` 并链接到 `configs/c.1/acm.usb0`（失败 code=4）。
7. 写 UDC 名到 `UDC` 绑定；写前先写 code=5（卡死在绑定则永远停在 5）；失败附 dmesg tail；成功 code=6。
8. 可选：`usb0` 网卡出现则设 `192.168.7.1/24`（当前只建 ACM，无 RNDIS 功能，故 `usb0` 不会出现，此段为预留）。
9. `/dev/ttyGS0` 存在则 `setsid sh </dev/ttyGS0 >/dev/ttyGS0 2>&1` 起免登录 root shell。
10. 日志双写 `/tmp/usb-gadget.log` 与 `/mnt/tf/usb-gadget.log`，并 `cp` 到 `/root/usb-gadget.log`。

**`m238-adb` 与 `S50usb-gadget` 冲突约束**：同一时刻只能有一个 gadget 绑定 UDC —— `m238-adb` 先检查其他 gadget 的 `UDC` 是否非空，非空即拒绝（`USB controller already in use`）。

**当前 USB 现象**：自制镜像与官方 R6 镜像烧录后 PC 均无 `VID_1D6B` 枚举、无 COM；系统已到达用户态（v3 LED 心跳确认）。待 v7 TF 日志确认是 UDC 未注册（code=1）、绑定卡住/失败（code=5）还是其他。

### 7.5 网络配置

| 接口 | 配置来源 | 地址 | 状态 |
|---|---|---|---|
| `lo` | `/etc/network/interfaces` | 127.0.0.1 | 正常 |
| `eth0` | `/etc/network/interfaces`（`S40network ifup -a`） | 192.168.9.1/24 静态 | 驱动未编入（STMMAC 缺失），不可用 |
| `wlan0` | `S33wifi-ap`（调试）或 `t113-hotspot`（R6） | 192.168.53.1/24，dnsmasq DHCP .20~.35 | 待验证（当前未出现） |
| `usb0` | `S50usb-gadget` 预留分支 | 192.168.7.1/24 | 仅当启用 RNDIS 功能才会出现 |
| SSH | `S50dropbear`（root/root） | 随上述任一接口 | 需先有可达网络 |

### 7.6 存储子系统

| 介质 | 控制器 | 栈 | 说明 |
|---|---|---|---|
| SPI NAND W25N02KV 256 MiB | SPI0（单线 24 MHz） | `spinand` → `MTD` → `UBI`（`ubi0`，卷 `ubi0_5` rootfs）→ `UBIFS (rw)` | 根文件系统；`boot`/`env`/`boot-resource` 为裸分区；`dsp0`/`private` 独立分区 |
| TF 卡 | SDC0（PF0~PF5，检卡 PF6） | MMC → `mmcblk0` → VFAT | `S01diag` 挂载 `/dev/mmcblk0p1` 或整卡 `mmcblk0` 到 `/mnt/tf`（`vfat,utf8=1,shortname=mixed`），供日志取证 |
| USB 存储 | USB1 Host | usb-storage 等 | 未使用 |

---

## 8. 无屏调试与取证体系（t113-custom 层）

> 这一层是本项目为「无屏、无串口、当前 USB gadget 不枚举」场景额外加的；官方 R6 基线没有这些脚本。唯一真源：`t113-custom/debug-overlay/`，由 `sync_overlay.sh` / `dev_build.sh` 同步进 SDK overlay。

### 8.1 板载 LED 资源

| 位号 | 网络 | 引脚 | GPIO | 本项目用途 | 可靠性 |
|---|---|---|---|---|---|
| LED26 | UART2_TX | PB0 | 32 | **主状态灯**：双段脉冲编码（usb-code / wifi-code） | 实测可见 |
| LED18 | UART2_RX | PB1 | 33 | 预留（v3 曾用，后不再依赖） | 多次观察不亮，存疑 |
| LED25 | UART3_RX | PB6 | 38 | `S50usb-gadget` 到达即常亮 | 实测可见 |
| LED17 | UART3_TX | PB7 | 39 | 曾做状态灯 | 多次观察不亮，存疑 |

- 低电平点亮（经 2.2 kΩ 上拉，电流约 0.6 mA，**很暗属设计正常**）；`S02gpio-blink` 会先 unbind `uart2` 平台驱动再 `export gpio32/33`，`S03led-pins` 同理处理 `uart3`（gpio38/39）。
- 电源灯（LED24，最下方常亮）不是状态灯。

### 8.2 状态码协议

| 来源文件 | 写入者 | 含义 |
|---|---|---|
| `/tmp/usb-code` | `S50usb-gadget` | `1`=无 UDC / `2`=无 configfs usb_gadget / `3`=gadget mkdir·cd 失败 / `4`=acm.usb0 创建或链接失败 / `5`=绑定 UDC（写前即置 5，卡死则永停 5）/ `6`=绑定成功（PC 应出现 COM）；`0`=未执行 |
| `/tmp/wifi-code` | `S33wifi-ap` 后台任务 | `1`=找不到 aic8800 模块 / `2`=insmod 失败（或卡死）/ `3`=已加载但 wlan0 未出现 / `4`=wlan0 有但 hostapd 失败 / `5`=AP 启动成功（`T113i-Diag`）；`0`=未执行 |

**LED26 编码（`S02gpio-blink` 主循环）**：每轮「A 串（usb-code 次 1s 亮/1s 灭）→ 暗 6s → B 串（wifi-code）→ 暗 6s」；两码均为 0 时 LED26 常亮（表示 S50/S33 尚未运行）。

### 8.3 诊断流程图

```mermaid
flowchart TB
  BOOT["上电启动到 rcS"] --> S01["S01diag<br/>挂载 TF 卡 /mnt/tf + 早期快照 t113-diag.log"]
  S01 --> S02["S02gpio-blink<br/>LED26 开始按 /tmp/usb-code,/tmp/wifi-code 编码"]
  BOOT --> S33["S33wifi-ap 后台<br/>insmod aic8800 → hostapd/dnsmasq<br/>写 /tmp/wifi-code + wifi-ap.log"]
  BOOT --> S50["S50usb-gadget<br/>LED25 常亮 → configfs acm → UDC bind<br/>写 /tmp/usb-code + usb-gadget.log"]
  S50 --> UDC{"UDC 存在且 bind 成功?"}
  UDC -- "否" --> U1["导出 udc/compatible/dmesg-usb.txt<br/>+ LED26 A 串次数 = 1/2/3/4/5"]
  UDC -- "是 (6)" --> U2["PC 枚举 COM / ttyGS0 shell"]
  S33 --> WIFI{"wlan0 + hostapd?"}
  WIFI -- "否" --> W1["dmesg-wifi.txt<br/>+ LED26 B 串次数 = 1/2/3/4"]
  WIFI -- "是 (5)" --> W2["手机可见 AP T113i-Diag"]
  U1 --> S99["S99diag 晚期汇总<br/>/mnt/tf/t113-diag.log + dmesg-full.txt + lsmod.txt + DONE.TXT"]
  W1 --> S99
  U2 --> S99
  W2 --> S99
  S99 --> READ["断电拔 TF 卡插 PC 读日志<br/>（见 PROGRESS.md §7 分支）"]
```

> draw.io 源文件：[diagrams/04-diag-flow.drawio](diagrams/04-diag-flow.drawio)

### 8.4 TF 卡日志清单（v7，`/mnt/tf/`）

| 文件 | 内容 |
|---|---|
| `t113-diag.log` | S01 早期快照 + S99 晚期汇总（cmdline、uname、/proc/mounts、/tmp 各日志、lsmod、/lib/modules、ip addr、gadget 树、UDC state） |
| `usb-gadget.log` | S50 全过程（UDC 名、CODE、bind rc、dmesg tail） |
| `wifi-ap.log` | S33 全过程（release、模块列表、insmod 返回、wlan0 等待、hostapd rc、ip addr） |
| `dmesg-full.txt` / `dmesg-usb.txt` / `dmesg-wifi.txt` | 内核日志全量 / USB 过滤 / WiFi 失败时全量 |
| `lsmod.txt` | 已加载模块 |
| `DONE.TXT` | S99 完成标记（出现即表示全流程写完） |

---

## 9. 当前状态与未决问题

> 详细时间线见 [PROGRESS.md](PROGRESS.md)。截至 2026-12-19 22:48（v7 已打包待烧）：

| 项 | 状态 | 证据 / 备注 |
|---|---|---|
| FEL 烧录链路 | ✅ | 各分区 + Boot0/Boot1 全部 `[OKAY] verified`；Windows 需「按 7 禁用驱动强制签名」启动 |
| Boot0→U-Boot→Kernel→UBIFS→init→用户态 | ✅ | v3 LED26 心跳被肉眼确认 |
| 镜像/打包正确性 | ✅ | DTB（除 `__symbols__`）与官方 R6 一致，pack 元数据 md5 相同 |
| USB Gadget（ACM）枚举 | ❌ | 自制/官方 R6 镜像 PC 均无枚举；等 v7 `usb-gadget.log` 定位（Q1/Q2） |
| WiFi 热点 | ❌ | 手机搜不到 SSID；等 v7 `wifi-ap.log`（Q3） |
| 有线网口 | ❌（预期） | 内核无 STMMAC，不作判据 |
| UART0 串口 | ❌ | 仅 USB-C SBU 引出，无分线板；LED 飞线 CH340 未接通 |
| LED17/LED18 | ⚠️ | 多次未见点亮，不再作为判据（Q4） |
| 诊断通道（TF 日志 v7） | 🟡 | 已构建打包（sha256 `ac146b45…09260e`），待备 FAT32 TF 卡后 FEL+RESET 烧录取证 |

**当前主要假设（按可能性排序，待 v7 日志证伪）**
- A. `sunxi-udc` 未在 `/sys/class/udc` 注册（probe 失败/依赖缺失）→ S50 code=1；
- B. UDC 存在但写 `UDC` 绑定失败或挂死（与 `usb_manager` 角色/供电冲突）→ code=5；
- C. configfs 挂载或 gadget 目录异常 → code=2/3/4；
- D. WiFi 模块未进 rootfs 或 vermagic 不匹配 → wifi code=1；
- E. hostapd 启动失败/信道被拒 → code=4。

**后续方向**
1. 烧 v7 读 TF 日志 → 按 `PROGRESS.md §7` 分支处理 USB/WiFi。
2. USB 与 WiFi 打通任一后，转 `ssh root@192.168.53.1`（`t113diag2026`）或 `ttyGS0` 在线调，不再盲推镜像。
3. 中期可选项：启用 `CONFIG_STMMAC_ETH` 打通千兆网口；修复 LED17/18 复用；脚本统一 ASCII 注释；恢复正式版镜像命名（如 `T113i_headless_r1.img`）。

---

## 10. 二次开发修改指南

### 10.1 改动场景 → 改哪里 → 怎么构建验证

| 需求 | 修改文件 | 构建 / 生效方式 |
|---|---|---|
| 改/加开机脚本 | `t113-custom/debug-overlay/etc/init.d/S<两位序号><名字>`（LF 换行、`chmod 755`、实现 start/stop） | `Ctrl+Shift+B`（`dev_build.sh <tag>`）→ 自动同步、编译、打包；`sync_overlay.sh` 会做 `sh -n` 与 CRLF 拦截 |
| 禁用某个调试脚本 | 删除/改名 `debug-overlay/etc/init.d/` 中文件，或板端 `touch /etc/t113-usb-gadget.disabled` | 同上；删除后 SDK overlay 中同名旧文件仍会被 buildroot 拷入（需在 `sync_overlay.sh` 里显式删除或重命名源文件） |
| 改内核配置项 | `device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4`，或 `./build.sh menuconfig` | `dev_build.sh`（增量编译内核 + 模块）；改 `config-5.4` 后需 `./build.sh autoconfig ...` 或直接 menuconfig 保存到 `.config` |
| 改设备树 | `device/config/.../linux-5.4/board.dts`（Linux）/ `uboot-board.dts`（U-Boot） | `./build.sh` 重编 DTB 并打包；U-Boot 侧改需 `./build.sh bootloader` |
| 改分区表 / 启动参数 | `sys_partition.fex`、`buildroot/env.cfg`、`buildroot/sys_partition.fex` | `./build.sh pack`；`env.cfg` 改动需确认 pack 实际读取的是 `configs/dshanpi_mcorew/buildroot/env.cfg` |
| 改 rootfs 内容（静态文件） | 放入 `t113-custom/debug-overlay/` 对应路径（如 `etc/`、`usr/bin/`），或 SDK `buildroot/t113_i_dshanpi_mcorew_overlay/` | `dev_build.sh`（post-build 后 overlay 覆盖到 target） |
| 改 Buildroot 配置/软件包 | `buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig` | `./build.sh autoconfig -o buildroot -i t113_i -b dshanpi_mcorew -n default -k linux-5.4` 后 `./build.sh` |
| 改 Qt 车机界面 | `board/m238hvn03-lvds/cockpit/drive.cpp`、资源 `cockpit/{alpine.png,*.ttf}` | `dev_build.sh`（post-build.sh 重编 `m238-drive`） |
| 改 CarPlay 接收端 | `board/m238hvn03-lvds/wireless/{receiver.cpp,mdns.cpp,audio-output.h,projection-output.h,adapt-allplay.py}`；上游 `AllPlay` 通过 `wireless/build.sh` 打补丁 | 需按 `t113-sdk-diff/docs/wireless.md#构建` 构建出 `$T113_WIRELESS_BUILD`，再在 SDK 环境导出后 `dev_build.sh`；未导出变量时镜像只含基础界面与发现程序 |
| 改显示/桥片 | `kernel/linux-5.4/.../lcd/testplus_lt9611.c`、`lt9611ctl.c` | `dev_build.sh`；板端 `lt9611ctl status` / `/sys/class/disp/disp/attr/sys` 验证 |
| 改无线驱动/固件 | `kernel/linux-5.4/drivers/net/wireless/aic8800/*`、`platform/.../firmware/aic8800/aic8800d80/*` | `dev_build.sh`（模块 ko + 固件进 rootfs） |
| 改 UDC/USB gadget | `board.dts` `&usbc0`、`config-5.4` USB 项、`debug-overlay/etc/init.d/S50usb-gadget`、`m238-adb` | `dev_build.sh`；检查 `ls /sys/class/udc` 与 `/sys/kernel/config/usb_gadget/*/UDC` |
| 改音频路由 | `S47testplus-audio`（amixer 控制项）、`audio-output.h` 缓冲参数 | `dev_build.sh`；板端 `amixer -c 0 contents`、`/proc/asound/card0/pcm0p/sub0/status` |
| 打包 / 烧录 | `dev_build.sh <tag>`、`flash_img.sh out/T113i_<tag>.img` | 烧录工具 `D:\APP\LYNX\app-0.1.0-rc.17-639332700788616839\bin\openixcli.exe` |

### 10.2 新增一个开机服务脚本模板

```sh
#!/bin/sh
# S60example: 简短说明用途/日志/状态码
LOG=/tmp/example.log
: > "$LOG"
log() { echo "[$(cut -d' ' -f1 /proc/uptime)] $*" >> "$LOG"; [ -d /mnt/tf ] && echo "$*" >> /mnt/tf/example.log; }

start() {
    log "start"
    # ... 业务逻辑，避免阻塞 rcS：耗时操作放子 shell 后台，结果写 /tmp/xxx-code
}
stop() { :; }

case "$1" in
    start) start ;;
    stop)  stop ;;
    *) echo "Usage: $0 start|stop"; exit 2 ;;
esac
exit 0
```

规范：只写 `/tmp`、`/run`、`/mnt/tf`（**不要依赖 `/root` 可写**）；必须 LF；耗时/可能挂死的操作放后台；把结果写成 `/tmp/*-code` 供 LED 或日志判读；`sh -n` 必须通过。

### 10.3 构建前检查清单

1. 改的是 `t113-custom/debug-overlay` 还是 SDK 源码？前者由 `sync_overlay.sh` 同步，后者直接改后 `dev_build.sh`。
2. 脚本是否 LF？`sync_overlay.sh` 会拦截 CRLF。
3. 内核配置改动是否同时反映到 `out/t113_i/kernel/build/.config`（menuconfig 直接改 `.config`；`config-5.4` 改动需重跑 autoconfig 或 menuconfig）。
4. `dev_build.sh` 输出的三行：`[OK] target rootfs 脚本与源码一致`、`sha256=...`，以及 `out/BUILD_LEDGER.tsv` 记录。
5. 烧录前确认 Windows 处于「按 7 禁用驱动程序强制签名」启动且 `openixcli scan` 能看到 `libusb:x:y`。
6. 烧录后取证优先级：TF 卡 `/mnt/tf/` 日志 > LED26 码计数 > HDMI 画面 / 手机搜 AP > 板端 shell（COM/SSH）。

### 10.4 调试入口备忘

```sh
# 板端（任一 shell：ttyS0 / ttyGS0 / ssh / COM）
cat /proc/cmdline
ls /sys/class/udc; ls /sys/class/net; ls -l /sys/class/gpio
cat /sys/kernel/config/usb_gadget/*/UDC 2>/dev/null
dmesg | grep -iE 'udc|sunxi_usb|gadget|aic8800|wlan'
cat /tmp/usb-code /tmp/wifi-code 2>/dev/null
lt9611ctl status; lt9611ctl edid
m238-lvds-test status; cat /sys/class/disp/disp/attr/sys
cat /run/t113-wireless/state; cat /run/m238-drive/keys 2>/dev/null
m238-control home; m238-control carplay; m238-control ok
t113-test status
```

---

## 11. 路径速查表

| 类别 | 路径 |
|---|---|
| 开发环境 / 任务 | `D:\Coding\Agent\Linux\t113-custom\DEV_ENV.md`、`open-dev.cmd` |
| 本仓库 overlay 源 | `D:\Coding\Agent\Linux\t113-custom\debug-overlay\etc\{init.d/*,inittab,network/interfaces}` |
| 构建脚本 | `t113-custom/{dev_build.sh,sync_overlay.sh,check_dev_env.sh,flash_img.sh}`；历史 `build_v3..v7.sh` |
| 输出镜像 | `t113-custom\out\T113i_<tag>.img`、`BUILD_LEDGER.tsv` |
| 文档 | `t113-custom/{ARCHITECTURE.md,TUTORIAL.md,PROGRESS.md,DEV_ENV.md,README.md}`、`diagrams/` |
| SDK 根 | WSL `/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5` |
| 内核源码 | `$SDK/kernel/linux-5.4`；配置 `device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/{board.dts,config-5.4}` |
| 用户态源码 | `$SDK/buildroot/buildroot-201902/board/m238hvn03-lvds/`（cockpit / wireless / post-build.sh / rootfs-overlay） |
| SDK overlay（实际生效） | `$SDK/buildroot/t113_i_dshanpi_mcorew_overlay/`、`board/m238hvn03-lvds/rootfs-overlay/` |
| 构建日志 | `/home/hxk/project/T113/logs/`（`dev_<tag>_build.log`、`dev_<tag>_pack.log`） |
| R6 差异包（只读参考） | `D:\Coding\Agent\Linux\t113-sdk-diff\`（`docs/*.md`、`overlay/`、`scripts/`） |
| 烧录工具 | `D:\APP\LYNX\app-0.1.0-rc.17-639332700788616839\bin\openixcli.exe` |
| 长期项目记忆 | `D:\Coding\Agent\Linux\.workbuddy\memory\` |

---

## 附：术语表

| 术语 | 含义 |
|---|---|
| FEL / FES | Allwinner BootROM USB 烧录模式（FEL 为 1f3a:efe8）；FES 为加载 FES1/U-Boot 后的刷写阶段 |
| Boot0 | 全志 SPL 阶段引导（`boot0_nand_sun8iw20p1.bin`） |
| UDC | USB Device Controller（`/sys/class/udc/4100000.udc-controller`） |
| configfs gadget | 用户态通过 `/sys/kernel/config/usb_gadget` 组合 USB 功能（acm/rndis/ffs…）并绑定 UDC |
| FunctionFS (ffs) | 用户态 USB 功能接口文件系统（ADB 使用） |
| iAP2 / MFi | Apple 配件协议 / Made for iPhone 认证（CarPlay 无线握手与认证） |
| UBI / UBIFS | NAND 闪存磨损均衡/坏块管理卷层与日志文件系统 |
| DRM-FB / disp2 | 全志显示子系统（DE 图层、DSI 控制器、sysfs `disp/colorbar`） |
| AW8010 | 底板音频功放（U1/U16），无 GPIO 使能 |
| AllPlay | 上游开源 CarPlay/AirPlay 协议实现（固定提交 `9086b0d5`） |
| TCON / LT9611 | MIPI DSI → HDMI 桥接芯片 |

---

*本文基于 2026-12-20 实际代码/配置/rootfs 盘点编写；涉及的路由、GPIO、脚本行为均以源码与板端 rootfs 为准。若修改了 overlay/内核/DTS，请同步更新 §4.2、§5、§8、§10 对应条目。*
