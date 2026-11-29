# 美控 HMI 产品线工作区

基于海奇 hcrtos SDK 的烤箱 HMI（bakebox）系列产品线开发仓库。
本仓库只保存**配置、补丁、文档**，不含 SDK 本体（SDK 在 `Z:\hcrtos`，git 管理的官方基线）。

## 资源地图

| 位置 | 内容 |
|---|---|
| `Z:\hcrtos` | 官方基线 git 仓库（hcrtos-2026.04.y 分支）+ 已合并的 bake 组件层 |
| `Z:\hcrtos\components\hsvc.bak-20260730` | 合并前的旧版 hsvc（2026-07 版），备份保留 |
| `Z:\hcrtos\components\lv_port_pc_vscode.bak-20260730` | 合并前的旧版 PC 模拟器 |
| `D:\tmp\bake` | 原厂交付的组件层原始副本（含已编译好的 PC 模拟器） |
| `D:\tmp\configs-archive-20261128` | 从 Z 盘 configs/ 归档出来的 247 个参考 defconfig |
| `D:\HStudioEnvironment` | HStudio 集成环境（mingw32 gcc14.1 + SDL2） |
| `192.168.2.100` (yanwenge/ywg) | Linux 编译主机，板端固件在这里编译 |
| `D:\meikong-sdk-customer.zip` | 客户交付包（解压到 Z:\ 即用，见 `docs/客户上手指南.md`） |

## 已完成

- [x] bake 组件层合并进 Z:\hcrtos（hsvc / lv_port_pc_vscode / apps-hstudio-bakebox）
- [x] applications/Kconfig 补注册 bakebox（原厂交付漏了两行）
- [x] PC 模拟器（mainLocal.exe，800×480）编译通过并运行
- [x] configs/ 清理：只留美控 mkhmi BL 配置，247 个参考配置归档到 D:\tmp\configs-archive-20261128
- [x] 客户交付包 D:\meikong-sdk-customer.zip（745MB）：精简 SDK + 客户上手包（课程笔记 + 模拟器 + 指南）
- [x] 交付 ZIP 中文名编码修复（Python zipfile 重打，UTF-8 flag），详见 `docs/fixes.md` #6

## PC 模拟器构建（Windows，不接板子）

```bash
cd /d/tmp/bake/components/lv_port_pc_vscode/source
export HSTUDIO_PATH="D:/HStudioEnvironment"
export PATH="/d/HStudioEnvironment/mingw32/bin:$PATH"
cmake --preset mingw32 -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build build --target mainLocal -j8
# 运行：把 SDL2.dll / libstdc++-6.dll / libgcc_s_dw2-1.dll / libwinpthread-1.dll
# 放到 exe 旁边（已在 D:/HStudioEnvironment/mingw32/bin 中）
```

## 待原厂提供

1. ~~美控应用版 defconfig~~ ✅ 2026-11-29 已拿到（`.config`，bakebox 应用版）→ `configs/hichip_hc16xx_db_c3100_v30_bakebox_defconfig`
2. ~~`cb_d3000_v10` 板级目录 / 板级 dts / 屏 dtsi~~ ✅ 2026-11-29 已拿到 `hc16xx-db-c3100-v30.dts`（板级实为 dbC3100v30，非 d3000）；屏 dtsi Z 盘自带（KS90EG 720×1280 MIPI）
3. EEZ Studio 工程对应的 EEZ Studio 版本号（`demo3.eez-project`）
4. bake 组件层对应的 hsvc 组件仓库地址（当前 .git 元数据损坏）

## 目录说明

- `configs/` — 美控 defconfig 及衍生配置（BL 版 mkhmi + 应用版 bakebox）
- `docs/` — 修复记录、平台整理报告、原厂资料整合分析（09）
- `patches/` — 对交付代码的修改（以补丁形式记录）
