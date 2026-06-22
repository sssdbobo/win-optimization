$ErrorActionPreference = 'Stop'

$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$GpuPrefsKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-$Stamp.reg") /y | Out-Null
reg export 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' (Join-Path $BackupDir "UserGpuPreferences-$Stamp.reg") /y | Out-Null

if (-not (Test-Path $PotPlayerExe)) {
    throw "PotPlayer executable was not found: $PotPlayerExe"
}

if (-not (Test-Path $SettingsKey)) {
    throw "PotPlayer settings registry key was not found: $SettingsKey"
}

# Keep hardware decoding enabled and prefer the D3D11 DXVA path on Intel Iris Xe.
Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 1
Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 1

# Ask Windows to schedule PotPlayer on the high-performance graphics profile.
New-Item -Path $GpuPrefsKey -Force | Out-Null
New-ItemProperty -Path $GpuPrefsKey -Name $PotPlayerExe -PropertyType String -Value 'GpuPreference=2;' -Force | Out-Null

Write-Host 'PotPlayer optimization applied.'
Write-Host "Backups saved to: $BackupDir"
Write-Host 'Restart PotPlayer before testing playback.'
