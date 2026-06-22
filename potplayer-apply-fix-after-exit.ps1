$ErrorActionPreference = 'Stop'

$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$GpuPrefsKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$LogPath = Join-Path $PSScriptRoot 'potplayer-after-exit-fix.log'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Log($Message) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
}

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
Log 'Waiting for PotPlayerMini.exe to exit.'

while (Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue) {
    Start-Sleep -Seconds 2
}

Log 'PotPlayerMini.exe exited; applying stable playback configuration.'

if (Test-Path 'HKCU:\Software\Daum\PotPlayerMini') {
    reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-before-after-exit-fix-$Stamp.reg") /y | Out-Null
}

New-Item -Path $SettingsKey -Force | Out-Null

# Prevent old playback state and playlists from reopening stale videos.
Set-ItemProperty -Path $SettingsKey -Name RestoreLastState -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name AutoAddPL -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name NoSameFileAddPL -Type DWord -Value 1
Set-ItemProperty -Path $SettingsKey -Name PlaybackMode -Type DWord -Value 0

# Force PotPlayer away from Microsoft MFT/DMO and DXVA/D3D11 decode paths.
# This low-bitrate 1080p H.264 course content is cheap to decode on CPU.
Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name MftDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name DmoDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name VideoRen2 -Type DWord -Value 12

New-Item -Path $GpuPrefsKey -Force | Out-Null
New-ItemProperty -Path $GpuPrefsKey -Name $PotPlayerExe -PropertyType String -Value 'GpuPreference=2;' -Force | Out-Null

Log 'Stable playback configuration applied.'
