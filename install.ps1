# Install, clean-install, or uninstall macOS 27 Golden Gate Safari theme for Zen Browser.
# Usage: .\install.ps1
#        .\install.ps1 -Clean
#        .\install.ps1 -Uninstall
param(
    [switch]$Uninstall,
    [switch]$Clean
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

$zenRoot = Join-Path $env:APPDATA "zen"
$profilesIni = Join-Path $zenRoot "profiles.ini"
if (-not (Test-Path $profilesIni)) {
    Write-Error "Zen Browser profile not found at $profilesIni. Launch Zen once first."
    exit 1
}

# Prefer [Install*] Default= (active install profile), then Profile Default=1, then first Path=.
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
    Write-Error "Could not locate Zen profile directory in $profilesIni"
    exit 1
}

$profileDir = Join-Path $zenRoot ($relPath -replace '/', '\')
$chromeDir = Join-Path $profileDir "chrome"
$prefsPath = Join-Path $profileDir "prefs.js"
if (-not (Test-Path $prefsPath)) {
    Write-Error "prefs.js not found at $prefsPath"
    exit 1
}

# Close Zen gracefully so prefs.js changes persist cleanly
$wasRunning = $false
$procs = Get-Process -Name "zen" -ErrorAction SilentlyContinue
if ($procs) {
    $wasRunning = $true
    Write-Host "Closing Zen Browser gracefully..."
    $procs | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    for ($i = 0; $i -lt 12; $i++) {
        Start-Sleep -Milliseconds 500
        if (-not (Get-Process -Name "zen" -ErrorAction SilentlyContinue)) { break }
    }
    $still = Get-Process -Name "zen" -ErrorAction SilentlyContinue
    if ($still) {
        $still | Stop-Process -Force
        Start-Sleep -Milliseconds 800
    }
}

function Set-JsPref([string]$text, [string]$key, [string]$rawValue) {
    $pat = "user_pref\(`"$([regex]::Escape($key))`",\s*[^;]+\);"
    $newLine = "user_pref(`"$key`", $rawValue);"
    if ($text -match $pat) {
        return [regex]::Replace($text, $pat, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $newLine })
    }
    if (-not $text.EndsWith("`n")) { $text += "`r`n" }
    return "$text$newLine`r`n"
}

$content = Get-Content $prefsPath -Raw -Encoding UTF8

if ($Uninstall) {
    foreach ($file in @("userChrome.css", "userContent.css")) {
        $dst = Join-Path $chromeDir $file
        $bak = "$dst.bak-pre-safari"
        if (Test-Path $bak) {
            Move-Item $bak $dst -Force
            Write-Host "Restored backup: $dst"
        } elseif (Test-Path $dst) {
            Remove-Item $dst -Force
            Write-Host "Removed: $dst"
        }
    }
    $content = Set-JsPref $content "zen.view.use-single-toolbar" "true"
    $content = Set-JsPref $content "zen.urlbar.behavior" '"floating-on-type"'
    $content = Set-JsPref $content "zen.urlbar.replace-newtab" "true"
    $content = Set-JsPref $content "uc.safari.horizontal-tabs" "false"
    [System.IO.File]::WriteAllText($prefsPath, $content, [System.Text.UTF8Encoding]::new($false))
    Write-Host "Uninstalled Zen Safari Golden Gate theme from $profileDir"
} else {
    New-Item -ItemType Directory -Path $chromeDir -Force | Out-Null
    if ($Clean) {
        $oldFiles = @(
            (Join-Path $profileDir "user.js"),
            (Join-Path $chromeDir "userChrome.css"),
            (Join-Path $chromeDir "userContent.css"),
            (Join-Path $chromeDir "userChrome.css.bak-pre-safari"),
            (Join-Path $chromeDir "userContent.css.bak-pre-safari")
        )
        foreach ($oldPath in $oldFiles) {
            if (Test-Path $oldPath) {
                Remove-Item $oldPath -Force
                Write-Host "Removed old custom file: $oldPath"
            }
        }
    }

    foreach ($file in @("userChrome.css", "userContent.css")) {
        $src = Join-Path $scriptDir $file
        $dst = Join-Path $chromeDir $file
        $bak = "$dst.bak-pre-safari"
        if ((Test-Path $dst) -and -not (Test-Path $bak)) {
            Copy-Item $dst $bak -Force
        }
        Copy-Item $src $dst -Force
        Write-Host "Installed: $dst"
    }

    $content = Set-JsPref $content "toolkit.legacyUserProfileCustomizations.stylesheets" "true"
    $content = Set-JsPref $content "browser.tabs.inTitlebar" "1"
    $content = Set-JsPref $content "zen.view.experimental-no-window-controls" "false"
    $content = Set-JsPref $content "zen.view.use-single-toolbar" "false"
    $content = Set-JsPref $content "zen.urlbar.behavior" '"normal"'
    $content = Set-JsPref $content "zen.urlbar.replace-newtab" "false"
    if ($Clean -or ($content -notmatch 'user_pref\("uc\.safari\.horizontal-tabs",')) {
        $content = Set-JsPref $content "uc.safari.horizontal-tabs" "false"
    }
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.showSearch" "false"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.feeds.topsites" "true"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.topSitesRows" "2"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.feeds.section.highlights" "true"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.feeds.section.topstories" "false"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.showSponsored" "false"
    $content = Set-JsPref $content "browser.newtabpage.activity-stream.showSponsoredTopSites" "false"

    # Move sidebar toggle button to the left of nav-bar so macOS/WacOS traffic lights do not overlap it
    $uiPat = 'user_pref\("browser\.uiCustomization\.state",\s*"((?:\\.|[^"\\])*)"\);'
    $uiMatch = [regex]::Match($content, $uiPat)
    if ($uiMatch.Success) {
        $uiObj = [regex]::Unescape($uiMatch.Groups[1].Value) | ConvertFrom-Json
        if ($uiObj.placements) {
            $sidebarTop = @($uiObj.placements.'zen-sidebar-top-buttons' | Where-Object { $_ -ne 'zen-toggle-compact-mode' })
            $navBar = @('zen-toggle-compact-mode') + @($uiObj.placements.'nav-bar' | Where-Object { $_ -ne 'zen-toggle-compact-mode' })
            $uiObj.placements.'zen-sidebar-top-buttons' = $sidebarTop
            $uiObj.placements.'nav-bar' = $navBar
            $jsEscaped = ($uiObj | ConvertTo-Json -Depth 10 -Compress).Replace('\', '\\').Replace('"', '\"')
            $content = Set-JsPref $content "browser.uiCustomization.state" "`"$jsEscaped`""
        }
    }

    [System.IO.File]::WriteAllText($prefsPath, $content, [System.Text.UTF8Encoding]::new($false))
    Write-Host "Installed Zen Safari Golden Gate theme into $profileDir"
}

if ($wasRunning) {
    $exe = @(
        "C:\Program Files\Zen Browser\zen.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Zen Browser\zen.exe")
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($exe) {
        Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "`"$exe`"" } | Out-Null
        Write-Host "Relaunched Zen Browser."
    }
}
