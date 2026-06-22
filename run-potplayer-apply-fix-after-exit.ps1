$Script = Join-Path $PSScriptRoot 'potplayer-apply-fix-after-exit.ps1'
Start-Process -WindowStyle Hidden -FilePath 'powershell.exe' -ArgumentList @(
    '-NoProfile',
    '-ExecutionPolicy', 'Bypass',
    '-File', $Script
)
Write-Host 'A background task is waiting for PotPlayer to exit, then it will apply the stable playback fix.'
