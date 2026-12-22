# T113i headless 自定义覆盖（叠加在 R6 overlay 之上）

工作目录（WSL）：`/home/hxk/project/T113/`
- SDK 树：`/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5`（官网论坛底包，解压自 `SDK/100ASK_T113s3-PRO_TinaSDK5.tar.gz.0{0,1,2}`，md5 与 md5.txt 一致）
- R6 差异包副本：`/home/hxk/project/T113/t113-sdk-diff`
- 日志：`/home/hxk/project/T113/logs/`

## 已完成的改造（相对“底包 + R6 overlay”）

1. 补 `board.dts` 符号链接（Windows 解压差异包时 symlink 丢失）：
   `device/config/chips/t113_i/configs/dshanpi_mcorew/board.dts -> linux-5.4/board.dts`
2. 底包缺少 `device/config/chips/t113_i` 的芯片级目录（以前只有 `chips/t113`），手动补齐：
   - `bin/`：由 bootloader 构建产物拷入（boot0*/fes1/sboot/u-boot）
   - `tools/`、`boot-resource/`：从 `chips/t113/` 复制（通用资源）
3. 内核 `device/config/chips/t113_i/configs/dshanpi_mcorew/linux-5.4/config-5.4`（及已生成的 `out/t113_i/kernel/build/.config`）新增：
   `CONFIG_USB_CONFIGFS_ACM=y`（原配置只有 CONFIGFS_SERIAL，Windows 不认；ACM 走 usbser.sys 免驱）
4. buildroot `buildroot/buildroot-201902/configs/sun8iw20p1_testplus_hdmi_defconfig` 追加：
   - `BR2_TARGET_GENERIC_ROOT_PASSWD="root"`
   - `BR2_PACKAGE_DROPBEAR=y` / `BR2_PACKAGE_DROPBEAR_DISABLE_REVERSEDNS=y` / `# BR2_PACKAGE_DROPBEAR_CLIENT is not set`
5. 新增 `buildroot/t113_i_dshanpi_mcorew_overlay/etc/init.d/S50usb-gadget`（见本目录同路径 overlay 文件）：
   - configfs 创建复合 gadget：`acm.usb0` + `rndis.usb0`（带 MSFT OS descriptor）
   - RNDIS 网卡 usb0 设为 `192.168.7.1/24`，dnsmasq 发 DHCP（192.168.7.10–20）
   - `/dev/ttyGS0` 上直接起 root shell（免登录）
   - 开机自动启动；`touch /etc/t113-usb-gadget.disabled` 可禁用
6. buildroot `package/fakeroot` 从 1.20.2 升级到 1.32.1（Ubuntu 24.04 glibc 2.39 移除了 `_STAT_VER`，1.20.2 编译失败）。
   tarball `fakeroot_1.32.1.orig.tar.gz`（sha256 c072b0f6…e94e6）放 `dl/fakeroot/`，旧包备份在 `/home/hxk/project/T113/backup-pkg-fakeroot-1.20.2/`。
7. buildroot `package/m4` 从 1.4.18 升级到 1.4.19（glibc 2.34+ 下 `SIGSTKSZ` 不是常量，c-stack.c 预处理报错）。
   tarball `m4-1.4.19.tar.xz`（sha256 63aede5c…af96）放 `dl/m4/`，旧包备份在 `/home/hxk/project/T113/backup-pkg-m4-1.4.18/`。
   host 工具源码包在 `D:\Coding\Agent\Linux\t113-tools\dl\` 也有存档。
8. 系统级垫片：Ubuntu 24.04 的 Python 3.12 移除了 `imp`，老 automake 的 `py-compile` 在 host-libglib2 2.56.3 安装阶段报 `No module named 'imp'`。
   已写入 `/usr/local/lib/python3.12/dist-packages/imp.py`（仅实现 `get_tag()` 与 `cache_from_source()`，基于 `importlib.util`）。
9. qt5base 5.11.3 在宿主机 GCC 13 下编译 qmake 报 `qbytearraymatcher.h: 'numeric_limits' is not a member of 'std'`（GCC 13 不再隐式包含 `<limits>`）。
   已给 `src/corelib/tools/qbytearraymatcher.h` 补 `#include <limits>`，并固化补丁到
   `buildroot/buildroot-201902/package/qt5/qt5base/5.11.3/0001-corelib-add-limits-include-to-qbytearraymatcher.patch`（副本在 `t113-custom/patches/`）。
10. post-build 需要 `HOST_DIR/arm-buildroot-linux-gnueabi/sysroot/lib/libudev.so.1`，从底包
    `device/config/rootfs_tar/target-arm-10.3/lib/libudev.so.1*` 复制过去。
11. 打包（`./build.sh pack`）所需补齐：
    - `device/config/chips/t113_i/configs/default/` 从 `chips/t113/configs/default/` 复制（含 `image.cfg` 等通用打包配置）。
    - `chips/t113_i/bin/` 补入底包 `chips/t113/bin/` 的预置固件（`optee_sun8iw20p1.bin`、boot0/fes1/sboot 等；`u-boot-sun8iw20p1.bin` 保留我们新编的）。
    - 宿主机装 `busybox`（pack 用 `unix2dos`）。
    - 宿主机装 i386 运行库 `libc6:i386 lib32z1 libstdc++6:i386 libgcc-s1:i386`，否则打包工具 `fsbuild`/`dragonsecboot`/`update_uboot` 等 32 位 ELF 无法执行，导致 `boot-resource.fex` 缺失、`update_mbr` 失败。
    - 注：pack 会报 `can not found kernel.its`（底包没有 `kernel.its`，自动回退为 `boot.fex=boot.img`+`kernel.fex=uImage`，属正常）。

## 构建产物

`/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/out/t113_i_linux_dshanpi_mcorew_uart0.img`
（144,149,504 字节，sha256 `245c7b083f123e3c324bf18d9f211284c71bc2c27d677dc4489e5ab77a069ed1`）
已复制到 Windows：`D:\Coding\Agent\Linux\t113-custom\out\T113i_dshanpi_mcorew_headless.img`

## 构建命令（WSL）

```
cd /home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5
./build.sh autoconfig -o buildroot -i t113_i -b dshanpi_mcorew -n default -k linux-5.4
./build.sh bootloader
./build.sh
./build.sh pack
```

## 烧录后预期（一根 Type-C 接电脑，处于之前按 7 禁用驱动签名的启动里）

- Windows 设备管理器：`端口(COM 和 LPT)` 出现 `USB 串行设备(COMx)`（CDC-ACM）；`网络适配器` 出现 `Remote NDIS Compatible Device`/`RNDIS`，DHCP 拿到 192.168.7.1x
- 串口工具打开 COMx（115200 或任意波特率，ACM 无视波特率）：直接是 root shell
- `ssh root@192.168.7.1`（密码 root）
