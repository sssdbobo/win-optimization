$ErrorActionPreference = 'Stop'

$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$VideoPath = 'D:\Codex项目\venv\CKA考试\01 - Introduction\001 Course Introduction.mp4'
$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null

Stop-Process -Name PotPlayerMini -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

reg export 'HKCU\Software\Daum\PotPlayerMini' (Join-Path $BackupDir "PotPlayerMini-before-clean-profile-$Stamp.reg") /y | Out-Null

if (Test-Path 'HKCU:\Software\Daum\PotPlayerMini') {
    Remove-Item 'HKCU:\Software\Daum\PotPlayerMini' -Recurse -Force
}

Start-Process -FilePath $PotPlayerExe -ArgumentList @($VideoPath, '/new', '/volume=0')
Start-Sleep -Seconds 5

$proc = Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue |
    Select-Object ProcessName, Id, CPU, WorkingSet64, PrivateMemorySize64, MainWindowTitle

Write-Host 'PotPlayer was started with a clean user profile.'
Write-Host "Video: $VideoPath"
Write-Host "Backup directory: $BackupDir"
$proc | Format-List
