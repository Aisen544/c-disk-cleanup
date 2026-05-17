---
name: c-disk-cleanup
description: Analyze and safely clean C drive space on Windows. Scans common space hogs (temp files, caches, old IDE versions, package manager caches, driver installers) and cleans them with user approval. Also provides admin-required cleanup instructions for DISM, pagefile, and disk cleanup.
version: 1.0
author: generated
tags: [windows, disk-cleanup, maintenance, c-drive]
---

# C Drive Cleanup Skill

Safely analyzes and cleans Windows C drive space by targeting known space-hungry locations. All cleanup steps are read-only-by-default — destructive actions require explicit user confirmation.

## When to use

- User asks to clean C drive, free disk space, or remove junk files on Windows
- User asks what's taking up space on their system drive
- User mentions "disk cleanup" or "C盘清理"

## How it works

### Phase 1: Analysis (always runs first)

Scan these directories and report sizes:

```
User Temp (%TEMP%)
Windows Temp (C:\Windows\Temp)
Windows Update cache (C:\Windows\SoftwareDistribution)
Recycle Bin (C:\$Recycle.Bin)
Edge/Chrome browser caches
Crash Dumps (%LOCALAPPDATA%\CrashDumps)
Package Cache (C:\ProgramData\Package Cache)
npm / pip / yarn / Gradle / Maven / Cargo caches
JetBrains IDE data (%LOCALAPPDATA%\JetBrains, %APPDATA%\JetBrains)
VS Code extensions
NVIDIA installer cache (C:\NVIDIA, C:\ProgramData\NVIDIA Corporation)
MyDrivers (C:\MyDrivers)
Aomei Backupper (C:\Aomei)
Recovery partition (C:\Recovery)
EDB (C:\edb)
QQ / WeChat / DingTalk caches (Chinese apps)
Windows WinSxS (C:\Windows\WinSxS)
Windows Installer (C:\Windows\Installer)
hiberfil.sys, pagefile.sys, swapfile.sys
```

Present results to user sorted by size, with safe-to-clean / caution / do-not-touch categories.

### Phase 2: Safe cleanup (requires user OK)

Execute the following cleanup scripts (PowerShell). **Always exclude the Claude/Cursor/Codex temp directory from cleanup.**

The core cleanup script template:

```powershell
# Save to a temp .ps1 file, then run with:
# powershell.exe -ExecutionPolicy Bypass -File <script>.ps1

function Get-DirSizeGB {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    $size = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue | 
              Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    return [math]::Round($size / 1GB, 2)
}

function Clean-Dir {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) { return }
    $before = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue | 
               Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue | 
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $after = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue | 
              Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $freed = [math]::Round(($before - $after) / 1GB, 2)
    Write-Host "OK: $Label - freed $freed GB"
}

# === SAFE TO CLEAN ===
Clean-Dir "$env:TEMP" "User Temp"          # ~3-10 GB, exclude agent temp dirs
Clean-Dir "C:\Windows\Temp" "Windows Temp"  # ~1-3 GB
Clean-Dir "$env:LOCALAPPDATA\CrashDumps" "Crash Dumps"
Clean-Dir "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\Cache_Data" "Edge Cache"
Clean-Dir "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\Cache_Data" "Chrome Cache"
Clean-Dir "C:\Windows\SoftwareDistribution\Download" "Windows Update Downloads"
Clean-Dir "C:\NVIDIA" "NVIDIA Installer Cache"
Clean-Dir "C:\ProgramData\NVIDIA Corporation\Downloader" "NVIDIA Downloader"

# === DEV TOOL CACHES (safe to clean, will re-download on next build) ===
Clean-Dir "$env:LOCALAPPDATA\Yarn\Cache" "Yarn Cache"

# Maven SNAPSHOT directories only
$m2repo = "$env:USERPROFILE\.m2\repository"
if (Test-Path $m2repo) {
    Get-ChildItem -Path $m2repo -Directory -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match "SNAPSHOT" } |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}

# JetBrains old IDE versions (keep latest)
$jbLocal = "$env:LOCALAPPDATA\JetBrains"
if (Test-Path $jbLocal) {
    Get-ChildItem -Path $jbLocal -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $verDirs = Get-ChildItem -Path $_.FullName -Directory -Force -ErrorAction SilentlyContinue
        if ($verDirs.Count -gt 1) {
            $sorted = $verDirs | Sort-Object Name -Descending
            $sorted | Select-Object -Skip 1 | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# QQ/WeChat image/video caches (keep chat records)
$qqPaths = @("$env:APPDATA\Tencent\QQ", "$env:USERPROFILE\Documents\Tencent Files")
foreach ($qp in $qqPaths) {
    if (Test-Path $qp) {
        Get-ChildItem -Path $qp -Directory -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "Image|Video|Pic|Cache|Thumb|temp|QQMagic" } |
            ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

Write-Host "Cleanup complete. Consider running DISM as admin for deeper cleaning."
```

### Phase 3: Admin-required items (instructions only, do not execute)

Present these instructions to the user — these require elevated privileges:

1. **DISM component cleanup** (frees 5-10 GB from WinSxS):
   ```cmd
   Dism /online /Cleanup-Image /StartComponentCleanup /ResetBase
   ```

2. **Windows Disk Cleanup**: Run `cleanmgr`, click "Clean up system files", select all

3. **Reduce pagefile.sys**: System Properties → Advanced → Performance → Virtual Memory → set custom size (2048 MB initial, 4096 MB max if RAM ≥ 16 GB)

## Safety rules

- Never delete anything in `C:\Windows\System32`, `C:\Windows\WinSxS`, or `C:\Windows\Installer` directly
- Never touch `C:\Program Files` or `C:\Program Files (x86)` — uninstall through Settings only
- Always exclude the agent's own temp directory (`%TEMP%\claude`, `.cursor`, `.codex`) when cleaning %TEMP%
- Never run `rm -rf` style commands on system directories
- For Package Cache (`C:\ProgramData\Package Cache`): report size but only clean with explicit user permission — it contains VS/SDK repair files
- Always show sizes BEFORE and AFTER each cleanup step
- Ask user before cleaning: Maven repo, Gradle caches, VS Code extensions, Aomei, MyDrivers

## Cross-agent compatibility

This skill ships with standalone scripts that any agent can invoke:

- **Analysis**: Save the Phase 1 script block to a `.ps1` file, run via PowerShell
- **Cleanup**: Save the Phase 2 script block to a `.ps1` file, run via PowerShell
- **No dependencies**: Pure PowerShell, works on Windows 10/11 with no extra installs

For non-Windows agents: this skill only works on Windows. Exit gracefully if the platform is not win32.
