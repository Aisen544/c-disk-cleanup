# C Drive Aggressive Cleanup - items that need user confirmation
# WARNING: These items may cause you to re-download packages or lose convenience files
# Usage: powershell -ExecutionPolicy Bypass -File clean_c_disk_aggressive.ps1

$totalFreed = 0
$startFree = (Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace

function Clean-Dir {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) {
        Write-Host "SKIP: $Label"
        return
    }
    $before = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
               Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    if ($before -eq 0) { Write-Host "SKIP: $Label (empty)"; return }
    Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $after = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
              Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $freed = [math]::Round(($before - $after) / 1GB, 2)
    $script:totalFreed += $freed
    Write-Host "OK: $Label [freed $freed GB]"
}

Write-Host "============================================"
Write-Host " C Drive AGGRESSIVE Cleanup"
Write-Host " WARNING: Items below may need re-download"
Write-Host "============================================"
Write-Host ""
Write-Host "Press Ctrl+C within 5 seconds to cancel..."
Start-Sleep -Seconds 5

Write-Host ""
Write-Host ">>> Cleaning <<<"

# MyDrivers - driver package backups
Clean-Dir "C:\MyDrivers" "MyDrivers"

# Maven - full repository
Clean-Dir "$env:USERPROFILE\.m2\repository" "Maven Repository"

# Aomei Backupper
Clean-Dir "C:\Aomei" "Aomei Backupper"

# EDB (Windows Search index - will rebuild)
Clean-Dir "C:\edb" "EDB (Search Index)"

# Package Cache - select older versions (keep latest 3)
$pkgCache = "C:\ProgramData\Package Cache"
if (Test-Path $pkgCache) {
    $pkgs = Get-ChildItem -Path $pkgCache -Directory -Force -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending
    if ($pkgs.Count -gt 3) {
        $toRemove = $pkgs | Select-Object -Skip 3
        $pkgBefore = (Get-ChildItem -Path $pkgCache -Recurse -Force -ErrorAction SilentlyContinue |
                      Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        $toRemove | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $pkgAfter = (Get-ChildItem -Path $pkgCache -Recurse -Force -ErrorAction SilentlyContinue |
                     Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        $pkgFreed = [math]::Round(($pkgBefore - $pkgAfter) / 1GB, 2)
        $totalFreed += $pkgFreed
        Write-Host "OK: Package Cache (kept 3 latest) [freed $pkgFreed GB]"
    }
}

# Recovery partition
Clean-Dir "C:\Recovery" "Recovery Partition"

# PerfLogs
Clean-Dir "C:\PerfLogs" "Performance Logs"

Write-Host ""
$endFree = (Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace
$totalFreedActual = [math]::Round(($endFree - $startFree) / 1GB, 2)
Write-Host "============================================"
Write-Host " Aggressive Cleanup Complete"
Write-Host " Script-reported freed: $totalFreed GB"
Write-Host " Actual free space gain: $totalFreedActual GB"
Write-Host "============================================"
