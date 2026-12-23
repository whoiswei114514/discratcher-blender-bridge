# Discratcher Blender Bridge

<p align="center">
  English | <a href="README.zh-CN.md">简体中文</a> | <a href="README.zh-TW.md">正體中文</a>
</p>

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)

Blender 4.0–4.5+ add-on and [Schema v1](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.md) external plugin (`windows` / `macos` / `linux`) for exporting textured 3D GLB models, transparent RGBA renders, animation frame sequences, **Live Workspace Sync**, and headless `.blend` imports directly into **[Discratcher](https://github.com/whoiswei114514/Discratcher)** (DVD data-side hologram engraving).

- Main Discratcher fork (Schema v1 plugin host): [`whoiswei114514/Discratcher`](https://github.com/whoiswei114514/Discratcher)
- Upstream project: [`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher)
- Companion bridge (Koikatsu Sunshine BepInEx 5): [`whoiswei114514/discratcher-koikatsu-bridge`](https://github.com/whoiswei114514/discratcher-koikatsu-bridge)

---

## Features

1. **Textured 3D GLB Model Export (Lossless)**:
   - Automatically bakes procedural Principled BSDF nodes and material textures on a non-destructive temporary copy without modifying your `.blend` scene.
   - Exports rigid-body motion sampling (`Timeline` / `Turntable`) to Discratcher for parallax and viewing-angle tuning.
2. **Transparent RGBA Capture**:
   - Directly captures transparent alpha-channel PNG renders without manual background removal.
3. **Animation Frame Sequence Export**:
   - Exports frame sequences at configurable frame counts and resolutions for multi-frame holographic sequences.
4. **Live Workspace Sync**:
   - Enable Live Sync inside `View3D > Sidebar > Discratcher` to watch Blender depsgraph and frame changes with debouncing and update matching items in place (`sourceKey: blender:live:*`, `liveUpdate: true`), preserving existing position and optical settings inside Discratcher.
5. **Headless Direct `.blend` Import (`headless_export.py`)**:
   - Lets Discratcher extract models, pictures, or frame sequences from `.blend` files directly in the background via `blender -b <file.blend> --python headless_export.py`.

---

## Installation

### Method A: One-Click Install in Discratcher Plugin Manager (Recommended)

1. Open **Settings → Plugins** in Discratcher, paste `whoiswei114514/discratcher-blender-bridge` (or a release `.zip` URL / local archive), and click **Install**.
2. Click **Install Blender Add-on** on the plugin card; Discratcher auto-detects `blender.exe` / `Blender.app` / `blender` and deploys/enables the add-on in the corresponding Blender version directory.
3. Click **Launch Blender** directly from the card, or import `.blend` files headlessly in Discratcher.

### Method B: Manual Installation from GitHub Releases

1. Download the latest archive from [Releases](https://github.com/whoiswei114514/discratcher-blender-bridge/releases) and extract it.
2. In Blender 4.0–4.5+, go to **Edit → Preferences → Add-ons → Install from Disk...** (or copy `discratcher_bridge` into Blender's `scripts/addons/` folder).
3. Enable **Import-Export: Discratcher Bridge**.
4. Press **`N`** in the 3D Viewport to open the Sidebar and switch to the **Discratcher** tab.

---

## Local HTTP Bridge Protocol

Reads `<appDataDir>/bridge.json` (e.g. `%APPDATA%\dev.popcornboom.discratcher\bridge.json` on Windows, default `http://127.0.0.1:47821`) and communicates via JSON HTTP requests:

- `GET /health` — Check Discratcher connectivity and currently active `linkedKeys`
- `POST /import/model` — Import or live-update `.glb` 3D models (with optional motion JSON & `sourceKey`)
- `POST /import/picture` — Import or live-update transparent RGBA PNG renders
- `POST /import/sequence` — Import or live-update PNG frame arrays

---

## MCP Self-Declaration

This plugin self-declares `blender_import_blend`, `blender_launch`, and `discratcher://plugin/discratcher-blender-bridge/guide` inside `discratcher-plugin.json` per [Discratcher PLUGIN_SPEC](https://github.com/whoiswei114514/Discratcher/blob/main/docs/PLUGIN_SPEC.md#d-mcp-declarative-mcp-support--zero-merge-extension-contract).

## License

In accordance with upstream [`POPCORNBOOM/Discratcher`](https://github.com/POPCORNBOOM/Discratcher) and Blender Python (`bpy`) API licensing, this project is licensed under **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)**. See [LICENSE](./LICENSE).
