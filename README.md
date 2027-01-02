# 高质量<免费>交流群

[IPQ技术讨论群](https://qm.qq.com/q/v7nMhzB4oU)

# 高质量<付费>中转站

[Krill-Code](https://www.krill-code.com/register?invite=959NHQCZGT)

# 自用修改版插件

https://github.com/VIKINGYFY/packages.git

# OpenWRT-CI

## 本仓库的编译范围与组件开关

已于 2027-01-02 合并上游 `VIKINGYFY/OpenWRT-CI` 的 `be169dd`，
包含 netis NX30 v2 和配置优先级/目标校验更新。
跟随上游移除 AIROHA-AN7581、AIROHA-AN7583 的配置、AIROHA-ALL 工作流及旧手动入口。
光猫编译和完整 ONU 定制已迁往 [Juanpujol674/OpenONU-CI](https://github.com/Juanpujol674/OpenONU-CI)。
迁移前的配置可在 `archive/before-onu-migration-20270102` 分支查阅。

默认云编译运行 **IPQ53XX、IPQ60XX-WIFI-NO、IPQ60XX-WIFI-YES**。
`QCA-ALL` 编译 IPQ53XX，`QCB-ALL` 编译 IPQ60XX；`OWRT-ALL` 只包含 ROCKCHIP/X86，默认跳过。
仓库 Actions 变量 `ENABLE_ALL_PLATFORMS=true` 恢复 IPQ807X、IPQ95XX、MEDIATEK、ROCKCHIP、X86。
这些保留平台可通过开关恢复；上游删除的 AIROHA 平台不再由此开关恢复。
`TEST` 为手动测试配置，不参加自动编译，也不是正式编译的前置条件。
`WRT-TEST` 默认选择 IPQ53XX；其 `TEST=true` 仅输出配置文件。

默认 LAN **192.168.1.1**，Wi-Fi **OWRT**，**无密码（开放网络）**。
这些是首次启动/恢复出厂默认值，保留旧配置升级时仍使用现有设置。

HomeProxy/sing-box、Samba4/内核 SMB 服务、苹果 USB 网络及 coremark/iperf3 默认不编入固件。
开关集中在 `Config/COMMON.txt` 末尾，按功能分组；`n` 表示不编译，恢复某组时将该组配置全部改为 `y`。
此文件在通用配置、私有配置及手动插件参数之后应用，`defconfig` 后还会检查，避免被依赖重新选中。
这些是固件编译开关，修改并合并后需重新编译、刷入固件才生效；LuCI 中停用服务不会缩小固件。

所有平台，包括手动选择的 `TEST`，统一加载 `Config/COMMON.txt`：

- 集成 [xxxpush/xxmesh](https://github.com/xxxpush/xxmesh) 的 `luci-app-zmesh`、
  `zmeshd`、`zmeshd-ir`、`zmesh-ctl`，以及
  [xxxpush/xxmesh-agent](https://github.com/xxxpush/xxmesh-agent) 的 `zmesh-agent`。
  两个仓库分别固定在 `dfa7abb8bd021463d7dbf68a1e1638ce18e42a71` 和
  `a5181cd4c22c9b7c99aff51b7a6cb4f208ca4377`，版本入口为 `Scripts/Extras.sh`。
  默认保留上游的 OpenWrt 后端和完整主控协议配置；Mesh 出厂为停用状态，刷机后在 LuCI 中选择主控/代理角色并配置。
  不支持无线的硬件仍可编入组件，但无线 Mesh 功能取决于设备、驱动和 hostapd 支持，尚未实机验证。
  GitHub CI 执行固定版本的主控和代理构建/安装配方，检查生成文件路径；此检查使用主机 GCC，完整固件仍需目标平台云编译验证。

- 安装 Nikki 和 Tailscale 管理界面；关闭 OpenClash 和 Momo。
  `luci-app-tailscale` 来自 `asvow/luci-app-tailscale` 固定提交
  `534eb3f3acba24dac4e6fee9fa33049b004ef121`，搭配软件源中的 `tailscale`。
  按该插件上游说明移除后端包重复提供的 init/config 文件，避免文件归属冲突；
  默认不启用 Tailscale，刷机后在 LuCI 中配置并登录。
- 不集成 Honk：不下载其源码或归档，并显式关闭 `honk` 和 `luci-app-honk`。
  内核调试信息与 BTF 使用源码原有策略，不再为 Honk 强制调整。
- 正式固件编译时下载 [zashboard 最新版 dist.zip](https://github.com/Zephyruso/zashboard/releases/latest/download/dist.zip)，
  去掉归档的 `dist/` 层，通过 OpenWrt 的 `files/` 覆盖目录预置到
  `/etc/nikki/run/ui/zashboard/`，其中直接包含 `index.html` 和 `assets/`。
  Nikki 默认配置使用 `ui_path=ui`、`ui_name=zashboard`，更新地址也使用同一个 `dist.zip`。
  下载失败或压缩包结构异常时明确停止编译；仅输出配置的 `TEST` 模式跳过下载。
  新默认值适用于首次启动；保留配置升级的设备需在 Nikki 的外部控制设置中确认面板路径和名称。
- 补齐华为 5G 通信壳的 ECM / NCM / RNDIS USB 网卡、串口、模式切换、NCM 协议组件。
  壳子的 USB 工作模式需与接口设置匹配：ECM/RNDIS 通常对 USB 网卡建立 DHCP 客户端，
  NCM 设备按实际控制端口和 APN 配置 NCM；不自动改写 WAN 或防火墙。
  仍需设备具备可用的 USB 主机接口、对应 USB 控制器驱动及足够供电，尚未进行实机测试。

## 同步上游

更新应合并到 `Juanpujol674/OpenWRT-CI:main`，保留公共组件配置、LAN/Wi-Fi 默认值和平台开关。
Fork 含个人提交是正常状态，不需要将个人定制 PR 提交给上游；出现冲突应解决后合并，避免强制覆盖。
ONU 专用包、AN7581 音频检查及其开关已随光猫编译迁至 OpenONU-CI，不再在本仓库执行。

官方版：

https://github.com/immortalwrt/immortalwrt.git

自用版：

https://github.com/VIKINGYFY/immortalwrt.git

# U-BOOT

高通版-沉心：

https://github.com/chenxin527/uboot-qsdk12.5-build.git

高通版-小猪：

https://github.com/1980490718/u-boot-2016.git

联发科-全新版：

https://github.com/VIKINGYFY/UBOOT-CI/releases

联发科-官方版：

https://drive.wrt.moe/uboot/mediatek

# 固件简要说明

自动清理计划为每天北京时间 21:13；成功完成后触发平台固件编译，实际开始时间以 GitHub Actions 为准。

固件信息里的时间为编译开始的时间，方便核对上游源码提交时间。

MEDIATEK系列、QUALCOMMAX系列、ROCKCHIP系列、X86系列。

# 目录简要说明

workflows——自定义CI配置

Scripts——自定义脚本

Config——自定义配置

## Star History

<a href="https://www.star-history.com/?repos=vikingyfy%2Fopenwrt-ci&type=date&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&theme=dark&legend=top-left" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&legend=top-left" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=vikingyfy/openwrt-ci&type=date&legend=top-left" />
 </picture>
</a>
