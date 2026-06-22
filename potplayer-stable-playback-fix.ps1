$ErrorActionPreference = 'Stop'

$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$GpuPrefsKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

$running = Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue
if ($running) {
    Write-Warning 'PotPlayer is running. Close all PotPlayer windows first, then run this script again.'
    $running | Select-Object Id, MainWindowTitle
    exit 2
}

if (Test-Path 'HKCU:\Software\Daum\PotPlayerMini') {
    reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-before-stable-fix-$Stamp.reg") /y | Out-Null
}

New-Item -Path $SettingsKey -Force | Out-Null

Set-ItemProperty -Path $SettingsKey -Name RestoreLastState -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name AutoAddPL -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name NoSameFileAddPL -Type DWord -Value 1
Set-ItemProperty -Path $SettingsKey -Name PlaybackMode -Type DWord -Value 0

Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name MftDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name DmoDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name VideoRen2 -Type DWord -Value 12

New-Item -Path $GpuPrefsKey -Force | Out-Null
New-ItemProperty -Path $GpuPrefsKey -Name $PotPlayerExe -PropertyType String -Value 'GpuPreference=2;' -Force | Out-Null

Write-Host 'PotPlayer stable playback fix applied.'
Write-Host 'Open the video again and test playback.'
