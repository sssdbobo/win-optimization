$Script = Join-Path $PSScriptRoot 'potplayer-admin-reset-and-test.ps1'
Start-Process -FilePath 'powershell.exe' -ArgumentList @(
    '-NoProfile',
    '-ExecutionPolicy', 'Bypass',
    '-File', $Script
) -Verb RunAs
