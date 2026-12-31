# 高质量<免费>交流群

[IPQ技术讨论群](https://qm.qq.com/q/v7nMhzB4oU)

# 高质量<付费>中转站

[Krill-Code](https://www.krill-code.com/register?invite=959NHQCZGT)

# 本地编译器

https://github.com/VIKINGYFY/OWRT-Tools.git

# 自用修改版插件

https://github.com/VIKINGYFY/packages.git

# OpenWRT-CI

## 本仓库的编译范围与组件开关

默认云编译运行 **AIROHA-AN7581、AIROHA-AN7583、IPQ53XX、IPQ60XX-WIFI-NO、IPQ60XX-WIFI-YES**。
AIROHA 两个子平台由新的 `AIROHA-ALL` 工作流编译；`OWRT-ALL` 现在仅包含 ROCKCHIP/X86，默认跳过。
所有平台默认 LAN 地址为 **192.168.1.1**；Wi-Fi 名称为 `OWRT`，**无密码（开放网络）**。
这些是首次启动/恢复出厂默认值，保留旧配置升级时仍会使用设备现有的 LAN/Wi-Fi 设置。
其余平台配置和工作流保留，通过开关恢复。`TEST` 是一个单独的测试机型配置，
不是正常编译的前置条件，不参加自动编译；需要时可从 `WRT-TEST` 手动选择。
`WRT-TEST` 的 `TEST=true` 则表示只生成配置、不编译固件，与平台名 `TEST` 含义不同。

在 GitHub 仓库 **Settings → Secrets and variables → Actions → Variables** 设置：

| 变量 | 未设置时 | 用途 |
| --- | --- | --- |
| `ENABLE_ALL_PLATFORMS` | `false` | 设为 `true` 恢复 ROCKCHIP、X86、IPQ807X、IPQ95XX、MEDIATEK 的编译 |
| `AIROHA_ONU_APP` | `true` | 设为 `false` 关闭 AIROHA 的 ONU 主插件及其后端 |
| `AIROHA_ONU_DEBUG` | `false` | 设为 `true` 增加 `airoha-pon-debug` 诊断工具 |
| `AIROHA_ONU_STATUS` | `false` | 设为 `true` 增加 `luci-app-pon-status` 状态卡片 |

变量值请使用小写 `true` / `false`。关闭全平台开关时，`MTK-ALL` 和 `OWRT-ALL` 会跳过；
`WRT-TEST` 的选择列表仍保留历史平台，但选择未启用的平台会跳过任务。
开关默认值已写入工作流，不必先创建变量才能编译。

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

AIROHA 从 [OpenWrt_ONU_CONFIG](https://github.com/naoki66/OpenWrt_ONU_CONFIG)
固定提交 `3cb13560459f1d51136dac662baa1f399028b2b4` 引入 ONU 软件包。
`luci-app-onu` 强制依赖 `airoha-ponctl` 和 `airoha-pond`，主插件开启时这两个后端必须一起安装；
诊断工具和状态卡片分别由上述开关控制。关闭主插件可以用于兼容性排查。
主插件开启时，自动排除旧版 `luci-app-pon`、`luci-app-iptv` 及其中文翻译，
并移除 AIROHA 设备默认包中的对应条目，避免与 ONU 包内的同名文件发生打包冲突。
这些旧插件的负向条目（例如 `-luci-app-pon`）也会清除，避免镜像阶段要求 APK 删除不存在的包；
其它驱动、后端的排除条目保留。
关闭主插件时不修改旧版插件的选择或设备默认包。
ONU 软件包在 AIROHA-AN7581、AIROHA-AN7583 配置下启用，需要源码提供 `kmod-airoha-xpon` 等依赖。

AN7581 的全机型构建显式编译 `kmod-sound-soc-an7581-wm8960` 为独立包（`m`），
供上游 Multi-EVB 开发板的 `DEVICE_PACKAGES` 安装；不因此将它加入所有机型的公共根文件系统。
配置检查会确认该包在 `defconfig` 后仍为 `m` 或 `y`，缺失时提前报错。
同时显式启用 `audio-support=y`：上游 `kmod-sound-core` 将其作为非自动选择的依赖，
仅选择音频驱动会被 `defconfig` 删除。此依赖也在私有配置之后强制应用并检查。

组件策略在 `PRIVATE.txt`、手动 `PACKAGE` 调整之后应用，确保不会被覆盖；
要改变上述统一策略请修改 `Config/COMMON.txt` 或 ONU 变量。
工作流在 `make defconfig` 后核对实际选项，依赖缺失或选项被静默移除时直接报错，
避免发布缺少所需组件的固件。首次验证可手动运行 `WRT-TEST`，选择平台并保留 `TEST=true`。

## 同步上游

本次已合并上游 `VIKINGYFY/OpenWRT-CI` 的 `4dd9325`，包括 AN7583 配置、独立 AIROHA 工作流和构建准备脚本调整，保留本仓库的组件、平台开关与 ONU 冲突修复。
Fork 与上游各有提交时，可将上游更新合并到本仓库，不需要把自己的定制提交给上游。
后续在 GitHub Desktop 的 Repository → Repository settings → Fork behavior 保持 **For my own purposes**，
创建 PR 时目标应为 `Juanpujol674/OpenWRT-CI:main`。若 GitHub 的 Sync fork 无法自动处理冲突，
应在本地合并上游并解决冲突，再推送到自己的仓库，避免使用会丢弃定制的强制覆盖。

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
