# T113-i（DshanPI mCore-T113iW）Headless 改造项目实施进展

- 记录时间：2026-12-19 22:48（GMT+8）
- 工作目录：`D:\Coding\Agent\Linux\t113-custom\`（WSL SDK：`/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`）
- 关联文档：`TUTORIAL.md`（完整复现教程）、`README.md`（早期 SDK 修补笔记）

---

## 1. 项目目标与验收标准

**目标**：把无屏、无串口排针、SPI NAND 为空的 DshanPI mCore-T113iW（底板 TEST PLUS V1.1）改造为可通过一根 Type-C 使用的 headless 开发板，并建立可离线取证的调试体系。

**验收标准**：
1. 自制 Tina5 镜像可经 FEL 稳定烧录并启动到 Linux 用户态（已达成）。
2. Type-C 接 PC 枚举 USB CDC-ACM 串口（或 RNDIS），获得 root shell（**未达成**）。
3. 板子起 `T113i-Diag` WiFi 热点（密码 `t113diag2026`），可 `ssh root@192.168.53.1`（**未达成**）。
4. 任意失败场景下能拿到板内日志定位根因（LED 通道已建，TF 卡日志通道 v7 已构建待验证）。

---

## 2. 当前状态总览（截至 22:48）

| 维度 | 状态 | 证据 |
|---|---|---|
| FEL 烧录链路 | ✅ 正常 | `openixcli scan` → `libusb:0:4`；`flash` 各分区 + Boot0/Boot1 全部 verify OK |
| Boot0 → U-Boot → 内核 → UBIFS → init → 用户态 | ✅ 已确认 | v3/v4/v5 观察到 S02 心跳/状态灯生效；LED26 3s 亮/3s 灭 |
| 板载可控 LED | ⚠️ 部分可用 | LED26（PB0/32）、LED25（PB6/38）实测可见；**LED18（PB1/33）、LED17（PB7/39）多次烧录后未见点亮**（原因待查：驱动/引脚/观测） |
| USB Gadget（ACM） | ❌ 未枚举 | v5/v6 烧后 PC 监控 50–90s 无 `VID_1D6B`、无 COM；官方 R6 镜像同样无枚举 |
| WiFi 热点 | ❌ 未出现 | 手机搜不到 `T113i-Diag`；v4–v6 均未起 |
| 有线网口 | ❌ 不可用（预期） | 内核未启 `CONFIG_STMMAC_ETH`；网卡 0 bps，不作判据 |
| 串口 | ❌ 当前不可用 | UART0 仅在 Type-C SBU；CH340 飞线方案未成功接通 |
| TF 卡日志通道 | 🟡 已构建待验证 | v7 镜像（sha256 `ac146b45…09260e`）已打包，等用户准备 FAT32 TF 卡后烧录 |

**一句话结论**：系统启动链路已彻底打通，问题收敛为「`S50usb-gadget` / `S33wifi-ap` 两个用户态脚本及其依赖（UDC/configfs/内核模块）在设备上的实际执行结果未知」。当前最大瓶颈是**缺可读日志**，故下一步用 TF 卡日志一次性取证。

---

## 3. 实施时间线

### 3.1 环境与 SDK（下午）

- 确认硬件：核心板 mCoreT113-iW V1.0（512 MiB DRAM + W25N02KV 256 MiB SPI NAND + AIC8800D80），底板 TEST PLUS V1.1，无 HDMI 模块。
- Win11 下 FEL 驱动被 HVCI/签名级别拦截 → 通过「高级启动按 7 禁用驱动强制签名」解决（仅当次启动有效）。
- 下载并校验：官方 R6 镜像、LYNX-Imager、`T113i_HDMI_R6_DEMO_sdk-diff.tar.gz`；基础 Tina5 SDK 从百度网盘分卷合并解压。
- 应用 R6 差异包，修补底包缺失（`chips/t113_i` 目录、`board.dts` 软链等）。
- 定位串口：底板无 UART0 排针（仅 Type-C SBU1/SBU2）；UART2/3 只挂 LED（LED26/18/25/17）。

### 3.2 定制与首次构建（16:00–17:32）

- 内核仅增 `CONFIG_USB_CONFIGFS_ACM=y`；buildroot 加 dropbear + root 密码；写 `S50usb-gadget`（acm + rndis、ttyGS0 root shell）。
- 解决 Ubuntu 24.04 编译老 buildroot 的一串问题：fakeroot→1.32.1、m4→1.4.19、Python 3.12 `imp` 垫片、qt5base `<limits>` 补丁、host sysroot `libudev.so.1`。
- 17:29 `./build.sh` 成功；17:32 `./build.sh pack` 成功（补 `chips/t113_i/{configs/default,bin}`、宿主机 busybox + i386 运行库）。
- 产物 `T113i_dshanpi_mcorew_headless.img`：sha256 `245c7b083f123e3c324bf18d9f211284c71bc2c27d677dc4489e5ab77a069ed1`。

### 3.3 首次烧录与「无 COM/RNDIS」排查（17:45–18:30）

- 17:45 首次烧录成功；重启后无任何 USB 枚举。
- 对比官方 R6：DTB（除 `__symbols__`）、pack 元数据 md5 全同；仅 boot0_nand/u-boot/boot.fex/rootfs/vmlinux 不同 → 不是打包/设备树问题。
- 官方 `m238-adb` 用同一 UDC（`4100000.udc-controller`）+ configfs，证实路线可行。
- 建 v2 调试镜像 `T113i_debug_diag.img`（sha256 `a66b06ec…6ad9c4`）：S50 健壮化 + 等待 60s + `/tmp/usb-gadget.log`/kmsg/ttyS2；新增 S01diag/S99diag（TF 卡 `t113-diag.log`）；改 `configs/dshanpi_mcorew/buildroot/env.cfg` console。

### 3.4 LED 定位与 v3（18:40–20:54）

- 产出 `led18_led26_marked.png`、`led_col_marked.png`：明确 4 颗可用 LED 与 GPIO 对应，及在板上的位置（TF 卡槽右侧、DC 座下方竖列）。
- 烧官方 R6 对照 → 同样无 USB/网口，排除「自编镜像独有问题」。
- v3 `T113i_debug_blink.img`（sha256 `08c82ddf…ae0240`）：`S02gpio-blink` 把 UART2 引脚改 GPIO，LED26 心跳 1Hz、LED18 每 8s 两下。
- 用户观察「电源旁灯在闪（很弱，常闪）」→ **确认系统已跑到用户态**（弱光是 2.2kΩ/0.6mA 正常现象），问题范围缩小到 USB gadget 及 S50 之前脚本。

### 3.5 v4：加状态灯与 WiFi 热点通道（21:00–21:12）

- `T113i_diag_v4.img`（sha256 `2b8e55eb…baedec`）：
  - S03 导出 PB6/PB7；S50 用 LED25 常亮=已启动、LED17 编码状态；
  - `S55wifi-ap` 尝试自动开热点 `T113i-Diag`，作为第二条取证/登录通道；
  - 撤掉 ttyS2 console/getty 避免与 GPIO 冲突；恢复 env.cfg `console=ttyS0,115200`。
- 结果：烧后无可枚举 USB；WiFi 未出现；LED25 亮、LED17/18 观测不到。

### 3.6 v5：慢编码 + WiFi 提前（21:30–21:52）

- 文档级修正：确认 `CONFIG_USB_GADGET/LIBCOMPOSITE/CONFIGFS/ACM/SUNXI_UDC0` 均在；DTS `usbc0` device 模式、`usb_port_type=0`。
- `T113i_diag_v5.img`（sha256 `fa0207b4…e95b1a`）：
  - S02：LED26 3s/3s 慢心跳；S03 导出 PB6/PB7/PB0/PB1；
  - S33 提前到 S50 之前加载 AIC8800 并起热点；S35/S45/S55 置空；S50 用 LED25 常亮 + LED17 闪 N 下表示状态码 1–6。
- 烧后实测（22:06 用户反馈）：**LED25 常亮、LED26 正常；LED17、LED18 没看到亮；搜不到 WiFi；PC 侧 75s 无新 USB 设备**。
- 分析发现潜在缺陷：① S33 日志写 `/root/wifi-ap.log`，若 `/root` 写入异常会让脚本静默退出（这能解释 LED18 完全不亮）；② S33 若在 `insmod` 卡死会阻塞 S50；③ LED17/18 不可靠，不能再作为唯一信道；④ S99diag 历史版本存在换行被压扁的语法错误，从未执行成功。

### 3.7 v6：LED26 双段编码 + WiFi 后台化（22:10–22:32）

- `T113i_diag_v6.img`（sha256 `fd453d54…4c5b83`）：22:19 烧录成功（分区+Boot0/1 全 verify）。
- 改动：
  - **只依赖确认可见的 LED26 + LED25**：LED25 常亮=S50 已到；LED26 每轮「A 串（USB 码）→ 长暗 6s → B 串（WiFi 码）→ 长暗 6s」，每串 N 次 1s 亮/1s 灭；并在关键卡点前**先写中间码**（写 UDC 前先写 5，卡死即永远停 5）；
  - S33 改为**启动后台子 shell** 后立刻返回，不再阻塞 S50；日志双写 `/tmp` 与 `/mnt/tf`；
  - S50 日志双写 `/tmp` 与 `/mnt/tf`，失败路径补 UDC/平台设备/dmesg 快照；
  - S35/S45/S55 重写为干净空脚本（LF）；S99diag 重写修复语法。
- 烧后结果（22:32 用户反馈）：**仍搜不到 WiFi，LED25 常亮**；用户未回报 LED26 两串次数；PC 侧 50s 无 USB/COM 枚举。
- 用户判断 LED 试错效率低，决定改用 TF 卡。

### 3.8 v7：TF 卡全量日志版（22:33–22:35，已打包待烧）

- `T113i_diag_v7.img`（sha256 `ac146b45dc4a8a05e7a647a232977dd0c5a52e4968a4363e3340ea338409260e`，144,149,504 B）。
- 改动：
  - `S01diag`：重写，开机即尝试以 `vfat,utf8=1,shortname=mixed` 挂载 `/dev/mmcblk0p1` 或 `/dev/mmcblk0` 到 `/mnt/tf`（最多 15s），保留挂载点供后续脚本使用；
  - `S33wifi-ap`：后台任务，日志同时追加到 `/mnt/tf/wifi-ap.log`；失败时导出 `dmesg-wifi.txt`；步骤码 1=无 .ko / 2=insmod 失败 / 3=无 wlan0 / 4=hostapd 失败 / 5=成功；
  - `S50usb-gadget`：日志双写 `/mnt/tf/usb-gadget.log`；code 1 路径补充 `/sys/class/udc`、UDC 平台设备列表、`of_node/compatible`、dmesg 中 `udc/sunxi_usb/gadget` 过滤并导出 `dmesg-usb.txt`；bind 失败附 dmesg tail；
  - `S99diag`：修复语法后重写，汇总所有 `/tmp` 日志 + `lsmod`、`ls /lib/modules`、`ip addr`、`/proc/mounts`、gadget 树、UDC state 到 `t113-diag.log`，复制关键日志与 `dmesg-full.txt`、`lsmod.txt`，并写 `DONE.TXT` 标记完成。
- 构建校验：`sh -n` 通过，target 与源 md5 四个关键脚本全部 MATCH，`build12.log`/`pack11.log` 均成功。
- 状态：**等待用户提供 FAT32 TF 卡 → 按 FEL+RESET → 烧 v7 → 读卡取证**。

---

## 4. 镜像版本台账

| 版本 | 文件（`t113-custom\out\`） | sha256 | 核心变化 | 结果 |
|---|---|---|---|---|
| base | `T113i_dshanpi_mcorew_headless.img` | `245c7b083f123e3c324bf18d9f211284c71bc2c27d677dc4489e5ab77a069ed1` | 首个自制 headless 镜像（acm+rndis，dropbear） | 烧录 OK，无枚举 |
| v2 | `T113i_debug_diag.img` | `a66b06ec…6ad9c4` | S50 健壮化 + S01/S99 TF 早期快照 + ttyS2 console | 无枚举，无日志渠道验证 |
| v3 | `T113i_debug_blink.img` | `08c82ddf…ae0240` | S02 LED26 心跳/LED18 双闪 | **确认到用户态** |
| v4 | `T113i_diag_v4.img` | `2b8e55eb…baedec` | S03 状态灯 + S55 WiFi 热点 | 无 USB，无 WiFi，LED17/18 未见 |
| v5 | `T113i_diag_v5.img` | `fa0207b4…e95b1a` | LED26 慢心跳、LED17 状态码、S33 提前 WiFi、S35/45/55 置空 | LED25/26 正常，LED17/18 不亮，无 WiFi/USB |
| v6 | `T113i_diag_v6.img` | `fd453d54…4c5b83` | LED26 双段编码、WiFi 后台化、日志双写、脚本重写 | LED25 常亮、无 WiFi、无 USB（未回报 LED 计数） |
| **v7** | `T113i_diag_v7.img` | `ac146b45dc4a8a05e7a647a232977dd0c5a52e4968a4363e3340ea338409260e` | TF 卡全量日志 + 深挖 UDC/dmesg 快照 | **已构建打包，待烧录取证** |

> 烧录日志：`flash.log`、`flash2.log`、`flash3.log`、`flash4_r6.log`、`flash5_blink.log`、`flash6_v4.log`；监控日志：`watch3.log`、`watch4_r6.log`、`watch5_blink.log`、`enum_watch2.log`。

---

## 5. 已确认结论（根因/事实）

1. **硬件与打包链路没有问题**：自研镜像可烧录、可校验、可启动到 init；DTB 与官方 R6 一致（除符号表），pack 元数据 md5 一致。
2. **系统能到用户态**：S02 的 LED26 心跳被肉眼确认；LED25 由 S50 置常亮说明 `rcS` 至少执行到了 S50 开头。
3. **网口 0 bps 不是启动判据**：内核 `CONFIG_STMMAC_ETH` 未开启，GMAC 驱动未工作。
4. **LED 亮度很弱属设计正常**：2.2 kΩ 上拉、约 0.6 mA；只能靠贴近观察。
5. **UART0 不可直接使用**：只在 Type-C SBU1/SBU2，无排针；CH340 需飞线到 LED 阴极（UART2/3）。
6. **脚本层已排除的坑**：LF/语法问题（S35/S45 曾挤行、S99 曾有语法错误）已全部重写并由 `sh -n` 校验；日志写 `/root` 风险已改为 `/tmp` + `/mnt/tf`。
7. **中间码策略**：在 `echo UDC > UDC` 前先置 code=5，可区分「卡死在 bind（内核态）」与「后续逻辑失败」。

---

## 6. 未确认问题（当前阻塞）

| # | 问题 | 现状 | 待取证点（v7 TF 日志） |
|---|---|---|---|
| Q1 | USB gadget 为何不枚举？ | `S50` 是否走到 bind、UDC 是否存在、configfs 是否可写均未知（v5/v6 的 LED17/18 均不可见） | `usb-gadget.log` 的 `udc=[...]`、`CODE=`、`bind rc=`、`gadget tree`；`dmesg-usb.txt` 中 `sunxi_usb/udc/gadget` |
| Q2 | `/sys/class/udc` 是否为空（sunxi-udc 是否 probe）？ | 内核配置齐全（`USB_SUNXI_UDC0=y` 等），DTS `usb_port_type=0`；官方 R6 也没枚举，不排除板级/硬件 VBUS/Type-C 问题 | `udc` 列表与平台设备 `of_node/compatible`、`udc-controller` 的 probe 日志 |
| Q3 | WiFi 为何没有热点？ | 模块是否存在/vermagic 是否匹配、insmod 是否报错、wlan0 是否出现、hostapd 是否失败均未知 | `wifi-ap.log`：`release`、`modules=[...]`、`insmod ...`、`INMOD` 返回、`wlan0` 等待结果、`hostapd rc=`、`dmesg-wifi.txt` |
| Q4 | 为何 LED17/LED18 多次不亮？ | PB7=gpio39、PB1=gpio33；S03/S02 同循环导出 gpio38 成功、39 未见；原因可能为引脚被其他驱动占用/复用异常/硬件虚焊或观测位置错误 | v7 后仍可关注 `led-pins.log`/`gpio-blink.log`；后续可改在可见 LED 上确认 |
| Q5 | `/root` 是否可写？ | S33 旧版直接 `exec >> /root/wifi-ap.log` 存在静默退出风险（v5 现象疑似） | v7 日志写入 `/tmp` 与 `/mnt/tf` 规避；必要时 `S99diag` 补 `/root` 写入测试 |

**当前主要假设（按可能性排序）**：
- A. `sunxi-udc` 未注册出 UDC（probe 失败/依赖缺失/端口配置），S50 code=1；
- B. UDC 存在但写 `UDC` 失败或卡住（与 `usb_manager`/USB 角色冲突），code=5；
- C. configfs 挂载点/目录在镜像中异常，code=2；
- D. WiFi 侧模块未进 rootfs 或 `vermagic` 不匹配，code=1；
- E. hostapd 环境缺依赖/信道被拒，code=4。

---

## 7. 下一步计划（v7 取证后分支）

**立即步骤**
1. 用户准备 FAT32 TF 卡插入板子（空白卡即可）。
2. 用户按 **FEL + RESET** → 我执行 `openixcli scan` → `openixcli flash ... T113i_diag_v7.img`。
3. 烧后等 ≥60s，看卡根目录是否出现 `DONE.TXT`；断电拔卡插 PC，读取/拷出卡内日志（建议拷到 `t113-custom\tflog\`）。

**按日志分支处理**
- 若卡未挂载/无文件：检查 `S01diag` 是否在 rootfs、卡是否 FAT32、分区号不是 `mmcblk0p1`（整卡 `mmcblk0` 也试过）、内核 MMC 驱动是否识别卡（dmesg 无 mmc 相关则改回 LED 计数或另想办法）。
- 若 `usb-gadget.log` 显示 **no UDC（code 1）**：核查 `udc-platform` 设备、compatible、probe 日志；对比官方内核 `.config` 是否缺 UDC 相关依赖（如 `EXTON`/`USB_PHY`/`SUNXI_USB_MANAGER` 交互）；必要时在 DTS 关闭 `usb_manager` 或改为 gadget-only；同时复查 `usb_port_type` 与 VBUS 检测。
- 若停在 **code 5**：看 `bind rc`/dmesg；排查是否被 `usb_manager` 占用、UDC 状态、是否需先写 `soft_connect` 或 `sunxi` 特有节点；可退化试 `g_serial` 模块路线或仅 `rndis`/`mass_storage` 对照实验。
- 若 **code 6 但 PC 无枚举**：转向主机侧/线路（换线、换口、确认数据线、Type-C CC、VBUS 5V 是否到达、主机端驱动），并观察 dmesg 是否有 setup 包。
- 若 `wifi-ap.log` 显示 **无 .ko（code 1）**：核对 buildroot 是否编进 `aic8800_bsp/fdrv.ko` 及 `depmod` 后的 `/lib/modules/$(uname -r)` 路径（`vermagic` 带 `+` 的情况脚本已尝试去掉 `+`）；
- 若 **insmod 失败（code 2）**：按 `dmesg-wifi.txt` 处理（常见：缺固件文件、`cfg80211`/`mac80211` 未编入、SDIO/USB 总线驱动缺失）；
- 若 **无 wlan0（code 3）**：核对供电/复位 GPIO（DTS `wlan_regon=PB12`、`rfkill` 节点）、卡片硬件是否为 USB/SDIO 接口以及对应主机驱动；
- 若 **hostapd 失败（code 4）**：按日志调整信道/驱动参数，或先起 `wpa_supplicant`/测试 `iw dev` 验证驱动能力。

**中期**
- USB 与 WiFi 至少打通一条后，直接 `ssh root@192.168.53.1` 或 COM 口交互，后续调试不再依赖烧镜像。
- 恢复/完善 README 与本进展文档；把最终可用镜像另存为正式版（如 `T113i_headless_r1.img`）。
- 可选：启用 `CONFIG_STMMAC_ETH` + RTL8211F 补齐千兆网口；修复 LED17/18 引脚复用；将脚本改为纯 ASCII 注释以便 Windows 查看。

---

## 8. 当前文件清单（`D:\Coding\Agent\Linux\t113-custom\`）

- **文档**：`TUTORIAL.md`、`PROGRESS.md`（本文）、`README.md`
- **源 overlay**：`debug-overlay/etc/init.d/{S01diag,S02gpio-blink,S03led-pins,S33wifi-ap,S35aic8800,S45wireless-selftest,S50usb-gadget,S55wifi-ap,S99diag}`、`debug-overlay/etc/inittab`、`debug-overlay/etc/network/interfaces`
- **构建/打包脚本**：`build_v3.sh`、`build_v4.sh`、`build_v5.sh`、`build_v6.sh`、`build_v7.sh`、`pack_v3.sh`、`pack_v4.sh`、`pack_v5.sh`、`pack_v6.sh`
- **镜像**：`out/` 下 7 个（见第 4 节台账；最新为 `T113i_diag_v7.img`）
- **核对脚本**：`chk_*.sh`、`inspect_*.sh`、`diff_usbcfg.sh`、`extract_pdf*.py`、`chk_cfg*.sh`、`chk_dts*.sh`
- **标注/截图**：`led18_led26_marked.png`、`led_col_marked.png`、`board_v11.png` 等
- **烧录与监控日志**：`flash*.log`、`watch*.log`、`enum_watch2.log`
- **待建目录**：`tflog\`（用于存放从 TF 卡拷出的日志）

---

## 9. 风险与注意事项

| 风险 | 说明/对策 |
|---|---|
| Win11 驱动签名 | 重启后 FEL 可能变感叹号 39；每次烧录前确认仍处于「按 7」启动 |
| 假性烧录失败 | 末尾 `Failed to open device: Device not found` 属正常；以分区 `verified` 为准 |
| 误把网口当判据 | 当前内核无 STMMAC，网口永远不通，勿据此判断镜像 |
| LED 观测误差 | 灯极暗且 LED17/18 存疑；v7 起以 TF 日志为准，LED 仅作辅助 |
| TF 卡格式/分区 | 必须 FAT32；`mmcblk0p1` 不存在时脚本会试整卡 `mmcblk0`；exFAT/NTFS 挂不上 |
| 卡热插拔 | 写完 `DONE.TXT` 并 `sync`；建议断电后拔卡，避免日志丢失 |
| 脚本编码 | Windows 侧编辑务必 LF；构建脚本已内置 `sh -n` 校验与 md5 比对 |
| 未测量项 | LED17/18 不亮的硬件/软件原因尚未定论，勿在后续新脚本再依赖它们 |
