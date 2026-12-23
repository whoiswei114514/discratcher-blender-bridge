# SPDX-License-Identifier: LicenseRef-GPLv3-NC-1.0
param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'install', 'uninstall', 'launch', 'import-file')]
    [string]$Action = 'status'
)

[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = [Console]::OutputEncoding
$ErrorActionPreference = 'Stop'

function Emit-Json([hashtable]$Obj) {
    $json = $Obj | ConvertTo-Json -Depth 12 -Compress
    [Console]::Out.WriteLine($json)
}

function Fail-Json([string]$Message) {
    Emit-Json @{ ok = $false; error = $Message }
    exit 1
}

function Compare-NaturalVersion([string]$A, [string]$B) {
    $pa = [regex]::Split($A, '(\d+)')
    $pb = [regex]::Split($B, '(\d+)')
    $len = [Math]::Max($pa.Length, $pb.Length)
    for ($i = 0; $i -lt $len; $i++) {
        $sa = if ($i -lt $pa.Length) { $pa[$i] } else { '' }
        $sb = if ($i -lt $pb.Length) { $pb[$i] } else { '' }
        $na = 0; $nb = 0
        if ([int]::TryParse($sa, [ref]$na) -and [int]::TryParse($sb, [ref]$nb)) {
            if ($na -ne $nb) { return $na.CompareTo($nb) }
        } else {
            $c = [string]::Compare($sa, $sb, $true)
            if ($c -ne 0) { return $c }
        }
    }
    return 0
}

function Resolve-BlenderExe {
    $fromEnv = $env:DISCRATCHER_HOST_PATH
    if (-not [string]::IsNullOrWhiteSpace($fromEnv)) {
        $cand = $fromEnv.Trim()
        if ((Test-Path -LiteralPath $cand -PathType Container)) {
            $sub = Join-Path $cand 'blender.exe'
            if (Test-Path -LiteralPath $sub -PathType Leaf) { return $sub }
        }
        if (Test-Path -LiteralPath $cand -PathType Leaf) { return $cand }
    }

    $hits = New-Object System.Collections.Generic.List[string]
    $roots = @()
    if ($env:ProgramFiles) { $roots += (Join-Path $env:ProgramFiles 'Blender Foundation') }
    if (${env:ProgramFiles(x86)}) { $roots += (Join-Path ${env:ProgramFiles(x86)} 'Blender Foundation') }
    if ($env:LOCALAPPDATA) { $roots += (Join-Path $env:LOCALAPPDATA 'Programs\Blender Foundation') }

    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        Get-ChildItem -LiteralPath $root -Directory -Filter 'Blender *' -ErrorAction SilentlyContinue | ForEach-Object {
            $exe = Join-Path $_.FullName 'blender.exe'
            if (Test-Path -LiteralPath $exe -PathType Leaf) { $hits.Add($exe) }
        }
    }

    if ($hits.Count -gt 0) {
        $sorted = $hits | Sort-Object {
            $name = Split-Path (Split-Path $_ -Parent) -Leaf
            if ($name -match '(\d+(?:\.\d+)*)') { $matches[1] } else { '0' }
        } -Descending
        # Tie-break via natural version comparison on parent folder name.
        $best = $hits[0]
        foreach ($h in $hits) {
            $na = Split-Path (Split-Path $best -Parent) -Leaf
            $nb = Split-Path (Split-Path $h -Parent) -Leaf
            if ((Compare-NaturalVersion $nb $na) -gt 0) { $best = $h }
        }
        return $best
    }

    foreach ($name in @('blender.exe', 'blender')) {
        foreach ($dir in ($env:PATH -split ';')) {
            if ([string]::IsNullOrWhiteSpace($dir)) { continue }
            $cand = Join-Path $dir.Trim('"') $name
            if (Test-Path -LiteralPath $cand -PathType Leaf) {
                return $cand
            }
        }
    }
    return $null
}

function Get-BlenderMinorVersion([string]$Exe) {
    if (-not $Exe) { return $null }
    $dir = [System.IO.Path]::GetDirectoryName($Exe)
    $parent = [System.IO.Path]::GetFileName($dir)
    if ($parent -match 'Blender\s+(\d+\.\d+)') { return $matches[1] }
    try {
        $verDir = Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^\d+\.\d+$' } |
            Select-Object -First 1
        if ($verDir) { return $verDir.Name }
    } catch {}
    try {
        $vi = (Get-Item -LiteralPath $Exe -ErrorAction Stop).VersionInfo
        foreach ($v in @($vi.ProductVersion, $vi.FileVersion)) {
            if ($v -and $v -match '(\d+\.\d+)') { return $matches[1] }
        }
    } catch {}
    try {
        $out = & $Exe --version 2>$null | Out-String
        if ($out -match 'Blender\s+(\d+\.\d+)') {
            return $matches[1]
        }
    } catch {}
    return $null
}

function Get-BlenderAppDataBase {
    $appData = if ($env:APPDATA) { $env:APPDATA } else { [Environment]::GetFolderPath('ApplicationData') }
    return (Join-Path $appData 'Blender Foundation\Blender')
}

function Find-InstalledAddonDirs([string]$MinorVer) {
    $base = Get-BlenderAppDataBase
    $found = @()
    if (-not (Test-Path -LiteralPath $base -PathType Container)) { return $found }
    if ($MinorVer) {
        $exact = Join-Path $base "$MinorVer\scripts\addons\discratcher_bridge"
        if (Test-Path -LiteralPath (Join-Path $exact '__init__.py') -PathType Leaf) {
            return @($exact)
        }
    }
    Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $cand = Join-Path $_.FullName 'scripts\addons\discratcher_bridge'
        if (Test-Path -LiteralPath (Join-Path $cand '__init__.py') -PathType Leaf) {
            $found += $cand
        }
    }
    return $found
}

$pluginDir = if (-not [string]::IsNullOrWhiteSpace($env:DISCRATCHER_PLUGIN_DIR)) { $env:DISCRATCHER_PLUGIN_DIR } else { $PSScriptRoot }
$blenderExe = Resolve-BlenderExe
$minorVer = Get-BlenderMinorVersion $blenderExe

switch ($Action) {
    'status' {
        $installed = Find-InstalledAddonDirs $minorVer
        $addonOk = $installed.Count -gt 0
        $detail = if (-not $blenderExe) {
            'Blender executable not found. Select blender.exe manually.'
        } elseif ($addonOk) {
            "Blender $minorVer detected; add-on installed."
        } else {
            "Blender $minorVer detected; add-on not installed yet."
        }
        $detailZh = if (-not $blenderExe) {
            '未检测到 Blender，请手动指定 blender.exe 路径。'
        } elseif ($addonOk) {
            "已检测到 Blender $minorVer，插件已部署就绪。"
        } else {
            "已检测到 Blender $minorVer，尚未安装 Blender 插件。"
        }
        Emit-Json @{
            ok = $true
            hostDetected = [bool]$blenderExe
            hostPath = $blenderExe
            addonInstalled = $addonOk
            detail = $detail
            detailZh = $detailZh
        }
    }

    'install' {
        if (-not $blenderExe) {
            Fail-Json 'Blender executable not found. Select blender.exe first.'
        }
        if (-not $minorVer) {
            Fail-Json 'Could not determine Blender version.'
        }
        $srcDir = Join-Path $pluginDir 'discratcher_bridge'
        if (-not (Test-Path -LiteralPath (Join-Path $srcDir '__init__.py') -PathType Leaf)) {
            Fail-Json "Plugin source missing: $srcDir"
        }
        $targetDir = Join-Path (Get-BlenderAppDataBase) "$minorVer\scripts\addons\discratcher_bridge"
        New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
        Copy-Item -Force (Join-Path $srcDir '__init__.py') (Join-Path $targetDir '__init__.py')
        Copy-Item -Force (Join-Path $srcDir 'headless_export.py') (Join-Path $targetDir 'headless_export.py')
        $licenseSrc = Join-Path $pluginDir 'LICENSE'
        if (Test-Path -LiteralPath $licenseSrc -PathType Leaf) {
            Copy-Item -Force $licenseSrc (Join-Path $targetDir 'LICENSE')
        }

        $pyExpr = "import bpy; bpy.ops.preferences.addon_enable(module='discratcher_bridge'); bpy.ops.wm.save_userpref()"
        $null = & $blenderExe -b --factory-startup --python-expr $pyExpr *>&1

        Emit-Json @{
            ok = $true
            hostDetected = $true
            hostPath = $blenderExe
            addonInstalled = $true
            detail = "Installed and enabled Discratcher Bridge in Blender $minorVer."
            detailZh = "已安装并启用 Blender $minorVer 的 Discratcher Bridge 插件。"
        }
    }

    'uninstall' {
        if ($blenderExe) {
            try {
                $pyExpr = "import bpy; bpy.ops.preferences.addon_disable(module='discratcher_bridge'); bpy.ops.wm.save_userpref()"
                $null = & $blenderExe -b --factory-startup --python-expr $pyExpr *>&1
            } catch {}
        }
        $base = Get-BlenderAppDataBase
        if (Test-Path -LiteralPath $base -PathType Container) {
            Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                $dir = Join-Path $_.FullName 'scripts\addons\discratcher_bridge'
                if (Test-Path -LiteralPath $dir) {
                    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
        Emit-Json @{
            ok = $true
            hostDetected = [bool]$blenderExe
            hostPath = $blenderExe
            addonInstalled = $false
            detail = 'Removed Discratcher Bridge from Blender add-ons.'
            detailZh = '已移除 Blender 中的 Discratcher Bridge 插件。'
        }
    }

    'launch' {
        if (-not $blenderExe) {
            Fail-Json 'Blender executable not found.'
        }
        Start-Process -FilePath $blenderExe | Out-Null
        Emit-Json @{ ok = $true }
    }

    'import-file' {
        if (-not $blenderExe) {
            Fail-Json 'Blender executable not found. Configure blender.exe before importing .blend files.'
        }
        $inputFile = $env:DISCRATCHER_INPUT_FILE
        if ([string]::IsNullOrWhiteSpace($inputFile) -or -not (Test-Path -LiteralPath $inputFile -PathType Leaf)) {
            Fail-Json "Input .blend file not found: $inputFile"
        }

        $opts = @{}
        if (-not [string]::IsNullOrWhiteSpace($env:DISCRATCHER_IMPORT_OPTIONS_JSON)) {
            try {
                $parsedOpts = $env:DISCRATCHER_IMPORT_OPTIONS_JSON | ConvertFrom-Json
                if ($parsedOpts) {
                    foreach ($prop in $parsedOpts.PSObject.Properties) { $opts[$prop.Name] = $prop.Value }
                }
            } catch {}
        }

        $kind = if ($opts['kind']) { [string]$opts['kind'] } else { 'model' }
        $frames = if ($opts['frames']) { [int]$opts['frames'] } else { 16 }
        $size = if ($opts['size']) { [int]$opts['size'] } else { 512 }
        $tilt = if ($opts['tilt']) { [double]$opts['tilt'] } else { 8.0 }
        $scope = if ($opts['scope']) { [string]$opts['scope'] } else { 'VISIBLE' }

        $cacheBase = if (-not [string]::IsNullOrWhiteSpace($env:DISCRATCHER_CACHE_DIR)) { $env:DISCRATCHER_CACHE_DIR } else { [IO.Path]::GetTempPath() }
        $stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
        $outDir = Join-Path $cacheBase "blend_import_${PID}_$stamp"
        New-Item -ItemType Directory -Force -Path $outDir | Out-Null

        $scriptPath = Join-Path $pluginDir 'discratcher_bridge\headless_export.py'
        if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
            Fail-Json "Missing headless_export.py at: $scriptPath"
        }

        $raw = & $blenderExe -b $inputFile --python $scriptPath -- --kind $kind --out $outDir --frames $frames --size $size --tilt $tilt --scope $scope 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) {
            Fail-Json "Blender headless export failed (exit $LASTEXITCODE): $raw"
        }

        $match = [regex]::Match($raw, 'DISCRATCHER_RESULT_JSON:(\{.*\})')
        if (-not $match.Success) {
            Fail-Json "Headless export did not emit DISCRATCHER_RESULT_JSON. Output: $raw"
        }

        $resultObj = $match.Groups[1].Value | ConvertFrom-Json
        $importPayload = @{}
        foreach ($prop in $resultObj.PSObject.Properties) {
            $importPayload[$prop.Name] = $prop.Value
        }
        $importPayload['focusWindow'] = $true

        Emit-Json @{
            ok = $true
            import = $importPayload
        }
    }
}
