param(
    [string]$VideoPath = 'D:\potplayer-dynamic-test.mp4'
)

$ErrorActionPreference = 'Stop'

$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'

if (-not (Test-Path -LiteralPath $VideoPath)) {
    throw "Video not found: $VideoPath"
}

Start-Process -FilePath $PotPlayerExe -ArgumentList @($VideoPath, '/new', '/volume=0')
