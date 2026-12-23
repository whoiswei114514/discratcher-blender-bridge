# Discratcher Blender Bridge

<p align="center">
  <a href="README.md">English</a> | 简体中文 | <a href="README.zh-TW.md">正體中文</a>
</p>

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)

面向 Blender 4.0–4.5+ 的 [Schema v1](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.zh-CN.md) 外部插件（支持 Windows / macOS / Linux），用于将 Blender 中的带贴图 3D 模型、透明去背渲染图与动画帧序列直接导出至 **[Discratcher](https://github.com/whoiswei114514/Discratcher)**（DVD 光盘数据面光雕软件），并支持 **实时工作区同步（Live Workspace Sync）** 与 `.blend` 无头直接导入。

- 主程序分支（Schema v1 插件宿主）：[`whoiswei114514/Discratcher`](https://github.com/whoiswei114514/Discratcher)
- 上游原项目：[`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher)
- 姊妹插件（恋活 Sunshine BepInEx 5）：[`whoiswei114514/discratcher-koikatsu-bridge`](https://github.com/whoiswei114514/discratcher-koikatsu-bridge)

---

## 核心功能

1. **带贴图 3D GLB 模型无损导出**
   - 自动在非破坏性临时副本上烘焙程序化 Principled BSDF 节点与材质贴图，不修改原始 `.blend` 场景。
   - 支持导出刚体运动采样（`Timeline` / `Turntable`）至 Discratcher 进行光盘视差与倾转角度调校。
2. **透明去背 RGBA 渲染图捕获**
   - 直接捕获带 Alpha 透明通道的 PNG 渲染图，省去手动后期抠图。
3. **动画帧序列导出**
   - 按指定帧数与分辨率输出帧序列至 Discratcher 多帧复用／序列项目。
4. **实时工作区同步（Live Workspace Sync）**
   - 在 `View3D > Sidebar > Discratcher` 开启实时同步后，防抖监听 Blender Depsgraph 与当前帧变化，通过本地桥接自动原地更新对应条目（`sourceKey: blender:live:*`、`liveUpdate: true`），保留你在 Discratcher 中已调整的位置与光雕样式参数。
5. **`.blend` 无头直接导入（`headless_export.py`）**
   - 支持 Discratcher 在不弹出 Blender 窗口的情况下通过 `blender -b <file.blend> --python headless_export.py` 直接抽取模型、渲染图或帧序列。

---

## 安装方式

### 方式 A：在 Discratcher 插件管理器中一键安装（推荐）

1. 在 Discratcher 的 **设置 → 插件（Settings → Plugins）** 中填入 `whoiswei114514/discratcher-blender-bridge`（或仓库链接／离线 `.zip` 包）并点击 **安装**。
2. 点击插件卡片中的 **安装 Blender 插件**，Discratcher 会自动探测 `blender.exe` / `Blender.app` / `blender` 并将插件部署启用到对应版本的 Blender 目录。
3. 可直接在卡片内点击 **启动 Blender**，或将 `.blend` 文件直接导入 Discratcher 执行无头转换。

### 方式 B：从 GitHub Releases 手动安装至 Blender

1. 前往 [Releases](https://github.com/whoiswei114514/discratcher-blender-bridge/releases) 下载最新版本压缩包并解压。
2. 打开 Blender 4.0–4.5+，进入 **Edit → Preferences → Add-ons → Install from Disk...**（或将 `discratcher_bridge` 目录复制到 Blender 的 `scripts/addons/`）。
3. 勾选启用 **Import-Export: Discratcher Bridge**。
4. 在 3D 视图按 **`N`** 键展开侧边栏，切换到 **Discratcher** 分页即可使用。

---

## 本地 HTTP 桥接协议

插件优先读取 `<appDataDir>/bridge.json`（Windows 为 `%APPDATA%\dev.popcornboom.discratcher\bridge.json`，默认地址 `http://127.0.0.1:47821`），通过标准 JSON HTTP 接口与 Discratcher 通信：

- `GET /health` — 检查 Discratcher 连接状态及当前实时关联的 `linkedKeys`
- `POST /import/model` — 导入或原地更新 `.glb` 3D 模型（可附带刚体 motion JSON 与 `sourceKey`）
- `POST /import/picture` — 导入或原地更新透明 RGBA PNG
- `POST /import/sequence` — 导入或原地更新 PNG 帧序列数组

---

## MCP 自声明

本插件遵循 [Discratcher PLUGIN_SPEC](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.zh-CN.md)，在 `discratcher-plugin.json` 中自声明 `blender_import_blend`、`blender_launch` 与 `discratcher://plugin/discratcher-blender-bridge/guide`，供 `discratcher-mcp-plugin` 零合并自动发现。

## 开源许可

本插件依据上游 [`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher) 与 Blender Python（`bpy`）API 的强传染性开源协议要求，采用 **GNU General Public License v3.0 or later（`GPL-3.0-or-later`）** 开源。详见 [LICENSE](./LICENSE)。
