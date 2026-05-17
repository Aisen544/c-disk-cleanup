# C Drive Analyzer - Safe, read-only scan
# Usage: powershell -ExecutionPolicy Bypass -File analyze_c_disk.ps1
# Output: sizes of common space-consuming directories on C drive

function Get-DirSizeGB {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path $Path)) {
        Write-Host ("{0,8} GB  {1} (not found)" -f 0, $Label)
        return 0
    }
    $size = (Get-ChildItem -Path $Path -Recurse -Force -ErrorAction SilentlyContinue |
             Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
    $sizeGB = [math]::Round($size / 1GB, 2)
    Write-Host ("{0,8} GB  {1}" -f $sizeGB, $Label)
    return $sizeGB
}

Write-Host "============================================"
Write-Host " C Drive Space Analyzer"
Write-Host "============================================"

$disk = Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'"
$freeGB = [math]::Round($disk.FreeSpace / 1GB, 2)
$totalGB = [math]::Round($disk.Size / 1GB, 2)
Write-Host ""
Write-Host "Total: $totalGB GB | Free: $freeGB GB | Used: $([math]::Round($totalGB-$freeGB,2)) GB"
Write-Host ""

Write-Host "--- System Temp ---"
Get-DirSizeGB "$env:TEMP" "User Temp (%TEMP%)"
Get-DirSizeGB "C:\Windows\Temp" "Windows Temp"
Get-DirSizeGB "C:\Windows\Prefetch" "Windows Prefetch"

Write-Host ""
Write-Host "--- Windows System ---"
Get-DirSizeGB "C:\Windows\SoftwareDistribution" "Windows Update Cache"
Get-DirSizeGB "C:\Windows\Installer" "Windows Installer"
Get-DirSizeGB "C:\Windows\WinSxS" "Windows WinSxS (component store)"
Get-DirSizeGB "C:\Windows\assembly" "Windows Assembly"

Write-Host ""
Write-Host "--- Browsers ---"
Get-DirSizeGB "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\Cache_Data" "Edge Cache"
Get-DirSizeGB "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\Cache_Data" "Chrome Cache"

Write-Host ""
Write-Host "--- Crash & Error Reports ---"
Get-DirSizeGB "$env:LOCALAPPDATA\CrashDumps" "Crash Dumps"
Get-DirSizeGB "$env:LOCALAPPDATA\Microsoft\Windows\WER" "Windows Error Reports"

Write-Host ""
Write-Host "--- Package & Dev Caches ---"
Get-DirSizeGB "C:\ProgramData\Package Cache" "Package Cache (VS/SDK installers)"
Get-DirSizeGB "$env:LOCALAPPDATA\npm-cache" "npm cache"
Get-DirSizeGB "$env:LOCALAPPDATA\pip\cache" "pip cache"
Get-DirSizeGB "$env:LOCALAPPDATA\Yarn\Cache" "Yarn cache"
Get-DirSizeGB "$env:USERPROFILE\.gradle\caches" "Gradle caches"
Get-DirSizeGB "$env:USERPROFILE\.m2\repository" "Maven repository"
Get-DirSizeGB "$env:USERPROFILE\.cargo\registry" "Cargo registry"
Get-DirSizeGB "$env:USERPROFILE\.nuget\packages" "NuGet packages"

Write-Host ""
Write-Host "--- IDE & Editor Data ---"
Get-DirSizeGB "$env:LOCALAPPDATA\JetBrains" "JetBrains IDE (Local)"
Get-DirSizeGB "$env:APPDATA\JetBrains" "JetBrains IDE (Roaming)"
Get-DirSizeGB "$env:USERPROFILE\.vscode" "VS Code (full)"
Get-DirSizeGB "$env:LOCALAPPDATA\Microsoft\VisualStudio" "Visual Studio Cache"

Write-Host ""
Write-Host "--- Driver & Utility ---"
Get-DirSizeGB "C:\NVIDIA" "NVIDIA Installer"
Get-DirSizeGB "C:\ProgramData\NVIDIA Corporation" "NVIDIA ProgramData"
Get-DirSizeGB "C:\MyDrivers" "MyDrivers (driver backup)"
Get-DirSizeGB "C:\Aomei" "Aomei Backupper"

Write-Host ""
Write-Host "--- Chinese Apps ---"
Get-DirSizeGB "$env:USERPROFILE\Documents\WeChat Files" "WeChat Files"
Get-DirSizeGB "$env:APPDATA\Tencent\WeChat" "WeChat (Roaming)"
Get-DirSizeGB "$env:APPDATA\Tencent\QQ" "QQ Data"
Get-DirSizeGB "$env:APPDATA\DingTalk" "DingTalk"

Write-Host ""
Write-Host "--- User Folders ---"
Get-DirSizeGB "$env:USERPROFILE\Downloads" "Downloads"
Get-DirSizeGB "$env:USERPROFILE\Desktop" "Desktop"
Get-DirSizeGB "$env:USERPROFILE\Documents" "Documents"

Write-Host ""
Write-Host "--- Other ---"
Get-DirSizeGB "C:\Recovery" "Recovery Partition"
Get-DirSizeGB "C:\edb" "EDB (Windows Search DB)"
Get-DirSizeGB "C:\PerfLogs" "Performance Logs"
Get-DirSizeGB "C:\inetpub" "IIS (inetpub)"

Write-Host ""
Write-Host "--- System Files ---"
$hiber = Get-Item "C:\hiberfil.sys" -Force -ErrorAction SilentlyContinue
if ($hiber) { Write-Host ("{0,8} GB  hiberfil.sys (hibernation)" -f [math]::Round($hiber.Length/1GB, 2)) }
$page = Get-Item "C:\pagefile.sys" -Force -ErrorAction SilentlyContinue
if ($page) { Write-Host ("{0,8} GB  pagefile.sys (virtual memory)" -f [math]::Round($page.Length/1GB, 2)) }
$swap = Get-Item "C:\swapfile.sys" -Force -ErrorAction SilentlyContinue
if ($swap) { Write-Host ("{0,8} GB  swapfile.sys" -f [math]::Round($swap.Length/1GB, 2)) }

Write-Host ""
Write-Host "Analysis complete. Run clean_c_disk.ps1 to clean safe items."
