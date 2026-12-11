# Discratcher Blender Bridge

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)

Blender 4.0 – 4.5+ 單檔／雙檔案附加元件，用於將 Blender 中的 3D 帶貼圖模型、透明去背渲染圖與動畫影格序列直接匯入 [Discratcher](https://github.com/whoiswei114514/Discratcher/tree/feat/blender-mcp-suite)（DVD-R 光碟資料面光雕軟體），並支援 **即時工作區同步（Live Workspace Sync）** 與無頭 `.blend` 批次匯出。

Blender 4.0–4.5+ add-on for exporting textured 3D models (GLB), transparent RGBA renders, frame sequences, and real-time **Live Workspace Sync** directly to Discratcher.

- 主程式分支（含 Blender / Koikatsu 聯動與 MCP）：[whoiswei114514/Discratcher (`feat/blender-mcp-suite`)](https://github.com/whoiswei114514/Discratcher/tree/feat/blender-mcp-suite)
- 上游原專案：[POPCORNBOOM/Discratcher](https://github.com/POPCORNBOOM/Discratcher)
- 姊妹插件（戀活 Sunshine BepInEx 5）：[whoiswei114514/discratcher-koikatsu-bridge](https://github.com/whoiswei114514/discratcher-koikatsu-bridge)

---

## 核心功能 / Features

1. **3D 帶貼圖 GLB 模型匯入（無損匯出）**
   - 自動烘焙程序化 Principled BSDF 節點／材質貼圖（非破壞式暫存副本處理，不改動原 `.blend` 場景）。
   - 支援剛體動作取樣（Timeline / Turntable）傳遞至 Discratcher 進行光碟面視差與陰影角度調校。
2. **透明去背 RGBA 渲染圖擷取**
   - 直接擷取帶 Alpha 透明通道的 PNG，免去手動後製去背。
3. **動畫影格序列匯出**
   - 可依設定影格數與解析度輸出序列影格至 Discratcher 動態視差／序列專案。
4. **即時工作區同步（Live Workspace Sync）**
   - 於 `View3D > Sidebar > Discratcher` 開啟即時同步後，監聽 Blender Depsgraph 與影格變化，防抖動自動透過本機橋接端點即時原地更新 Discratcher 中的對應項目（`sourceKey: blender:live:*`、`liveUpdate: true`），保留你在 Discratcher 內已調整的位置與光雕樣式參數。
5. **無頭直接匯入（`headless_export.py`）**
   - 支援 Discratcher 在不開啟 Blender 視窗的情況下透過 `blender -b <file.blend> --python headless_export.py` 直接抽取模型／渲染圖／影格序列。

---

## 安裝方式 / Installation

### 方式 A：在 Discratcher 外掛管理器中一鍵安裝（推薦）
1. 在 Discratcher 的 **設定 > 外部外掛程式** 中貼入 `whoiswei114514/discratcher-blender-bridge`（或本倉庫 GitHub URL／Release `.zip`），點擊 **安裝**（或在離線環境點擊 **安裝 ZIP…**）。
2. 點擊外掛卡片內的 **安裝 Blender 外掛程式**，Discratcher 會自動偵測 `blender.exe`／`Blender.app` 並將外掛部署與啟用到對應的 Blender 版本目錄。
3. 可直接在卡片內點擊 **啟動 Blender**，或將 `.blend` 工程檔直接拖曳／開啟至 Discratcher 進行無頭匯入。

### 方式 B：從 GitHub Releases 手動安裝至 Blender
1. 前往 [Releases](https://github.com/whoiswei114514/discratcher-blender-bridge/releases) 下載最新版本壓縮包（如 `discratcher-blender-bridge-v1.1.0.zip`）並解壓。
2. 開啟 Blender 4.0 – 4.5+，進入 **Edit > Preferences > Add-ons > Install from Disk...**（右上角下拉選單）或將 `discratcher_bridge` 目錄複製到 Blender 的 `scripts/addons/`。
3. 勾選啟用 **Import-Export: Discratcher Bridge**。
4. 在 3D 檢視區按 **`N`** 鍵展開側邊欄，切換至 **Discratcher** 分頁即可使用。

---

## 本機 HTTP 橋接協議 / Local Bridge Protocol

外掛優先讀取 `%APPDATA%\dev.popcornboom.discratcher\bridge.json`（預設位址 `http://127.0.0.1:47821`），使用標準 JSON POST 與 Discratcher 通訊：

- `GET /health` — 檢查 Discratcher 連線狀態與目前即時連結的 `linkedKeys`
- `POST /import/model` — 匯入／即時更新 `.glb` 3D 模型（可附帶剛體 motion JSON 與 `sourceKey`）
- `POST /import/picture` — 匯入／即時更新透明 RGBA PNG
- `POST /import/sequence` — 匯入／即時更新 PNG 影格陣列

---

## 開源授權 / License

本專案依循上游 [POPCORNBOOM/Discratcher](https://github.com/POPCORNBOOM/Discratcher) 的強傳染性授權條款與 Blender Python (`bpy`) API 授權要求，採用 **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)** 開源。詳見 [LICENSE](./LICENSE)。
