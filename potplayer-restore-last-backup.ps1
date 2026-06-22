$ErrorActionPreference = 'Stop'

$BackupDir = Join-Path $PSScriptRoot 'potplayer-backup'

if (-not (Test-Path $BackupDir)) {
    throw "Backup directory was not found: $BackupDir"
}

$PreferredBackupName = 'PotPlayerMini-before-clean-profile-20260618-114021.reg'
$PreferredBackup = Join-Path $BackupDir $PreferredBackupName

if (Test-Path $PreferredBackup) {
    $PotPlayerBackup = Get-Item $PreferredBackup
} else {
    $PotPlayerBackup = Get-ChildItem $BackupDir -Filter 'PotPlayerMini-*.reg' |
        Sort-Object LastWriteTime |
        Select-Object -First 1
}

$GpuPrefsBackup = Get-ChildItem $BackupDir -Filter 'UserGpuPreferences-*.reg' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

if (-not $PotPlayerBackup) {
    throw 'No PotPlayerMini registry backup was found.'
}

reg import $PotPlayerBackup.FullName | Out-Null

if ($GpuPrefsBackup) {
    reg import $GpuPrefsBackup.FullName | Out-Null
}

Write-Host 'Latest PotPlayer backup restored.'
Write-Host "PotPlayer backup: $($PotPlayerBackup.FullName)"
if ($GpuPrefsBackup) {
    Write-Host "GPU preference backup: $($GpuPrefsBackup.FullName)"
}
Write-Host 'Restart PotPlayer before testing playback.'
