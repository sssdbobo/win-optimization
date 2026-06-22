$ErrorActionPreference = 'Stop'

if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', "`"$PSCommandPath`""
    )
    exit
}

$hostsPath = "$env:WINDIR\System32\drivers\etc\hosts"
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupPath = "$hostsPath.codex-sublime-update-block.$stamp.bak"
$markerStart = '# BEGIN Codex Sublime Text update check block'
$markerEnd = '# END Codex Sublime Text update check block'
$block = @"
$markerStart
0.0.0.0 www.sublimetext.com
0.0.0.0 sublimetext.com
0.0.0.0 download.sublimetext.com
$markerEnd
"@

Copy-Item -LiteralPath $hostsPath -Destination $backupPath -Force
$content = Get-Content -LiteralPath $hostsPath -Raw -ErrorAction SilentlyContinue

if ($content -notmatch [regex]::Escape($markerStart)) {
    if ($content.Length -gt 0 -and -not $content.EndsWith("`n")) {
        $content += "`r`n"
    }
    $content += $block + "`r`n"
    Set-Content -LiteralPath $hostsPath -Value $content -Encoding ASCII
}

ipconfig /flushdns | Out-Null
Write-Host "Sublime Text update domains are blocked. Backup: $backupPath"
Read-Host 'Press Enter to close'
