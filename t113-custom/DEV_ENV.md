# T113-i 代码开发环境（Windows + WSL Remote）

> 2026-12-20 建。目标：在 Windows 上用 VS Code 直接编辑/跳转/编译 WSL 里的 Tina5 SDK 与本地 overlay，一条任务完成「同步 overlay → 编译 → 打包 → 导出镜像」，不用再手写 build_vN.sh。

## 1. 打开方式

- 双击 `D:\Coding\Agent\Linux\t113-custom\open-dev.cmd`（等价于 `code --remote wsl+Ubuntu-24.04 /home/hxk/project/T113/t113-dev.code-workspace`）。
- 或在 WSL 终端里：`code /home/hxk/project/T113/t113-dev.code-workspace`。
- WSL 服务器已装好（`~/.vscode-server`，版本与 Windows VS Code 1.148.0 匹配）；需要的扩展 `ms-vscode.cpptools` 首次打开时点「在 WSL 中安装」即可。

## 2. 工作区结构（`/home/hxk/project/T113/t113-dev.code-workspace`）

| 工作区文件夹 | 路径 | 用途 |
|---|---|---|
| t113-custom | `/mnt/d/Coding/Agent/Linux/t113-custom` | overlay 源码（`debug-overlay/`）、构建脚本、文档、输出镜像 `out/` |
| SDK kernel-5.4 | `…/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4` | 内核源码（含 `.vscode/c_cpp_properties.json`） |
| SDK dshanpi_mcorew | `…/device/config/chips/t113_i/configs/dshanpi_mcorew` | `board.dts`、`sys_config.fex`、`env.cfg`、分区表、buildroot `env.cfg` |
| SDK buildroot overlay | `…/buildroot/t113_i_dshanpi_mcorew_overlay` | 实际被 buildroot 拷进 rootfs 的 overlay（由同步脚本写入） |
| R6 sdk-diff | `/home/hxk/project/T113/t113-sdk-diff` | 官方 R6 差异包，只做对照参考 |

关键路径常量：
- SDK：`/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`
- 内核工具链（Linaro 5.3.1）：`out/toolchain/gcc-linaro-5.3.1-2016.05-x86_64_arm-linux-gnueabi/bin/arm-linux-gnueabi-gcc`
- 用户态工具链（Buildroot GCC 7.3）：`out/t113_i/dshanpi_mcorew/buildroot/buildroot/host/bin/arm-linux-gnueabi-gcc`
- 内核构建目录（out-of-tree，含生成的 `autoconf.h` 等）：`out/t113_i/kernel/build`
- 日志目录：`/home/hxk/project/T113/logs/`
- 烧录工具：`D:\APP\LYNX\app-0.1.0-rc.17-639332700788616839\bin\openixcli.exe`

## 3. VS Code 任务（`Ctrl+Shift+P` → Tasks: Run Task）

| 任务 | 等价命令（WSL） | 说明 |
|---|---|---|
| T113: 环境自检 | `bash t113-custom/check_dev_env.sh` | 检查 SDK/工具链/overlay 语法/镜像/openixcli/FEL |
| **T113: 开发构建**（`Ctrl+Shift+B`） | `bash t113-custom/dev_build.sh <tag>` | 语法检查+同步 overlay → `./build.sh` → 校验 target 脚本 md5 → `./build.sh pack` → 导出 `out/T113i_<tag>.img` + sha256，记入 `out/BUILD_LEDGER.tsv` |
| T113: 仅语法检查并同步 overlay | `bash t113-custom/sync_overlay.sh` | CRLF 检查 + `sh -n` + 拷到 SDK overlay |
| T113: 仅编译 | `cd $SDK && ./build.sh` | 增量化编译 kernel+buildroot |
| T113: 仅打包 | `cd $SDK && ./build.sh pack` | 生成 `out/t113_i_linux_dshanpi_mcorew_uart0.img` |
| T113: 烧录镜像 | `bash t113-custom/flash_img.sh <img>` | 自动 `openixcli scan` 取 FEL 位置 → 确认 → `flash` |
| T113: 内核 menuconfig | `cd $SDK && ./build.sh menuconfig` | 交互式改内核配置（注意：`./build.sh -h` 不是帮助，会直接开跑构建） |
| T113: 扫描 FEL 设备 | `openixcli.exe scan` | 只看 FEL 是否在线 |

`dev_build.sh` 选项：`[tag] [--no-sync] [--no-pack] [--only-pack]`。
例：`wsl -d Ubuntu-24.04 -- bash /mnt/d/Coding/Agent/Linux/t113-custom/dev_build.sh v8`

## 4. 代码编辑体验（IntelliSense）

- **内核**（`kernel-5.4` 文件夹）：`.vscode/c_cpp_properties.json` 已按内核实际编译参数配好——Linaro 5.3 编译器、`includePath` 指向源码 `arch/arm/include`、`include` 及 out-of-tree 生成的 `out/t113_i/kernel/build/{include,arch/arm/include}/generated*`，强制包含 `include/linux/kconfig.h`，定义 `__KERNEL__`。改内核配置后（menuconfig）生成的 `autoconf.h` 自动跟进。
- **用户态 / overlay 应用**（`t113-custom` 文件夹）：`.vscode/c_cpp_properties.json` 使用 Buildroot GCC 7.3 + `staging/usr/include`、`sysroot/usr/include`。
- 工作区设置强制 `files.eol = \n`、UTF-8、去尾空格、补末尾换行，避免脚本被写成 CRLF（`sync_overlay.sh` 也会拦 CRLF）。
- 内核没有生成 `compile_commands.json`（5.4 无 `gen_compile_commands.py`），IntelliSense 走头文件路径推断，不做精确到单个 `.o` 的宏还原。

## 5. 日常开发闭环

1. 在 `t113-custom/debug-overlay/` 改脚本（或在内核/DTS 对应文件夹改 C/DTS）。
2. `Ctrl+Shift+B` 输入 tag（如 `v8`）→ 产物 `out/T113i_v8.img`。
3. `T113: 烧录镜像` 输入该路径 → 自动扫描 FEL 并烧录。
4. 板子起来后按 TF 卡 / 串口 / 网络方式取证。

## 6. 注意

- **FEL 驱动**：Win11 需在「高级启动 → 启动设置 → 按 7 禁用驱动程序强制签名」的那次启动里才能识别 FEL；电脑一重启就失效（当前 `openixcli scan` 显示未发现 FEL，重启后未再进该模式或板子未进 FEL）。
- `sync_overlay.sh` 会用 `debug-overlay` 覆盖 SDK overlay 里的同名脚本；`S01diag…S99diag`、`inittab`、`network/interfaces` 的唯一真源是 `t113-custom/debug-overlay/`。
- 旧的 `build_v3.sh…build_v7.sh` 保留作历史记录，新流程统一用 `dev_build.sh`。
- 终端中文乱码只出现在「Windows 侧经 `wsl.exe` 重定向管道」的场景；VS Code 内置终端里正常。
