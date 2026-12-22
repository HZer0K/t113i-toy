# R6 HDMI 差异化 SDK：从这一版继续开发

对应 Release：`hdmi-r6-demo-20261214`。对应镜像：`T113i_TEST_PLUS_HDMI_CarPlay_R6_DEMO.img`。

此包包含镜像对应的差异源码、设备树、驱动、应用适配、rootfs overlay 和构建脚本。原有文件来自固定提交 `9cb64b6c3a19fd1b0ec16626176d36d385e70db5`，原样保留；本次只新增本说明、`SDK-PAIRING.json` 与 `scripts/check_sdk_baseline.py`。它不是完整 Tina SDK，也不包含产品证书、私钥或手机配对数据。

## 1. 准备基础 SDK

需要 Linux 开发主机，以及已取得的 Allwinner Tina SDK。历史记录中 SDK 被称作 Tina 5.1 v1.2 / Tina 5.1.2；这些简称不足以识别源码，**准确基线以 `meta/source-manifest.xml` 中 122 个组件的固定提交为准**。

基础 SDK 按用户指定的公开入口取得：[百问网 Tina5 SDK 帖](https://forums.100ask.net/t/topic/7393)。从帖子下载 Tina5 基础 SDK，随后使用本包适配 TEST PLUS；不要额外叠加帖子中另一款 T113s3-Pro 板的扩展补丁。此轮未下载论坛底包并逐组件核验，应用差异前仍需用下方命令与 122 个固定提交核对。不要把此差异仓库当作完整基础 SDK，也不要把清单中的相对 remote 当作公开下载地址。

基础依赖包括 SDK 的 Buildroot 工具链和 sysroot、Tina 打包工具、Qt 5.11、FAAD2、Opus、ALSA，以及 SDK 提供的媒体库。完整清单见原始 README 和 `docs/wireless.md`。外部 AllPlay 源码固定为：

<https://github.com/UnmetDecade/AllPlay/tree/9086b0d52c22e3cde3ff8e80872d9fba4590fb71>

外部项目和 SDK 组件保持各自许可；本包不会授予额外的分发权或产品身份。

## 2. 解压与核对

在同一 Release 下载镜像、差异包和 `SHA256SUMS`，先验证下载文件。为开发创建 SDK 工作副本，避免覆盖唯一副本。

```sh
mkdir t113i-hdmi-r6-sdk-diff
tar -xzf T113i_HDMI_R6_DEMO_sdk-diff.tar.gz -C t113i-hdmi-r6-sdk-diff
cd t113i-hdmi-r6-sdk-diff
export SDK=/absolute/path/to/sdk-work-copy
python3 scripts/check_sdk_baseline.py "$SDK"
```

基线检查只读取 Git 提交和工作区状态，不修改 SDK。提交不符时退出非零，列出对应组件；本地已有修改会提示，不自动清理。确认差异后再覆盖。该检查不能证明 SDK 中所有预编译文件、外部依赖都已齐备。

## 3. 应用差异并构建基础系统

```sh
./scripts/apply_overlay.sh "$SDK"
cd "$SDK"
./build.sh autoconfig -o buildroot -i t113_i -b dshanpi_mcorew -n default -k linux-5.4
./build.sh bootloader
./build.sh
```

目标为 TEST PLUS V1.1、512 MiB DRAM、W25N02KV 256 MiB SPI NAND、LT9611 HDMI。`m238hvn03-lvds` 是保留的目录名，不代表当前输出是 LVDS。`patches/series` 是旧 LVDS 历史重放序列，**不要在当前 HDMI overlay 上再应用**。

## 4. 构建无线接收端并集成

在差异包目录操作，`SDK` 仍指向已经构建的 SDK：

```sh
export HOST_DIR="$SDK/out/t113_i/dshanpi_mcorew/buildroot/buildroot/host"
app="$PWD/overlay/buildroot/buildroot-201902/board/m238hvn03-lvds"
work=$(mktemp -d)
git clone https://github.com/UnmetDecade/AllPlay.git "$work/src"
git -C "$work/src" checkout --detach 9086b0d52c22e3cde3ff8e80872d9fba4590fb71
bash "$app/wireless/build.sh" "$work/src" "$work/out"
export T113_WIRELESS_BUILD="$work/out"
cd "$SDK"
./build.sh
./build.sh pack
```

接收端需要 staging 中的 FAAD2、Opus、ALSA 和厂商媒体开发库。若 SDK 构建缓存没有重新触发 post-build，按原始 README 的显式安装方法处理，不能仅设置变量就认为程序已进入镜像。未设置 `T113_WIRELESS_BUILD` 的普通构建只能生成基础界面和发现程序。

## 5. R6-DEMO 的专用构建边界

上面的普通 SDK 构建流程用于继续开发，**不等于逐字节复现本 Release 的 R6-DEMO 整机镜像**。

历史 R6-DEMO 使用已构建的干净 SDK rootfs、固定接收端输出与 `scripts/build_test_rootfs.sh` 生成演示 UBIFS，再复用已验证的 R4/R5 boot0、U-Boot、内核、设备树和分区组件打包。其演示配置通过 `T113_TEST_VARIANT=R6-DEMO` 选择，默认关闭 ADB并自动进入连接页。

```sh
# 仅在隔离构建环境中；以下路径由开发者按自己的环境设置。
sudo env HOST_DIR="$HOST_DIR" MKFS_UBIFS="$MKFS_UBIFS" \
  T113_SOURCE_REVISION=9cb64b6c3a19fd1b0ec16626176d36d385e70db5 \
  T113_TEST_VARIANT=R6-DEMO \
  bash scripts/build_test_rootfs.sh CLEAN_ROOT NEW_OUTPUT WIRELESS_OUTPUT
```

`CLEAN_ROOT` 必须来自干净 SDK 构建，不得使用含产品身份、配对数据或个人配置的运行板导出。该脚本输出 UBIFS，不会单独完成 IMAGEWTY 整机打包。完整干净 SDK 从零重建、独立整机打包和逐字节一致性尚未验收；本次未伪造其通过记录。

## 6. 使用与验证状态

公开镜像不含身份材料。未配置设备只提供启动界面、无线准备与发现入口，不能完成真实 CarPlay 认证。

此哈希镜像已验证烧录、首次启动、软件重启、Qt/无线自启、LT9611 状态、framebuffer 启动页和协议自检。真实手机视频/音频在本镜像上的现场复测、独立断电冷启动及长期稳定性仍未完成。历史 R2 增量版本的手机画面和音频验证不代替 R6 验收。

查看同版 Release 的 `README.md`、`image-verification.json` 和 `hardware-verification.json`。此包为预发布开发资料，维护 ADB 有已知断连问题，使用串口及 FEL 维护。
