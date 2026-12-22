# Plan 1：T113-i 无屏场景「板端画面投送到电脑 / Android 手机」方案制定与开发文档

> 适用硬件：DshanPI mCore-T113iW V1.0（512 MiB DRAM + W25N02KV 256 MiB SPI NAND）+ 底板 TEST PLUS V1.1（LT9611 DSI→HDMI、AIC8800D80、RTL8211F）
> 适用软件：Tina5 SDK5 / Linux 5.4.61 / Buildroot 2019.02 / Qt 5.11.3（linuxfb），基线 = 底包 + R6 overlay + `t113-custom` headless 层
> 编写日期：2026-12-20 · 状态：方案待评审（未开始编码）
> 关联文档：[ARCHITECTURE.md](ARCHITECTURE.md)（系统分层/显示链路）、[PROGRESS.md](PROGRESS.md)（当前调试状态）、[TUTORIAL.md](TUTORIAL.md)（构建/烧录）、`t113-sdk-diff/docs/{wireless.md,projection.md,lt9611-handoff.md}`

---

## 目录

1. [目标与非目标](#1-目标与非目标)
2. [现状盘点：当前有哪些可用/不可用的通道](#2-现状盘点当前有哪些可用不可用的通道)
3. [方案矩阵与选型结论](#3-方案矩阵与选型结论)
4. [方案 A：HDMI → USB 采集（零板端改动，可立即验证）](#4-方案-ahdmi--usb-采集零板端改动可立即验证)
5. [方案 B：板端截屏推流 `t113-mirror`（软件主线）](#5-方案-b板端截屏推流-t113-mirror软件主线)
6. [方案 C：USB UVC gadget（板子当 USB 摄像头）](#6-方案-cusb-uvc-gadget板子当-usb-摄像头)
7. [方案 D：TF 卡定时快照（零网络兜底）](#7-方案-dtf-卡定时快照零网络兜底)
8. [实施计划与里程碑](#8-实施计划与里程碑)
9. [测试与验收](#9-测试与验收)
10. [风险与回退](#10-风险与回退)
11. [与现有代码 / 文档的挂接点](#11-与现有代码--文档的挂接点)
12. [附录：命令与配置速查](#12-附录命令与配置速查)

---

## 1. 目标与非目标

### 1.1 目标

板子没有屏幕、没有串口排针、USB gadget 与 WiFi 均未打通。本文要解决的是：**在后续开发调试中，如何把板子「当前显示输出」看到，且优先能在电脑与 Android 手机上查看。**

具体场景：

| 场景 | 期望 |
|---|---|
| S1 | 电脑上实时看到板子画面（Qt 界面 / 测试图 / CarPlay 画面），用于验证 UI 与投屏功能 |
| S2 | Android 手机上实时看到同一画面，用于脱离桌面环境的现场调试 |
| S3 | 板子无网络时，仍能拿到「某一时刻的画面」用于离线判读 |
| S4 | 长期不依赖「碰运气看 LED」；投屏本身可作为第二套在线调试入口 |

### 1.2 非目标（本 Plan 不做）

- 不做「手机画面投到板子」——那是 R6 已有的 CarPlay / m238-projection 接收端，方向相反。
- 不做音频回传到手机/电脑（可作为 Plan 2 扩展）。
- 不做公网远程（仅局域网 / USB 直连；不引入鉴权体系之外的穿透）。
- 不改动 CarPlay 认证、MFi 身份相关代码与目录。

### 1.3 判定标准（Definition of Done）

1. 电脑浏览器打开 `http://<板端IP>:8080/` 能看到板端画面，且延迟 < 2 s、≥ 3 fps、连续 10 分钟不崩。
2. Android 手机在同一网络下用浏览器打开同一地址可看；或用 UVC 采集方案在手机相机 App 中可看。
3. 板端服务异常时，`/tmp/mirror-code` 与 `/tmp/mirror.log` 能定位到失败步骤（延续现有 `/tmp/*-code` 约定）。
4. 不引入对 TF 卡的持续写入（避免 UBIFS 磨损），帧数据全部走内存。
5. 关掉 `S60mirror` 后系统行为与本 Plan 之前完全一致（可回退）。

---

## 2. 现状盘点：当前有哪些可用/不可用的通道

| 通道 | 现状 | 证据 | 对本 Plan 的影响 |
|---|---|---|---|
| HDMI 输出（LT9611，DSI 4-lane，1080p） | ✅ 实机出过画面（2026-12-14 用户确认 HDMI 上出现 CarPlay 画面） | [ARCHITECTURE.md §7.1](ARCHITECTURE.md)、`t113-sdk-diff/docs/wireless.md` | **方案 A 的前提**；同时 LT9611 需要 HPD/EDID，接采集卡正好提供 |
| `/dev/fb0`（1920×1080，`fb0_format=0`） | ✅ 存在，Qt 走 linuxfb | `board.dts` `fb0_width/height/format`；`S99m238lvds` | **方案 B 的主抓帧源** |
| DE 视频层（AWStreamPlayer/CarPlay 视频） | ✅ 独立于 fb0 的硬件图层 | [ARCHITECTURE.md §7.1](ARCHITECTURE.md) | **重要限制**：`/dev/fb0` 抓不到视频层，见 §5.2 |
| disp 控制器截屏（`capture_dump`） | 🟡 文档记录曾用于截屏取证，未在本仓库代码中确认 | `t113-sdk-diff/docs/wireless.md`（"显示控制器 capture_dump 截图"） | 方案 B 的「含视频层」增强后端，需先验证（§5.2.2） |
| 以太网（RTL8211F + GMAC） | 🟡 DTS `gmac0`/`mdio0` 为 `status="okay"`、`CONFIG_SUNXI_GMAC=y`，但历史观察 eth0 不可用/0 bps | `board.dts` L1018-1029、config-5.4 L89、PROGRESS §9 | 方案 B 的**首选传输**，需一次内核/驱动实测（§5.4.1） |
| WiFi AP（AIC8800D80） | ❌ `S33wifi-ap` 未出 `T113i-Diag` | PROGRESS §6 Q3 | 方案 B 的备选传输（§5.4.2） |
| USB0 Device gadget（ACM/RNDIS） | ❌ PC 侧无枚举、无 COM | PROGRESS §6 Q1/Q2 | 方案 B 的备选传输 + 方案 C 的前提（§5.4.3、§6） |
| USB1 Host | ✅ 硬件在，用于接收盒/键鼠 | [ARCHITECTURE.md §7.4](ARCHITECTURE.md) | 不影响；UVC 方案不占 Host |
| UART0 | ❌ 仅在 Type-C SBU1/SBU2 | TUTORIAL §1.1 | 不能作为调试画面通道 |
| TF 卡 | 🟡 v7 起写诊断日志（待烧录验证） | PROGRESS §3.8 | 方案 D 的落地介质 |

> 关键结论：**当前唯一确定可用的「画面出口」是 HDMI**。任何纯软件投屏方案都必须先解决一条数据通道（以太网 / WiFi / USB），这决定了 Plan 1 必须分「立即可用」与「需要打通传输」两条腿走。

---

## 3. 方案矩阵与选型结论

| 方案 | 原理 | 板端改动 | 额外硬件 | 电脑 | Android | 是否能看 DE 视频层 | 落地难度 |
|---|---|---|---|---|---|---|---|
| **A. HDMI → USB 采集** | HDMI 输出接 UVC 采集卡，主机当摄像头看 | 无 | HDMI 线 + UVC 采集卡（约 ¥50–200） | OBS/PotPlayer/ffplay | UVC App（USB Camera 等） | ✅ 完整输出 | ★（今天就能做） |
| **B. 板端截屏推流** | `t113-mirror` 抓帧 → JPEG → HTTP MJPEG | 新增 1 个二进 + 1 个开机脚本 | 无 | 浏览器 | 浏览器 | ⚠️ fb0 不含；`capture_dump` 后端可含（待验证） | ★★★ |
| **C. USB UVC gadget** | 板子通过 configfs 把自己变成 USB 摄像头 | 内核配置 + uvc-gadget 应用 | 无（需 USB 数据线） | OBS/相机 App | 相机 App | 取决于抓帧源 | ★★★★（且依赖 UDC 修复） |
| **D. TF 卡定时快照** | 每 N 秒抓一帧存 TF 卡，断电后读卡 | 复用 B 的抓帧代码 | TF 卡 | 读卡看 JPG | 读卡看 JPG | 取决于抓帧源 | ★（半静态） |

**选型结论**

1. **立刻执行：方案 A**——不写一行板端代码，先把「HDMI 到底有没有画面」这件事变成确定性事实；这张采集卡后续还能作为方案 B 的**对照真值**（B 抓到的画面与 A 的 HDMI 输出逐帧对齐）。
2. **主线开发：方案 B**——唯一能同时覆盖「电脑 + Android」且不需要每次插拔硬件的方案；MJPEG 走浏览器，客户端零安装。
3. **方案 C 暂时挂起**：收益（手机原生相机 App 直接看）不如成本（依赖当前未解决的 UDC 问题 + 内核 UVC 选项 + 用户态程序），列为 Plan 1 的可选延伸。
4. **方案 D 作为兜底**：板端网络长期不可用时，仍能拿到画面用于判读，且开发量极小（复用 B 的抓帧函数 + 定时存盘）。

**推荐落地组合**：`A（立即可用） + B（主线） + D（兜底）`，传输通道优先级 **以太网 > WiFi AP > USB RNDIS/ADB**。

---

## 4. 方案 A：HDMI → USB 采集（零板端改动，可立即验证）

### 4.1 拓扑

```mermaid
flowchart LR
  BOARD["T113-i 板<br/>LT9611 → HDMI 1080p"] -- "HDMI 线（含 HPD/EDID）" --> CAP["UVC 采集卡<br/>HDMI→USB2.0/3.0"]
  CAP -- "USB-A / USB-C" --> PC["电脑<br/>OBS / PotPlayer / ffplay"]
  CAP -- "USB-C OTG（需支持 UVC 的手机）" --> PHONE["Android 手机<br/>USB Camera / CameraFi"]
```

### 4.2 前置确认（10 分钟内可完成）

| 检查项 | 方法 | 通过判据 |
|---|---|---|
| 底板是否装有 LT9611 HDMI 模块 | 目视底板 HDMI 座 / 模块丝印；文档中「无 LT9611 HDMI 模块不影响本方案」指 headless 基线，不等于实物一定有 | 有 HDMI 输出座 |
| 板端是否初始化 HDMI | 接上采集卡后看 `S32lt9611` 是否成功（HDMI 采集卡提供 HPD，比空接更易成功） | `/tmp`、TF 卡日志中 `lt9611ctl` 返回 0 |
| 是否为「无画面」而非「无输出」 | 板端执行 `m238-lvds-test bars` 打 TCON 色条 | 采集端看到彩条 → 输出链路 OK，问题在上层应用 |

### 4.3 电脑侧操作

```powershell
# 1) 设备管理器确认出现「USB Video Device」/「UVC Camera」
# 2) 最轻量预览（需 ffmpeg）
ffplay -f dshow -i video="USB Video" -fflags nobuffer -flags low_delay

# 3) 记录设备名
ffmpeg -list_devices true -f dshow -i dummy
```

- OBS：来源 → 视频采集设备 → 选该设备 → 分辨率 1920×1080（若采集卡只支持 1080p30 就选 30）。
- VLC / PotPlayer：打开设备 → 选摄像头。

### 4.4 Android 手机侧操作

1. 手机需支持 **USB-C OTG + UVC 主机模式**（近 3 年中高端机型基本支持；部分机型需在设置中打开 OTG）。
2. 安装 UVC 类 App：`USB Camera`（通用 UVC 预览）、`CameraFi`、`OTG View` 等。
3. 采集卡直插手机；若采集卡功耗大导致掉线，用 **带供电的 OTG Hub**。
4. 注意：手机侧看到的是「摄像头画面」，不是「投屏」，无法在手机端反向操作板子（触摸回传另见 §5.6 的扩展）。

### 4.5 验收

- [ ] 采集端能稳定显示板端 Qt 界面 ≥ 5 分钟，无花屏/黑屏。
- [ ] `m238-lvds-test bars` / `normal` 切换时采集画面同步变化。
- [ ] 记录采集卡型号、支持的输入分辨率/帧率、是否支持 1080p60（供方案 B 做对照）。

---

## 5. 方案 B：板端截屏推流 `t113-mirror`（软件主线）

### 5.1 总体架构

```mermaid
flowchart TB
  subgraph BOARD["板端（T113-i）"]
    FB["/dev/fb0<br/>1920×1080 ARGB8888<br/>（Qt / UI 层）"]
    DISP["disp2 capture_dump<br/>（可选：含 DE 视频层）"]
    MIR["t113-mirror<br/>抓帧 → 缩放 → JPEG → HTTP"]
    FB --> MIR
    DISP -. 待验证 .-> MIR
    MIR --> IP["wlan0 192.168.53.1<br/>eth0 192.168.9.1<br/>usb0 192.168.7.1"]
  end
  IP -- "HTTP :8080" --> PC["电脑浏览器 / VLC"]
  IP -- "HTTP :8080" --> PH["Android 浏览器"]
  MIR --> LOG["/tmp/mirror.log<br/>/tmp/mirror-code"]
```

设计原则：

1. **单进程、无依赖**：C + libjpeg，不引入 Qt/网络框架，避免与 `m238-drive` 抢资源。
2. **只读抓帧**：绝不写 fb，不影响 Qt 与 CarPlay。
3. **有界内存**：只保留「最新一帧」，编码跟不上就丢帧，绝不排队（防止内存膨胀）。
4. **变化检测**：画面静止时跳过编码，CPU 占用接近 0（调试时大部分时间是静止界面）。
5. **可替换抓帧后端**：`--src fb|capture`，便于后续接入 DE 视频层。
6. **失败可诊断**：延续现有约定，写 `/tmp/mirror-code`（1=无 fb0 / 2=打开失败 / 3=端口占用 / 4=编码失败 / 5=运行中）。

### 5.2 抓帧后端

#### 5.2.1 后端一：`/dev/fb0`（默认，先落地）

| 项 | 值 / 依据 |
|---|---|
| 节点 | `/dev/fb0` |
| 分辨率 | 1920×1080（`board.dts` `fb0_width/height`） |
| 像素格式 | `fb0_format = <0>` → 32bpp（内存序 B,G,R,A），用 `FBIOGET_VSCREENINFO`/`FBIOGET_FSCREENINFO` 运行时读取，不硬编码 |
| 抓帧方式 | `mmap` 后整帧 `memcpy` 到本地缓冲（约 8.3 MB/帧，一次拷贝 ~3–6 ms） |
| 能抓到什么 | Qt 界面、`m238-fb-bars` 色条、任何往 fb0 绘制的内容 |
| **抓不到什么** | **DE 独立视频层**（CarPlay H.264 经 `AWStreamPlayer` 上屏的内容）——这是硬件图层，不进 fb0 |

> 想验证「fb0 抓帧链路是否通」时，**必须用 `m238-fb-bars`（直接写 fb0）**，而不是 `m238-lvds-test bars`（TCON 色条，可能绕过 fb0）。

#### 5.2.2 后端二：disp `capture_dump`（增强，待验证）

先验证存在性与语义（在 WSL SDK 中或板端）：

```sh
# 板端
ls -l /sys/class/disp/disp/attr/            # 是否出现 capture_dump / capture_type
cat /sys/class/disp/disp/attr/capture_type 2>/dev/null
# SDK 源码侧确认实现与输出路径/格式
grep -rn "capture_dump" kernel/linux-5.4/drivers/video/fbdev/sunxi/disp2/ | head
```

验证通过后再实现 `--src capture`：读 sysfs 触发一帧捕获，按 SDK 实际输出（路径/格式可能是 NV12 或 ARGB）转成 RGB 再编码。**未验证前不写进默认路径**，避免主线被阻塞。

#### 5.2.3 后端三：Qt 内部截图（仅特殊场景）

`m238-drive --preview <assets> <outdir>` 已能 `grab()` 出 PNG（`drive.cpp` L478-505），但它会拉起第二个 Qt 实例、依赖 UI 资源目录，**只适合一次性出图**，不适合实时推流。作为「确认页面渲染正确」的旁证工具保留。

### 5.3 编码与协议

| 项 | 选择 | 理由 |
|---|---|---|
| 编码 | JPEG（libjpeg-turbo，Buildroot `BR2_PACKAGE_JPEG` 已可用） | 免客户端插件；编码成本低；可调质量 |
| 传输 | HTTP/1.0 长连接 `multipart/x-mixed-replace`（MJPEG） | 浏览器原生支持（PC Chrome/Edge、Android Chrome），零安装 |
| 端点 | `/`（HTML 页）、`/stream.mjpg`（流）、`/snap.jpg`（单帧）、`/stat`（JSON 状态） | 调试友好；`/snap.jpg` 还能配合 `curl` 做自动化校验 |
| 默认参数 | 缩放 1/2（960×540）、3 fps、质量 60 | 见 §5.5 预算 |
| 认证 | 可选 `?k=<token>`，token 存 `/etc/t113-mirror.conf`（缺省仅在局域网监听） | 局域网内先简单；避免 `0.0.0.0` 裸奔到不可信网络 |
| 并发 | 最多 2 个客户端（其余拒绝） | A7 双核资源有限 |

**HTTP 响应头（流）**

```
HTTP/1.1 200 OK
Content-Type: multipart/x-mixed-replace; boundary=frame
Cache-Control: no-store

--frame
Content-Type: image/jpeg
Content-Length: <N>

<JPEG bytes>
```

### 5.4 传输通道（三选一，按优先级）

#### 5.4.1 以太网（首选）

现状：`board.dts` 的 `&gmac0`、`&mdio0` 都是 `status="okay"`，PHY 节点 `ethernet-phy@1`（reset PE16，max-speed 1000），`config-5.4` 有 `CONFIG_SUNXI_GMAC=y`、`CONFIG_REALTEK_PHY=y`；但 ARCHITECTURE/PROGRESS 记录「eth0 不可用、0 bps」。因此这是一次**待实测的软件缺口**，不是硬件缺失。

实施步骤：

1. 板端确认：`ip link` / `dmesg | grep -iE 'gmac|eth0|phy|8211'`。
2. 若驱动未 probe：核对 `config-5.4` 是否缺 `CONFIG_PHYLIB`、`CONFIG_MDIO_DEVICE`、`CONFIG_NET_VENDOR_*` 相关依赖，`./build.sh menuconfig` 补全后重编。
3. 若无 link：检查 PHY 复位（PE16）、RGMII delay（`tx-delay/rx-delay`）与网线对端。
4. 打通后固定地址：`eth0 = 192.168.9.1/24`（沿用 `/etc/network/interfaces`），电脑网卡设 `192.168.9.2/24` 直连，浏览器开 `http://192.168.9.1:8080/`。
5. 验收：`ping` 稳定、`curl -o /dev/null -w '%{speed_download}' http://192.168.9.1:8080/stat`。

> 这条通道**与 USB/WiFi 的两个未解问题完全解耦**，是最值得先修的一条。

#### 5.4.2 WiFi AP（备选）

先解决 `S33wifi-ap` 的 `wifi-code`（PROGRESS §7 分支 D/E），再用 `T113i-Diag / t113diag2026` 连入，`http://192.168.53.1:8080/`。

风险：`wireless.md` 记录 5 GHz 弱信号下丢包严重（最低 −83 dBm，150 包仅 0–15 应答）。**MJPEG 对丢包极敏感**，因此 WiFi 通道下默认降到 480×270 / 2 fps，并保留「静止不编码」策略。

#### 5.4.3 USB RNDIS / ADB（第三条）

依赖 UDC 修复（PROGRESS Q1/Q2）：

- PC：`adb forward tcp:8080 tcp:8080` → 浏览器 `http://127.0.0.1:8080/`（完全不需要网络栈）。
- Android：RNDIS 起 `usb0=192.168.7.1` → 手机开「USB 网络共享/以太网」→ 浏览器 `http://192.168.7.1:8080/`。
- 说明：`S50usb-gadget` 已预留 RNDIS 分支但当前只建 ACM（ARCHITECTURE §7.4 step 8），启用时需同时加 `rndis.usb0` 功能并配 dnsmasq。

### 5.5 性能与带宽预算（T113-i 双核 A7 @1.2 GHz）

| 分辨率 | 单帧 JPEG（q=60） | 内存拷贝 | 编码耗时（估） | 3 fps 带宽 | 备注 |
|---|---|---|---|---|---|
| 1920×1080 | 150–250 KB | ~4–6 ms | 70–120 ms | 4.5–7.5 Mbps | 仅千兆有线可接受，CPU 占用高 |
| 960×540（默认） | 40–70 KB | ~4–6 ms | 15–30 ms | 1.0–1.7 Mbps | 文本/UI 可读，推荐 |
| 640×360 | 20–35 KB | ~4–6 ms | 8–15 ms | 0.5–0.9 Mbps | WiFi 弱信号可用 |
| 480×270 | 12–20 KB | ~4–6 ms | 5–10 ms | 0.3–0.5 Mbps | 仅看「有没有画面」 |

补充：

- 变化检测按 64 字节采样做 32 位校验和；Qt 静止界面下编码频率可降到 0.2 fps，CPU ≈ 0。
- 视频播放场景（CarPlay）建议降分辨率 + 3 fps，不要试图「看流畅视频」；**要看视频流畅度请用方案 A 的 HDMI 采集**。
- 所有帧缓冲只驻留内存；禁止写 `/mnt/tf` 或 UBIFS，避免 NAND 磨损。

### 5.6 代码骨架

新增文件（建议路径）：`t113-custom/mirror/t113-mirror.c`、`t113-custom/debug-overlay/etc/init.d/S60mirror`。

```c
/* t113-mirror.c —— 极简 MJPEG 截屏推流（/dev/fb0），T113-i / Linux 5.4
 * 用法: t113-mirror [--port 8080] [--fps 3] [--scale 2] [--quality 60] [--src fb]
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <poll.h>
#include <errno.h>
#include <time.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <linux/fb.h>
#include <jpeglib.h>

static int      g_fd, g_w, g_h, g_bpp, g_line;
static unsigned char *g_map;             /* 映射的 fb0 */
static unsigned char *g_rgb;             /* 缩放后的 RGB 缓冲 */
static unsigned char *g_jpg;             /* JPEG 输出缓冲 */
static unsigned long    g_jpg_len;
static int      g_out_w, g_out_h, g_scale = 2, g_quality = 60;
static unsigned g_last_sum;

/* 1) 打开 fb0 并 mmap，运行时读分辨率/格式，不硬编码 */
static int fb_open(void)
{
    struct fb_var_screeninfo vi;
    struct fb_fix_screeninfo fi;

    g_fd = open("/dev/fb0", O_RDONLY);
    if (g_fd < 0) return -1;
    if (ioctl(g_fd, FBIOGET_VSCREENINFO, &vi) < 0) return -2;
    if (ioctl(g_fd, FBIOGET_FSCREENINFO, &fi) < 0) return -2;

    g_w = vi.xres; g_h = vi.yres; g_bpp = vi.bits_per_pixel / 8; g_line = fi.line_length;
    g_out_w = g_w / g_scale; g_out_h = g_h / g_scale;
    g_map = mmap(NULL, fi.smem_len, PROT_READ, MAP_SHARED, g_fd, 0);
    if (g_map == MAP_FAILED) return -3;

    /* 仅支持 32bpp（fb0_format=0，ARGB8888）；其它格式直接报错，避免出错图 */
    return (g_bpp == 4) ? 0 : -4;
}

/* 2) 采样校验和：判断画面是否变化，静止时跳过编码 */
static unsigned frame_sum(void)
{
    unsigned s = 0;
    size_t n = (size_t)g_line * g_h;
    for (size_t i = 0; i < n; i += 64) s = s * 31 + g_map[i];
    return s;
}

/* 3) 最近邻缩放 + BGRA→RGB，写入 g_rgb */
static void convert(void)
{
    for (int y = 0; y < g_out_h; y++) {
        const unsigned char *src = g_map + (size_t)y * g_scale * g_line;
        unsigned char *dst = g_rgb + (size_t)y * g_out_w * 3;
        for (int x = 0; x < g_out_w; x++, src += 4 * g_scale, dst += 3) {
            dst[0] = src[2]; dst[1] = src[1]; dst[2] = src[0];
        }
    }
}

/* 4) libjpeg 压缩到内存（每个连接只保存最新帧） */
static int encode_jpeg(void)
{
    struct jpeg_compress_struct c;
    struct jpeg_error_mgr e;
    unsigned char *out = NULL;
    unsigned long outlen = 0;

    c.err = jpeg_std_error(&e);
    jpeg_create_compress(&c);
    jpeg_mem_dest(&c, &out, &outlen);
    c.image_width = g_out_w; c.image_height = g_out_h; c.input_components = 3;
    c.in_color_space = JCS_RGB;
    jpeg_set_defaults(&c);
    jpeg_set_quality(&c, g_quality, TRUE);
    jpeg_start_compress(&c, TRUE);
    while (c.next_scanline < c.image_height) {
        JSAMPROW row = g_rgb + (size_t)c.next_scanline * g_out_w * 3;
        jpeg_write_scanlines(&c, &row, 1);
    }
    jpeg_finish_compress(&c);
    jpeg_destroy_compress(&c);

    free(g_jpg);
    g_jpg = out; g_jpg_len = outlen;
    return 0;
}

/* 5) 极简 HTTP：GET / | /stream.mjpg | /snap.jpg | /stat；单线程 poll，多连接各持一个状态 */
/*     实现要点：
 *       - accept 后非阻塞；/stream.mjpg 进入 while 循环，按 g_fps 间隔取「最新帧」写出；
 *       - 写失败（EPIPE/EAGAIN 超时）立即关闭该连接，不阻塞其它连接；
 *       - 帧长度取 g_jpg_len，先发 multipart 头再 write，避免浏览器卡缓冲；
 *       - 全局限流：最多 2 个 active stream；超出返回 503。
 *     骨架略去具体 HTTP 解析，落地时按上述规则补齐（约 150 行）。   */
static int http_serve(int port) { (void)port; return 0; }

int main(int argc, char **argv)
{
    /* 参数解析、fb_open、预热一帧、http_serve —— 失败时写 /tmp/mirror-code 并退出 */
    (void)argc; (void)argv;
    if (fb_open() != 0) return 1;
    g_rgb = malloc((size_t)g_out_w * g_out_h * 3);
    if (!g_rgb) return 2;
    g_last_sum = frame_sum();
    convert(); encode_jpeg();                 /* 先出一帧，便于 /snap.jpg 立即验证 */
    return http_serve(8080);
}
```

补充说明：

- `jpeg_mem_dest` 需要较新的 libjpeg（jpeg-turbo 均支持）；若 sysroot 版本过旧，退化为 `tmpfile()` + `fread`。
- 抓帧线程与 HTTP 线程共用 `g_jpg`，落地时加一把 `pthread_mutex` 或采用「指针原子交换 + 引用计数」，避免读到半帧。
- `--src capture` 分支在 §5.2.2 验证通过后再加，不影响主线。

### 5.7 开机集成

`t113-custom/debug-overlay/etc/init.d/S60mirror`（LF、755、实现 `start/stop`，续用项目约定）：

```sh
#!/bin/sh
# S60mirror: 板端画面推流（默认 /dev/fb0 -> HTTP MJPEG :8080）
LOG=/tmp/mirror.log
CODE=/tmp/mirror-code
BIN=/usr/bin/t113-mirror
PID=/run/t113-mirror.pid

log() { echo "[$(cut -d' ' -f1 /proc/uptime)] $*" >> "$LOG"; }

start() {
    : > "$LOG"; echo 0 > "$CODE"
    [ -x "$BIN" ] || { log "binary missing"; echo 1 > "$CODE"; return; }
    i=0
    while [ ! -e /dev/fb0 ] && [ $i -lt 20 ]; do i=$((i+1)); sleep 1; done
    [ -e /dev/fb0 ] || { log "no /dev/fb0"; echo 1 > "$CODE"; return; }
    ( "$BIN" --fps 3 --scale 2 --quality 60 >> "$LOG" 2>&1 & echo $! > "$PID" )
    sleep 1
    if kill -0 "$(cat "$PID" 2>/dev/null)" 2>/dev/null; then
        echo 5 > "$CODE"; log "started pid=$(cat "$PID")"
    else
        echo 3 > "$CODE"; log "start failed"
    fi
}

stop() { [ -f "$PID" ] && kill "$(cat "$PID")" 2>/dev/null; rm -f "$PID"; echo 0 > "$CODE"; }

case "$1" in
    start) start ;;
    stop)  stop ;;
    restart) stop; sleep 1; start ;;
    *) echo "Usage: $0 start|stop|restart"; exit 2 ;;
esac
exit 0
```

- 与 `S99m238lvds` 的顺序无关（只读 fb0），但需在 `S32lt9611` 之后（fb0 就绪）。
- 与 `S02gpio-blink` 配合：可在 LED26 编码里加一档「mirror 是否在跑」，便于无网络时判断服务状态（可选）。

### 5.8 构建接入

**阶段一（快速验证，推荐先做）**：交叉编译成静态依赖最小二进制，直接放进 debug-overlay。

```bash
# WSL，SDK 根目录
export HOST="$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host"
export STAGING="$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/staging"

"$HOST/bin/arm-linux-gnueabi-gcc" -O2 -std=gnu11 -Wall -Wextra \
  --sysroot="$STAGING" \
  -I"$STAGING/usr/include" \
  t113-mirror.c -o t113-mirror \
  -L"$STAGING/usr/lib" -ljpeg -lpthread

"$HOST/bin/arm-linux-gnueabi-strip" t113-mirror
file t113-mirror   # 期望: ELF 32-bit LSB, ARM, EABI5
```

前置条件：Buildroot 已启用 `BR2_PACKAGE_JPEG=y`（jpeg-turbo；Qt 依赖链通常已带入），且 target 中有 `libjpeg.so.8`：

```sh
ls "$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/target/usr/lib/libjpeg.so*"
# 若缺失：defconfig 追加 BR2_PACKAGE_JPEG=y → ./build.sh autoconfig ... → ./build.sh
```

**阶段二（可选，可复现）**：在 `board/m238hvn03-lvds/post-build.sh` 增加一段交叉编译（与 `m238-fb-bars` 同款写法），或做成 `package/t113-mirror` Buildroot 包。

---

## 6. 方案 C：USB UVC gadget（板子当 USB 摄像头）

> 状态：**Plan 1 可选延伸，不建议作为首个里程碑**。

| 项 | 内容 |
|---|---|
| 原理 | configfs 建 `uvc.gs6`/`uvc.0` 功能，把 fb0 帧按时序喂给 UVC 端点；主机侧识别为标准摄像头 |
| 内核选项 | `CONFIG_USB_CONFIGFS_F_UVC=y`、`CONFIG_USB_F_UVC=y`、`CONFIG_MEDIA_USB_SUPPORT=y`、`CONFIG_VIDEO_DEV=y`（需在 menuconfig 逐项核对依赖） |
| 用户态 | Linux `tools/usb/uvc-gadget` 或自写 V4L2 output 应用（把 §5.6 的抓帧/缩放/JPEG 复用为帧源） |
| 主机侧 | PC：OBS「视频采集设备」；Android：相机类 UVC App（同方案 A） |
| 前置依赖 | **必须先修好 UDC 枚举**（PROGRESS Q1/Q2），否则无意义 |
| 风险 | UVC 与 `m238-adb`/ACM 抢占同一 UDC（同一时刻只能绑一个 gadget）；USB2.0 HS 下 1080p MJPEG 需按 480 Mbps 预算 |
| 与方案 B 的关系 | 抓帧/编码代码完全复用，仅传输层从 HTTP 换成 UVC；因此在 B 完成后再评估收益最大 |

---

## 7. 方案 D：TF 卡定时快照（零网络兜底）

适用：网络长期不可用、需要在断电后拿走「某一时刻画面」。

实现（复用 §5.6 的函数）：

```sh
# 板端手动执行，或做成 S61snap（每 30 s 一帧，最多 20 帧后停止，避免写满卡）
i=0
while [ $i -lt 20 ]; do
    t113-mirror --src fb --snap /mnt/tf/snap_$(date +%H%M%S).jpg
    i=$((i+1)); sleep 30
done
sync
```

约束：

- 仅写 `/mnt/tf`（FAT32），**不写 UBIFS**；写完必须 `sync`。
- 频率 ≤ 1 帧/10 s；确认 TF 卡已由 `S01diag` 挂载（`mount | grep /mnt/tf`）。
- 抓帧源同 §5.2：fb0 不含视频层，CarPlay 画面需 `capture_dump` 后端或方案 A。

---

## 8. 实施计划与里程碑

```mermaid
flowchart LR
  M0["M0 通道与硬件确认<br/>HDMI/采集卡/网口"] --> M1["M1 fb0 静态出图<br/>--snap 到 TF/HTTP"]
  M1 --> M2["M2 打通传输<br/>以太网优先"]
  M2 --> M3["M3 MJPEG 实时预览<br/>PC + Android 浏览器"]
  M3 --> M4["M4 增强<br/>动态帧率/交互/视频层"]
  M1 --> D["D 兜底<br/>TF 定时快照"]
  M0 --> A["A HDMI 采集可用"]
```

### M0 通道与硬件确认

| # | 任务 | 产出 / 验收 |
|---|---|---|
| 0.1 | 目视确认 LT9611 HDMI 模块与 HDMI 座、USB-C 口位置 | 一张标注图（可复用现有 `board_v11.png`） |
| 0.2 | HDMI 接采集卡（或显示器），板端 `m238-lvds-test bars` | 采集端见彩条 |
| 0.3 | 板端 `ip link` / `dmesg | grep -i gmac` 记录 eth0 现状 | 一份基线日志（TF 卡或 HDMI 截图） |
| 0.4 | 记录 `cat /sys/class/graphics/fb0/{virtual_size,bits_per_pixel}` | fb0 参数基线 |

### M1 最小闭环：fb0 出一张图

| # | 任务 | 验收 |
|---|---|---|
| 1.1 | 实现 `fb_open/frame_sum/convert/encode_jpeg`，加 `--snap <path>` 单帧模式 | 板端生成可打开的 JPG |
| 1.2 | 打包进镜像（阶段一编译方式）+ `S60mirror` 只 `--snap` 一次到 `/tmp` | `/tmp/mirror-code=5`，JPG 非空 |
| 1.3 | 用 `m238-fb-bars` 打色条后抓帧 | 抓到的 JPG 是彩条（证明不是黑屏） |

> M1 不需要任何网络；这一步就能回答「fb0 抓帧是否可行」。若 M1 失败（JPG 全黑），先查 fb0 是否真的被 Qt 绘制、`line_length` 与 `xres` 是否一致。

### M2 打通传输（以太网优先）

| # | 任务 | 验收 |
|---|---|---|
| 2.1 | 按 §5.4.1 排查 gmac/PHY，必要时补内核选项并重编 | `ip link` 出现 `eth0` 且 `LOWER_UP` |
| 2.2 | `ifup eth0` 固定 `192.168.9.1/24`；电脑直连同网段 | 电脑 `ping 192.168.9.1` 通 |
| 2.3 | `curl http://192.168.9.1:8080/stat` | 返回 JSON（服务在线） |
| 2.4 | 回退路径：WiFi（§5.4.2）或 USB（§5.4.3）选一条作为备份 | 至少一条通道可重复复现 |

### M3 MJPEG 实时预览

| # | 任务 | 验收 |
|---|---|---|
| 3.1 | 实现 multipart 流与 `/snap.jpg`、`/stat`，加变化检测与丢帧策略 | 电脑浏览器连续看 10 分钟 |
| 3.2 | Android 浏览器（Chrome）打开同一地址 | 手机可看、可缩放页面 |
| 3.3 | 与方案 A 的 HDMI 采集画面做对照 | UI 内容一致（视频层差异另行记录） |
| 3.4 | 压测：`m238-control` 切页、`m238-lvds-test bars/normal` 循环 10 次 | 服务不死、`mirror-code` 仍为 5 |

### M4 增强（按需）

- 动态参数：`/stat` 暴露 fps/CPU，`/set?fps=&scale=&quality=` 运行时调整（仅局域网）。
- 交互：引入 VNC（libvncserver）或「HTTP 下发坐标 → uinput 注入」实现远程点按（注意与 CarPlay 触摸入口 `/run/t113-wireless/input` 的坐标体系一致：1920×1080）。
- 视频层：完成 §5.2.2 的 `capture_dump` 验证并接入 `--src capture`。
- 方案 C：在 UDC 修复后再评估 UVC。

---

## 9. 测试与验收

| # | 用例 | 方法 | 期望 |
|---|---|---|---|
| T1 | 静态界面抓帧 | Qt 主页静止，`/snap.jpg` | 文字清晰可读（960×540 缩放后） |
| T2 | 色条抓帧 | `m238-fb-bars` → 抓帧 | 彩条颜色顺序与 fb0 写入一致 |
| T3 | 界面切换 | `m238-control home/carplay/carlife/iccoa` | 3 s 内画面更新（受 fps 限制） |
| T4 | 视频层差异 | 播放 CarPlay 或 `m238-projection --relay`，同时看 A 与 B | A 有视频画面；B（fb0 后端）仅 UI，记录为已知限制 |
| T5 | 弱网 | WiFi 弱信号（−80 dBm 级） | 降分辨率后仍可辨认，连接可自动恢复 |
| T6 | CPU 影响 | `top` 观察 mirror + Qt | 静止时 mirror < 3% CPU；3 fps 时 < 25% |
| T7 | 长时间 | 连续 30 分钟 | 无内存增长（`VmRSS` 稳定）、无 fd 泄漏（`ls /proc/<pid>/fd | wc -l`） |
| T8 | 回退 | `S60mirror stop`，重启 | 系统行为与未加本服务一致；无残留进程 |
| T9 | 无网络 | 拔网线/关 WiFi，仅 TF | 方案 D 能出快照，`sync` 后卡上可读 |

---

## 10. 风险与回退

| 风险 | 影响 | 缓解 / 回退 |
|---|---|---|
| LT9611 需要 HPD，空接 HDMI 时 `S32lt9611` 失败 | 方案 A 无画面 | 接采集卡/显示器提供 HPD；测试图用 `m238-lvds-test bars` |
| 底板实际未装 HDMI 模块 | 方案 A 不可用 | 直接走 B；B 的传输通道成为唯一路径 |
| fb0 抓不到 DE 视频层 | 看不到 CarPlay 视频 | 用 A 看视频；或验证 `capture_dump`（§5.2.2） |
| `capture_dump` 在本 SDK 不存在/格式不同 | 后端二不可用 | 保留 fb0 后端；不阻塞主线 |
| 以太网驱动缺失（当前怀疑） | 首选传输不可用 | 补内核选项；或用 WiFi/USB 备选；最终可用 D 兜底 |
| WiFi 弱信号丢包（历史 −83 dBm） | MJPEG 卡顿/断流 | 降到 480×270@2fps；优先有线 |
| USB UDC 未枚举 | RNDIS/ADB/UVC 全部不可用 | 暂不依赖；按 PROGRESS §7 单独修 |
| MJPEG 编码占满 CPU 影响 CarPlay | 播放卡顿 | 默认 1/2 缩放 + 3 fps + 变化检测；必要时降到 1 fps |
| 写 flash 造成磨损 | 存储寿命 | 帧只在内存；仅方案 D 写 TF（FAT32，限量） |
| 服务裸奔被访问 | 信息泄露 | 默认仅监听板端局域网地址；可选 `?k=` token；不映射到公网 |

---

## 11. 与现有代码 / 文档的挂接点

| 类型 | 路径 | 用途 |
|---|---|---|
| 新增源码 | `t113-custom/mirror/t113-mirror.c` | 抓帧 / 缩放 / JPEG / HTTP（本 Plan 主体） |
| 新增脚本 | `t113-custom/debug-overlay/etc/init.d/S60mirror` | 开机启动，遵循 `start/stop` + `/tmp/*-code` 约定 |
| 同步机制 | `t113-custom/sync_overlay.sh` → `dev_build.sh <tag>` | 与现有调试脚本同一流水线（CRLF 拦截 + `sh -n`） |
| 抓帧源 | `board.dts` `fb0_*`；`m238-fb-bars.c`（写 fb0 的色条） | 验证与格式依据 |
| 视频层 | `projection-output.h` / `AWStreamPlayer` | 说明为何 fb0 抓不到视频 |
| 显示控制 | `lt9611ctl`、`m238-lvds-test` | HDMI 链路与测试图 |
| 传输 | `/etc/network/interfaces`（eth0/wlan0）、`S33wifi-ap`、`S50usb-gadget` | M2 的三条候选通道 |
| 诊断约定 | `/tmp/mirror-code`、`/tmp/mirror.log`、TF `/mnt/tf/` | 与 `usb-code`/`wifi-code` 一致 |
| 文档 | `ARCHITECTURE.md §7.1`、`PROGRESS.md §7`、`t113-sdk-diff/docs/wireless.md` | 事实来源与后续同步更新 |

> 文档维护：M1/M2/M3 完成后，同步更新 `ARCHITECTURE.md §7`（新增"截屏推流"子链路）与 `PROGRESS.md`（新增一行镜像台账/结论）。

---

## 12. 附录：命令与配置速查

### 12.1 板端

```sh
# fb0 基本信息
cat /sys/class/graphics/fb0/virtual_size /sys/class/graphics/fb0/bits_per_pixel
# 抓一帧（服务已运行时）
wget -q -O /tmp/snap.jpg http://127.0.0.1:8080/snap.jpg
# 服务状态
cat /tmp/mirror-code; tail -n 20 /tmp/mirror.log
# 网络三步
ip -4 addr; ip route; ping -c 3 192.168.9.2
# 显示链路
lt9611ctl status; m238-lvds-test status; cat /sys/class/disp/disp/attr/sys
# disp 截屏能力自检（§5.2.2）
ls -l /sys/class/disp/disp/attr/
```

### 12.2 电脑 / 手机

```powershell
# 采集卡预览
ffplay -f dshow -i video="USB Video" -fflags nobuffer
# MJPEG 流保存 10 秒（验证流是否连续）
ffmpeg -y -i http://192.168.9.1:8080/stream.mjpg -t 10 -c copy mirror.mkv
```

Android：浏览器打开 `http://<板端IP>:8080/`；UVC 场景用 `USB Camera`/`CameraFi` 选择采集卡。

### 12.3 内核 / Buildroot 相关项

| 目的 | 配置项（需 menuconfig 核对依赖） |
|---|---|
| 以太网 | `CONFIG_SUNXI_GMAC=y`（已有）、`CONFIG_PHYLIB`、`CONFIG_REALTEK_PHY=y`（已有）、`CONFIG_MDIO_DEVICE` |
| JPEG 库（用户态） | Buildroot `BR2_PACKAGE_JPEG=y` |
| UVC gadget（方案 C） | `CONFIG_USB_CONFIGFS_F_UVC=y`、`CONFIG_USB_F_UVC=y`、`CONFIG_MEDIA_USB_SUPPORT=y` |
| RNDIS 传输（§5.4.3） | `CONFIG_USB_CONFIGFS_RNDIS=y`（已有）+ `S50usb-gadget` 增加 `rndis.usb0` |

### 12.4 术语

| 术语 | 含义 |
|---|---|
| fb0 / linuxfb | 内核 framebuffer 设备；Qt 通过 linuxfb 平台插件直接绘制 |
| DE 图层 | 全志显示引擎的硬件视频图层，CarPlay H.264 经 `AWStreamPlayer` 提交，不进 fb0 |
| MJPEG | 逐帧 JPEG 组成的运动流，浏览器可用 `multipart/x-mixed-replace` 直接播放 |
| UVC | USB Video Class，标准 USB 摄像头协议 |
| HPD / EDID | HDMI 热插拔检测 / 显示器能力描述；LT9611 需要它们才能确认输出时序 |
| `capture_dump` | disp2 sysfs 截屏入口（本 SDK 是否可用待验证） |

---

*本 Plan 只定义方案与开发路径，不含已落地代码；M1 完成后请补一次实测记录（镜像 tag、sha256、抓帧参数、CPU 占用）到 `PROGRESS.md`。*
