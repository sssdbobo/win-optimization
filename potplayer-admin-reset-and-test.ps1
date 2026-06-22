$ErrorActionPreference = 'Stop'

$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$VideoPath = 'D:\potplayer-test.mp4'
$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

if (-not (Test-Path $VideoPath)) {
    Copy-Item -LiteralPath 'D:\Codex项目\venv\CKA考试\01 - Introduction\001 Course Introduction.mp4' -Destination $VideoPath -Force
}

Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 1

if (Test-Path 'HKCU:\Software\Daum\PotPlayerMini') {
    reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-before-admin-reset-$Stamp.reg") /y | Out-Null
}

New-Item -Path $SettingsKey -Force | Out-Null

# Stable test baseline: one file, no resume, no hardware decoder path.
Set-ItemProperty -Path $SettingsKey -Name RestoreLastState -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name AutoAddPL -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name NoSameFileAddPL -Type DWord -Value 1
Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name MftDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name DmoDecoder -Type DWord -Value 0
Set-ItemProperty -Path $SettingsKey -Name VideoRen2 -Type DWord -Value 12

Start-Process -FilePath $PotPlayerExe -ArgumentList @($VideoPath, '/new', '/volume=0')

Write-Host 'PotPlayer was reset to the stable software-decode test baseline.'
Write-Host "Video: $VideoPath"
Write-Host 'Expected: exactly one PotPlayer window should be open.'
