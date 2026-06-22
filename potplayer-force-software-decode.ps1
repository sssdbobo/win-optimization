$ErrorActionPreference = 'Stop'

$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

Stop-Process -Name PotPlayerMini -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

if (Test-Path 'HKCU:\Software\Daum\PotPlayerMini') {
    reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-before-software-decode-$Stamp.reg") /y | Out-Null
}

New-Item -Path $SettingsKey -Force | Out-Null

# For low-bitrate 1080p H.264 course videos, CPU decoding is cheap and avoids
# Intel/D3D11/renderer-path stutter in PotPlayer.
Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name MftDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name DmoDecoder -Type DWord -Value 0

Write-Host 'PotPlayer software-decode fallback applied.'
Write-Host 'Restart PotPlayer and test D:/potplayer-test.mp4 or the original file.'
