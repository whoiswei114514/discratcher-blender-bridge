# SPDX-License-Identifier: LicenseRef-GPLv3-NC-1.0
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def emit_json(obj):
    sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def fail_json(message):
    emit_json({"ok": False, "error": str(message)})
    sys.exit(1)


def resolve_blender_exe():
    env_path = (os.environ.get("DISCRATCHER_HOST_PATH") or "").strip()
    if env_path:
        p = Path(env_path).expanduser()
        if p.is_file():
            return str(p)
        if p.is_dir():
            if sys.platform == "darwin":
                mac_bin = p / "Contents" / "MacOS" / "Blender"
                if mac_bin.is_file():
                    return str(mac_bin)
            cand = p / "blender"
            if cand.is_file():
                return str(cand)

    candidates = []
    if sys.platform == "darwin":
        candidates.extend([
            "/Applications/Blender.app/Contents/MacOS/Blender",
            os.path.expanduser("~/Applications/Blender.app/Contents/MacOS/Blender"),
        ])
    else:
        candidates.extend([
            "/usr/bin/blender",
            "/usr/local/bin/blender",
            "/snap/bin/blender",
        ])

    for c in candidates:
        if os.path.isfile(c) and os.access(c, os.X_OK):
            return c

    which = shutil.which("blender")
    if which:
        return which
    return None


def get_blender_minor_version(exe):
    if not exe:
        return None
    exe_path = Path(exe).resolve()
    # 1. Parent folder name (e.g. "Blender 4.2")
    m = re.search(r"Blender\s+(\d+\.\d+)", exe_path.parent.name, re.IGNORECASE)
    if m:
        return m.group(1)
    # 2. Sibling <major>.<minor> directory next to binary or macOS Resources/Info.plist
    for base in (exe_path.parent, exe_path.parent.parent / "Resources"):
        if base.is_dir():
            try:
                for child in base.iterdir():
                    if child.is_dir() and re.match(r"^\d+\.\d+$", child.name):
                        return child.name
            except OSError:
                pass
    plist_path = exe_path.parent.parent / "Info.plist"
    if plist_path.is_file():
        try:
            text = plist_path.read_text(encoding="utf-8", errors="ignore")
            m = re.search(r"CFBundleShortVersionString</key>\s*<string>\s*(\d+\.\d+)", text)
            if m:
                return m.group(1)
        except OSError:
            pass
    # 3. Slow fallback: launch blender --version only if metadata inspection failed
    try:
        out = subprocess.check_output([exe, "--version"], stderr=subprocess.STDOUT, text=True, timeout=15)
        m = re.search(r"Blender\s+(\d+\.\d+)", out)
        if m:
            return m.group(1)
    except Exception:
        pass
    return None


def blender_user_base():
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / "Blender"
    xdg = os.environ.get("XDG_CONFIG_HOME")
    if xdg:
        return Path(xdg) / "blender"
    return Path.home() / ".config" / "blender"


def find_installed_addon_dirs(minor_ver):
    base = blender_user_base()
    if not base.is_dir():
        return []
    if minor_ver:
        exact = base / minor_ver / "scripts" / "addons" / "discratcher_bridge"
        if (exact / "__init__.py").is_file():
            return [exact]
    found = []
    for child in base.iterdir():
        if child.is_dir():
            cand = child / "scripts" / "addons" / "discratcher_bridge"
            if (cand / "__init__.py").is_file():
                found.append(cand)
    return found


def plugin_root():
    env_dir = (os.environ.get("DISCRATCHER_PLUGIN_DIR") or "").strip()
    return Path(env_dir) if env_dir else Path(__file__).resolve().parent


def action_status(blender_exe, minor_ver):
    installed = find_installed_addon_dirs(minor_ver)
    addon_ok = len(installed) > 0
    if not blender_exe:
        detail = "Blender executable not found. Select Blender manually."
        detail_zh = "未检测到 Blender，请手动指定 Blender 可执行文件。"
    elif addon_ok:
        detail = f"Blender {minor_ver or ''} detected; add-on installed.".strip()
        detail_zh = f"已检测到 Blender {minor_ver or ''}，插件已部署就绪。"
    else:
        detail = f"Blender {minor_ver or ''} detected; add-on not installed yet.".strip()
        detail_zh = f"已检测到 Blender {minor_ver or ''}，尚未安装 Blender 插件。"
    emit_json({
        "ok": True,
        "hostDetected": bool(blender_exe),
        "hostPath": blender_exe,
        "addonInstalled": addon_ok,
        "detail": detail,
        "detailZh": detail_zh,
    })


def action_install(root, blender_exe, minor_ver):
    if not blender_exe:
        fail_json("Blender executable not found. Select Blender first.")
    if not minor_ver:
        fail_json("Could not determine Blender version.")
    src_dir = root / "discratcher_bridge"
    if not (src_dir / "__init__.py").is_file():
        fail_json(f"Plugin source missing: {src_dir}")

    target_dir = blender_user_base() / minor_ver / "scripts" / "addons" / "discratcher_bridge"
    target_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src_dir / "__init__.py", target_dir / "__init__.py")
    shutil.copy2(src_dir / "headless_export.py", target_dir / "headless_export.py")
    lic = root / "LICENSE"
    if lic.is_file():
        shutil.copy2(lic, target_dir / "LICENSE")

    py_expr = "import bpy; bpy.ops.preferences.addon_enable(module='discratcher_bridge'); bpy.ops.wm.save_userpref()"
    subprocess.run(
        [blender_exe, "-b", "--factory-startup", "--python-expr", py_expr],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        timeout=60,
    )
    emit_json({
        "ok": True,
        "hostDetected": True,
        "hostPath": blender_exe,
        "addonInstalled": True,
        "detail": f"Installed and enabled Discratcher Bridge in Blender {minor_ver}.",
        "detailZh": f"已安装并启用 Blender {minor_ver} 的 Discratcher Bridge 插件。",
    })


def action_uninstall(blender_exe):
    if blender_exe:
        py_expr = "import bpy; bpy.ops.preferences.addon_disable(module='discratcher_bridge'); bpy.ops.wm.save_userpref()"
        try:
            subprocess.run(
                [blender_exe, "-b", "--factory-startup", "--python-expr", py_expr],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=30,
            )
        except Exception:
            pass
    base = blender_user_base()
    if base.is_dir():
        for child in base.iterdir():
            cand = child / "scripts" / "addons" / "discratcher_bridge"
            if cand.exists():
                shutil.rmtree(cand, ignore_errors=True)
    emit_json({
        "ok": True,
        "hostDetected": bool(blender_exe),
        "hostPath": blender_exe,
        "addonInstalled": False,
        "detail": "Removed Discratcher Bridge from Blender add-ons.",
        "detailZh": "已移除 Blender 中的 Discratcher Bridge 插件。",
    })


def action_launch(blender_exe):
    if not blender_exe:
        fail_json("Blender executable not found.")
    subprocess.Popen(
        [blender_exe],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    emit_json({"ok": True})


def action_import_file(root, blender_exe):
    if not blender_exe:
        fail_json("Blender executable not found. Configure Blender before importing .blend files.")
    input_file = (os.environ.get("DISCRATCHER_INPUT_FILE") or "").strip()
    if not input_file or not os.path.isfile(input_file):
        fail_json(f"Input .blend file not found: {input_file}")

    opts = {}
    raw_opts = os.environ.get("DISCRATCHER_IMPORT_OPTIONS_JSON") or ""
    if raw_opts.strip():
        try:
            parsed = json.loads(raw_opts)
            if isinstance(parsed, dict):
                opts = parsed
        except Exception:
            pass

    kind = str(opts.get("kind") or "model")
    frames = int(opts.get("frames") or 16)
    size = int(opts.get("size") or 512)
    tilt = float(opts.get("tilt") or 8.0)
    scope = str(opts.get("scope") or "VISIBLE")

    cache_base = (os.environ.get("DISCRATCHER_CACHE_DIR") or "").strip() or tempfile.gettempdir()
    out_dir = os.path.join(cache_base, f"blend_import_{os.getpid()}_{int(time.time() * 1000)}")
    os.makedirs(out_dir, exist_ok=True)

    script_path = root / "discratcher_bridge" / "headless_export.py"
    if not script_path.is_file():
        fail_json(f"Missing headless_export.py at: {script_path}")

    cmd = [
        blender_exe,
        "-b",
        input_file,
        "--python",
        str(script_path),
        "--",
        "--kind",
        kind,
        "--out",
        out_dir,
        "--frames",
        str(frames),
        "--size",
        str(size),
        "--tilt",
        str(tilt),
        "--scope",
        scope,
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if proc.returncode != 0:
        fail_json(f"Blender headless export failed (exit {proc.returncode}): {proc.stdout}")

    match = re.search(r"DISCRATCHER_RESULT_JSON:(\{.*\})", proc.stdout)
    if not match:
        fail_json(f"Headless export did not emit DISCRATCHER_RESULT_JSON. Output: {proc.stdout}")

    payload = json.loads(match.group(1))
    payload["focusWindow"] = True
    emit_json({"ok": True, "import": payload})


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    root = plugin_root()
    blender_exe = resolve_blender_exe()
    minor_ver = get_blender_minor_version(blender_exe)

    if action == "status":
        action_status(blender_exe, minor_ver)
    elif action == "install":
        action_install(root, blender_exe, minor_ver)
    elif action == "uninstall":
        action_uninstall(blender_exe)
    elif action == "launch":
        action_launch(blender_exe)
    elif action == "import-file":
        action_import_file(root, blender_exe)
    else:
        fail_json(f"Unsupported action: {action}")


if __name__ == "__main__":
    main()
