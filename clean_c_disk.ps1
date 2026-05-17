# C Drive Cleanup - Safe items only (no admin required)
# Usage: powershell -ExecutionPolicy Bypass -File clean_c_disk.ps1
# Run analyze_c_disk.ps1 first to see what will be cleaned

$ErrorActionPreference = "Continue"
$totalFreed = 0
$startFree = (Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace

function Clean-Dir {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) {
        Write-Host "SKIP: $Label (not found)"
        return
    }
    $before = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
               Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    if ($before -eq 0) {
        Write-Host "SKIP: $Label (empty)"
        return
    }
    Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $after = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
              Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $freed = [math]::Round(($before - $after) / 1GB, 2)
    $script:totalFreed += $freed
    Write-Host "OK: $Label [freed $freed GB]"
}

Write-Host "============================================"
Write-Host " C Drive Safe Cleanup"
Write-Host "============================================"
Write-Host ""

# --- PHASE 1: System temp files (safest, largest gain) ---
Write-Host ">>> Phase 1: System Temp Files <<<"
$userTemp = [System.IO.Path]::GetTempPath()
Write-Host "Cleaning User Temp: $userTemp"
# Exclude agent temp directories
$excludePatterns = @("*claude*", "*.cursor*", "*codex*")
Get-ChildItem -Path $userTemp -Force -ErrorAction SilentlyContinue |
    Where-Object { $exclude = $false; foreach ($p in $excludePatterns) { if ($_.Name -like $p) { $exclude = $true } }; -not $exclude } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
$afterUserTemp = (Get-ChildItem -Path $userTemp -Recurse -Force -ErrorAction SilentlyContinue |
                  Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
Write-Host "OK: User Temp (agent dirs preserved)"
Clean-Dir "C:\Windows\Temp" "Windows Temp"
Write-Host ""

# --- PHASE 2: System junk ---
Write-Host ">>> Phase 2: System Junk <<<"
Clean-Dir "$env:LOCALAPPDATA\CrashDumps" "Crash Dumps"
Clean-Dir "C:\Windows\SoftwareDistribution\Download" "Windows Update Downloads"
Clean-Dir "C:\ProgramData\Microsoft\Windows\WER" "Windows Error Reports"
Write-Host ""

# --- PHASE 3: Browser caches ---
Write-Host ">>> Phase 3: Browser Caches <<<"
Clean-Dir "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\Cache_Data" "Edge Cache"
Clean-Dir "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\Cache_Data" "Chrome Cache"
Write-Host ""

# --- PHASE 4: Hardware vendor caches ---
Write-Host ">>> Phase 4: Driver/GPU Caches <<<"
Clean-Dir "C:\NVIDIA" "NVIDIA Installer Cache"
Clean-Dir "C:\ProgramData\NVIDIA Corporation\Downloader" "NVIDIA Download Cache"
Write-Host ""

# --- PHASE 5: Dev tool caches ---
Write-Host ">>> Phase 5: Dev Tool Caches <<<"
Clean-Dir "$env:LOCALAPPDATA\Yarn\Cache" "Yarn Cache"

# Maven: only clean SNAPSHOT directories
$m2repo = "$env:USERPROFILE\.m2\repository"
if (Test-Path $m2repo) {
    $m2before = (Get-ChildItem -Path $m2repo -Recurse -Force -ErrorAction SilentlyContinue |
                 Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    Get-ChildItem -Path $m2repo -Directory -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match "SNAPSHOT" } |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $m2after = (Get-ChildItem -Path $m2repo -Recurse -Force -ErrorAction SilentlyContinue |
                Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $m2freed = [math]::Round(($m2before - $m2after) / 1GB, 2)
    $totalFreed += $m2freed
    Write-Host "OK: Maven SNAPSHOTs [freed $m2freed GB]"
}

# JetBrains: keep only latest IDE version per product
$jbLocal = "$env:LOCALAPPDATA\JetBrains"
if (Test-Path $jbLocal) {
    $jbBefore = (Get-ChildItem -Path $jbLocal -Recurse -Force -ErrorAction SilentlyContinue |
                 Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    Get-ChildItem -Path $jbLocal -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $verDirs = Get-ChildItem -Path $_.FullName -Directory -Force -ErrorAction SilentlyContinue
        if ($verDirs.Count -gt 1) {
            $sorted = $verDirs | Sort-Object Name -Descending
            $sorted | Select-Object -Skip 1 | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    $jbAfter = (Get-ChildItem -Path $jbLocal -Recurse -Force -ErrorAction SilentlyContinue |
                Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $jbFreed = [math]::Round(($jbBefore - $jbAfter) / 1GB, 2)
    $totalFreed += $jbFreed
    Write-Host "OK: JetBrains old versions [freed $jbFreed GB]"
}

# Gradle: clean caches (transforms, journals, downloaded jars)
$gradleCache = "$env:USERPROFILE\.gradle\caches"
if (Test-Path $gradleCache) {
    $gBefore = (Get-ChildItem -Path $gradleCache -Recurse -Force -ErrorAction SilentlyContinue |
                Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    Remove-Item "$gradleCache\transforms-*" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "$gradleCache\journal-*" -Recurse -Force -ErrorAction SilentlyContinue
    $gAfter = (Get-ChildItem -Path $gradleCache -Recurse -Force -ErrorAction SilentlyContinue |
               Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $gFreed = [math]::Round(($gBefore - $gAfter) / 1GB, 2)
    $totalFreed += $gFreed
    Write-Host "OK: Gradle caches [freed $gFreed GB]"
}
Write-Host ""

# --- PHASE 6: QQ/WeChat media caches (preserve chat history) ---
Write-Host ">>> Phase 6: IM App Media Caches <<<"
$imPaths = @(
    @{Path="$env:APPDATA\Tencent\QQ"; Name="QQ (Roaming)"},
    @{Path="$env:USERPROFILE\Documents\Tencent Files"; Name="QQ (Documents)"},
    @{Path="$env:USERPROFILE\Documents\WeChat Files"; Name="WeChat Files"},
    @{Path="$env:APPDATA\Tencent\WeChat"; Name="WeChat (Roaming)"}
)
foreach ($im in $imPaths) {
    if (Test-Path $im.Path) {
        $imBefore = (Get-ChildItem -Path $im.Path -Recurse -Force -ErrorAction SilentlyContinue |
                     Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        Get-ChildItem -Path $im.Path -Directory -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "Image|Video|Pic|Cache|Thumb|temp|QQMagic|avatar|emoji|sticker" } |
            ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        $imAfter = (Get-ChildItem -Path $im.Path -Recurse -Force -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        $imFreed = [math]::Round(($imBefore - $imAfter) / 1GB, 2)
        $totalFreed += $imFreed
        Write-Host "OK: $($im.Name) images/caches [freed $imFreed GB]"
    }
}
Write-Host ""

# --- PHASE 7: Optional large items (ask user first via analyze script) ---
Write-Host ">>> Phase 7: Reports (items not auto-cleaned) <<<"
Write-Host "The following are NOT auto-cleaned. Use analyze_c_disk.ps1 to see sizes,"
Write-Host "then run clean_c_disk_aggressive.ps1 if you want to clean them:"
Write-Host "  - MyDrivers (driver installers)"
Write-Host "  - Maven repo (.m2/repository - full)"
Write-Host "  - Aomei Backupper"
Write-Host "  - Package Cache"
Write-Host "  - VS Code / extensions"
Write-Host ""

# --- Final report ---
$endFree = (Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace
$totalFreedActual = [math]::Round(($endFree - $startFree) / 1GB, 2)
Write-Host "============================================"
Write-Host " Cleanup Complete"
Write-Host " Script-reported freed: $totalFreed GB"
Write-Host " Actual free space gain: $totalFreedActual GB"
Write-Host "============================================"
