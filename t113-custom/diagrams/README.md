# diagrams/

`ARCHITECTURE.md` 中 Mermaid 图的可编辑 draw.io 版本（用 [app.diagrams.net](https://app.diagrams.net/) 或 draw.io 桌面版打开；节点/连线均可继续拖拽修改，改完可 `File → Export as → SVG/PNG` 或直接替换 mermaid 代码块）。

| 文件 | 对应文档章节 | 内容 |
|---|---|---|
| `01-system-architecture.drawio` | §1.3 | 系统分层架构（访问通道 / 应用 / 系统服务 / 内核 / 硬件） |
| `02-boot-chain.drawio` | §4.1 | 启动链路（FEL 烧录 + Boot0 → U-Boot → Linux → rcS → 应用） |
| `03-build-pipeline.drawio` | §3.3 | 三层源码叠加与 `dev_build.sh` / `build.sh` / `pack` / `flash` 流水线 |
| `04-diag-flow.drawio` | §8.3 | 无屏调试与取证（LED 状态码 + TF 卡日志 + `ttyGS0`/热点） |
| `05-display-chain.drawio` | §7.1 | 显示链路（Qt linuxfb → disp2 → DSI → LT9611 → HDMI） |
| `06-usb-gadget.drawio` | §7.4 | USB 子系统（FEL / configfs gadget / ADB / Host） |
| `07-wireless-carplay.drawio` | §7.3 | 无线 CarPlay 端到端（蓝牙发现 → iAP2 → 热点 → 音视频/触摸） |

其他图形格式转换：
- draw.io → Excalidraw：draw.io 导出 `.excalidraw` 或 SVG 后拖入 excalidraw.com；
- Mermaid → draw.io：`Arrange → Insert → Advanced → Mermaid`（直接粘贴 `ARCHITECTURE.md` 中代码块）；
- Mermaid → Excalidraw：excalidraw.com 菜单 `Mermaid to Excalidraw`。
