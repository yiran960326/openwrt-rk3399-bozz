# RK3399 bozz (sw799a) OpenWrt 云编译包

给你的板子（**Bozz RK3399 / SW799a / Fine3399**，4×A53 + 2×A72）用：GitHub Actions 在线编译 lede rootfs，再用 flippy 框架打包成整盘镜像。内置 PassWall2、SSR-Plus、OpenClash、sing-box、xray-core 等，内核走 flippy 6.6 分支。

## 一、仓库结构

```
仓库根/
├── .github/workflows/
│   └── build-openwrt.yml      # 主 workflow：编 rootfs + 打包 + 上传 Release
├── config/
│   ├── feeds-append.conf       # 附加 feed：passwall2、passwall-packages、openclash
│   └── diy.config             # 选包清单（UI + 内核 + 附加服务）
├── scripts/
│   ├── setup-feeds.sh          # 合并 feed 并安装
│   └── customize-rootfs.sh     # 写入架构与选包，生成 defconfig
└── README.md
```

## 二、使用前准备

1. 仓库 **Settings → Actions → General → Workflow permissions**，勾选 **Read and write permissions**（否则上传 Release 会被拒）。
2. 确认仓库已启用 Actions（Actions 标签页 → Enable）。

## 三、触发编译

1. 仓库页面 **Actions → Build OpenWrt RK3399 bozz → Run workflow**。
2. 内核分支默认 `6.6.y`（也可切 6.1.y / 6.12.y），板名:dtb 保持默认。
3. 首次编译约 1.5~3 小时。完成后固件出现在 **Releases**，文件名形如 `openwrt_rockchip_bozz-*.img.gz`，附 sha256。

## 四、内置软件包（config/diy.config）

| 类别 | 包 |
| --- | --- |
| 代理 UI | luci-app-passwall2、luci-app-ssr-plus、luci-app-openclash |
| 代理内核 | sing-box、xray-core、xray-plugin、v2ray-geodata、shadowsocks-rust、shadowsocksr-libev |
| 附加 | luci-app-adguardhome、luci-app-alist、luci-app-frpc/frps |

增减包：编辑 `config/diy.config`，按 `CONFIG_PACKAGE_<包名>=y` 增删，删掉对应行即不打包。

## 五、刷进盒子（三选一）

### 方式 A：现网系统内 A/B 在线升级（推荐，可回滚）

1. 把 Releases 里的 `*.img.gz` 传到盒子共享分区 `/mnt/mmcblk2p4/`。
2. SSH 执行（flippy 自带 rockchip 更新脚本）：

```
openwrt-update-rockchip /mnt/mmcblk2p4/<固件名>.img.gz yes restore
```

脚本自动把新系统写入备用分区 p3、改引导、重启；原 p2 保留，异常可切回。重启后默认 `192.168.1.1`，root / password。

### 方式 B：U 盘启动试用后写 eMMC

镜像用 balenaEtcher/Rufus 写到 U 盘，盒子从 U 盘启动，确认网口 / 无线正常后，再在系统里执行安装到 eMMC。

### 方式 C：maskrom 线刷（救砖用）

RK3399 进 maskrom 短接触点 + 双公头 USB 连电脑，AndroidTool / rkdeveloptool 写整盘镜像。只在 A/B 起不来时用。

## 六、关键风险与核对点（务必先看）

1. **设备树（dtb）**：6.6 flippy 内核包里对应的是 `rk3399-bozz-sw799.dtb`（compatible `rk3399-sw799`）；现网用的 `rk3399-bozz-sw799a.dtb` 不在该内核包内。两者是同一 SW799 核心板的相近设备树，**首次启动需核对网口 / 显示是否正常**。若异常，可把现网 `/boot` 里的 `rk3399-bozz-sw799a.dtb` 取出，替换进新固件 boot 分区再试。
2. **网卡**：板载 GMAC（stmmac/rk_gmac-dwmac）+ USB RTL8153（r8152）。两个驱动主线 / flippy 内核均已包含；启动后确认 `eth0/eth1` 都识别。
3. **分区空间**：rootfs 目标 960M，选包别太臃肿，避免备用分区 p3 装不下。
4. **包管理器**：lede master 跟踪 OpenWrt 快照，若新快照已切 apk 而 flippy 打包链路仍按 opkg 处理，个别 ipk 可能需手动装；遇到装包异常，可在 workflow 里把源码固定到稳定分支（24.10）再编。

## 七、刷机后要补回的现网定制

* 配置备份：本地 `OpenWrt备份-20261220.tar.gz`，路由器 p4 `/mnt/mmcblk2p4/backup-20261220/`
* 自愈分流脚本：`/root/pw2-post-fix.sh`（含 tg/ins/x-node 专用出站规则）
* 节点清单：`/tmp/nodes.json`、`/tmp/v.json`（重启易失，刷机后重新导入）
* 现网 UCI 节点与分流组：`/etc/config/passwall2`（备份副本在 p4 备份目录）

## 八、常见问题

* **编译报某个包不存在**：检查 `feeds-append.conf` 对应仓库是否改名；`.config` 里该行可先注释掉重跑。
* **defconfig 提示 armvirt 设备名不对**：在 menuconfig 路径 `Target System → ARMv8 (armvirt) → Generic 64-bit` 核对设备名，改 `scripts/customize-rootfs.sh` 里的 `DEVICE_generic`。
* **Actions 找不到 rootfs**：确认产物在 `openwrt/bin/targets/armvirt/64/*rootfs.tar.gz`，`ROOTFS_GLOB` 通配与之匹配。
* **刷完起不来**：先进 U 盘 / maskrom 救砖；A/B 模式下可改引导 `rootdev` 指回原 p2 UUID 回滚。
