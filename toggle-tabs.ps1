# Toggle Zen Browser between native Vertical Tabs (default) and Safari-style Horizontal Tabs.
# Usage: .\toggle-tabs.ps1            (toggles current value)
#        .\toggle-tabs.ps1 -Mode horizontal
#        .\toggle-tabs.ps1 -Mode vertical
param(
    [ValidateSet("toggle", "horizontal", "vertical")]
    [string]$Mode = "toggle"
)

$ErrorActionPreference = "Stop"

$zenRoot = Join-Path $env:APPDATA "zen"
$profilesIni = Join-Path $zenRoot "profiles.ini"
if (-not (Test-Path $profilesIni)) {
    Write-Error "Zen Browser profile not found at $profilesIni"
    exit 1
}

# Prefer [Install*] Default= (Zen's active install profile), then Profile Default=1, then first Path=.
$iniLines = Get-Content $profilesIni
$relPath = $null
$inInstall = $false
foreach ($line in $iniLines) {
    if ($line -match '^\[Install') { $inInstall = $true }
    elseif ($line -match '^\[') { $inInstall = $false }
    elseif ($inInstall -and $line -match '^Default=(.+)$') {
        $relPath = $matches[1].Trim()
        break
    }
}
if (-not $relPath) {
    $currentPath = $null
    foreach ($line in $iniLines) {
        if ($line -match '^\[Profile') { $currentPath = $null }
        elseif ($line -match '^Path=(.+)$') {
            $currentPath = $matches[1].Trim()
            if (-not $relPath) { $relPath = $currentPath }
        }
        elseif ($line -match '^Default=1$' -and $currentPath) {
            $relPath = $currentPath
            break
        }
    }
}

if (-not $relPath) {
    Write-Error "Could not locate Zen profile directory in profiles.ini"
    exit 1
}

$profileDir = Join-Path $zenRoot ($relPath -replace '/', '\')
$prefsPath = Join-Path $profileDir "prefs.js"
if (-not (Test-Path $prefsPath)) {
    Write-Error "prefs.js not found at $prefsPath"
    exit 1
}

# Read current value from prefs.js
$content = Get-Content $prefsPath -Raw -Encoding UTF8
$prefKey = "uc.safari.horizontal-tabs"
$pattern = "user_pref\(`"$([regex]::Escape($prefKey))`",\s*(true|false)\);"
$current = $false
if ($content -match $pattern) {
    $current = ($matches[1] -eq "true")
}

$target = switch ($Mode) {
    "horizontal" { $true }
    "vertical"   { $false }
    default      { -not $current }
}

$zenRunning = Get-Process -Name "zen" -ErrorAction SilentlyContinue
if ($zenRunning) {
    Write-Host "Closing Zen Browser so prefs.js can be updated cleanly..."
    $zenRunning | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    Start-Sleep -Seconds 2
    Get-Process -Name "zen" -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    # Re-read prefs.js after Zen flushes it on exit.
    $content = Get-Content $prefsPath -Raw -Encoding UTF8
}

$newLine = "user_pref(`"$prefKey`", $($target.ToString().ToLowerInvariant()));"
if ($content -match $pattern) {
    $updated = [regex]::Replace($content, $pattern, $newLine)
} else {
    $sep = if ($content.EndsWith("`n")) { "" } else { "`r`n" }
    $updated = "$content$sep$newLine`r`n"
}

[System.IO.File]::WriteAllText($prefsPath, $updated, [System.Text.UTF8Encoding]::new($false))
$label = if ($target) { "HORIZONTAL (Safari style)" } else { "VERTICAL (Zen native)" }
Write-Host "Updated $prefKey = $($target.ToString().ToLowerInvariant()) -> $label"

if ($zenRunning) {
    $exe = @(
        "C:\Program Files\Zen Browser\zen.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Zen Browser\zen.exe")
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($exe) {
        Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "`"$exe`"" } | Out-Null
        Write-Host "Relaunched Zen Browser."
    }
}
