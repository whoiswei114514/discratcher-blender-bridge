# Discratcher Blender Bridge

<p align="center">
  <a href="README.md">English</a> | <a href="README.zh-CN.md">简体中文</a> | 正體中文
</p>

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)

面向 Blender 4.0–4.5+ 的 [Schema v1](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.zh-CN.md) 外部外掛（支援 Windows / macOS / Linux），用於將 Blender 中的帶貼圖 3D 模型、透明去背算圖與動畫影格序列直接匯入 **[Discratcher](https://github.com/whoiswei114514/Discratcher)**（DVD 光碟資料面光雕軟體），並支援 **即時工作區同步（Live Workspace Sync）** 與 `.blend` 無頭直接匯入。

- 主程式分支（Schema v1 外掛宿主）：[`whoiswei114514/Discratcher`](https://github.com/whoiswei114514/Discratcher)
- 上游原專案：[`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher)
- 姊妹外掛（戀活 Sunshine BepInEx 5）：[`whoiswei114514/discratcher-koikatsu-bridge`](https://github.com/whoiswei114514/discratcher-koikatsu-bridge)

---

## 核心功能

1. **帶貼圖 3D GLB 模型無損匯出**
   - 自動於非破壞性暫存副本上烘焙程序化 Principled BSDF 節點與材質貼圖，不更動原始 `.blend` 場景。
   - 支援匯出剛體動作取樣（`Timeline` / `Turntable`）至 Discratcher 進行光碟視差與傾轉角度調校。
2. **透明去背 RGBA 算圖擷取**
   - 直接擷取帶 Alpha 透明通道的 PNG 算圖結果，免去手動後製去背。
3. **動畫影格序列匯出**
   - 依指定影格數與解析度輸出影格序列至 Discratcher 多影格複用／序列專案。
4. **即時工作區同步（Live Workspace Sync）**
   - 於 `View3D > Sidebar > Discratcher` 開啟即時同步後，防抖監聽 Blender Depsgraph 與目前影格變化，透過本機橋接自動原地更新對應項目（`sourceKey: blender:live:*`、`liveUpdate: true`），保留你在 Discratcher 內已調整的位置與光雕樣式參數。
5. **`.blend` 無頭直接匯入（`headless_export.py`）**
   - 支援 Discratcher 於不開啟 Blender 視窗的情況下透過 `blender -b <file.blend> --python headless_export.py` 直接抽取模型、算圖或影格序列。

---

## 安裝方式

### 方式 A：在 Discratcher 外掛管理器中一鍵安裝（推薦）

1. 於 Discratcher 的 **設定 → 外掛（Settings → Plugins）** 中填入 `whoiswei114514/discratcher-blender-bridge`（或倉庫連結／離線 `.zip` 檔）並點擊 **安裝**。
2. 點擊外掛卡片內的 **安裝 Blender 外掛**，Discratcher 會自動偵測 `blender.exe` / `Blender.app` / `blender` 並將外掛部署啟用至對應版本的 Blender 目錄。
3. 可直接在卡片內點擊 **啟動 Blender**，或將 `.blend` 工程檔直接匯入 Discratcher 進行無頭轉檔。

### 方式 B：從 GitHub Releases 手動安裝至 Blender

1. 前往 [Releases](https://github.com/whoiswei114514/discratcher-blender-bridge/releases) 下載最新版本壓縮包並解壓。
2. 開啟 Blender 4.0–4.5+，進入 **Edit → Preferences → Add-ons → Install from Disk...**（或將 `discratcher_bridge` 目錄複製到 Blender 的 `scripts/addons/`）。
3. 勾選啟用 **Import-Export: Discratcher Bridge**。
4. 於 3D 檢視區按 **`N`** 鍵展開側邊欄，切換至 **Discratcher** 分頁即可使用。

---

## 本機 HTTP 橋接協議

外掛優先讀取 `<appDataDir>/bridge.json`（Windows 為 `%APPDATA%\dev.popcornboom.discratcher\bridge.json`，預設位址 `http://127.0.0.1:47821`），透過標準 JSON HTTP 介面與 Discratcher 通訊：

- `GET /health` — 檢查 Discratcher 連線狀態與目前即時連結的 `linkedKeys`
- `POST /import/model` — 匯入或原地更新 `.glb` 3D 模型（可附帶剛體 motion JSON 與 `sourceKey`）
- `POST /import/picture` — 匯入或原地更新透明 RGBA PNG
- `POST /import/sequence` — 匯入或原地更新 PNG 影格序列陣列

---

## MCP 自聲明

本外掛遵循 [Discratcher PLUGIN_SPEC](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.zh-CN.md)，於 `discratcher-plugin.json` 中自聲明 `blender_import_blend`、`blender_launch` 與 `discratcher://plugin/discratcher-blender-bridge/guide`，供 `discratcher-mcp-plugin` 零合併自動發現。

## 開源授權

本專案依循上游 [`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher) 與 Blender Python（`bpy`）API 的強傳染性授權條款要求，採用 **GNU General Public License v3.0 or later（`GPL-3.0-or-later`）** 開源。詳見 [LICENSE](./LICENSE)。
