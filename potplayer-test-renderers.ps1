$ErrorActionPreference = 'Continue'

$PotPlayerExe = 'C:\Program Files (x86)\DAUM\PotPlayer\PotPlayerMini.exe'
$VideoPath = 'D:\potplayer-dynamic-test.mp4'
$SettingsKey = 'HKCU:\Software\Daum\PotPlayerMini\Settings'
$Results = @()

if (-not (Test-Path $VideoPath)) {
    throw "Missing test video: $VideoPath"
}

$candidateRenderers = 0..12

foreach ($renderer in $candidateRenderers) {
    Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 700

    New-Item -Path $SettingsKey -Force | Out-Null
    Set-ItemProperty -Path $SettingsKey -Name RestoreLastState -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name AutoAddPL -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name NoSameFileAddPL -Type DWord -Value 1
    Set-ItemProperty -Path $SettingsKey -Name PlaybackMode -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name IntDXVAUseMode -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name IntDXVAD3D11 -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name MftDecoder -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name DmoDecoder -Type DWord -Value 0
    Set-ItemProperty -Path $SettingsKey -Name VideoRen2 -Type DWord -Value $renderer

    Start-Process -FilePath $PotPlayerExe -ArgumentList @($VideoPath, '/new', '/volume=0')
    Start-Sleep -Seconds 6

    $proc = Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $proc) {
        $Results += [pscustomobject]@{Renderer=$renderer; Started=$false; CPU=''; GPU3D=''; GPUVideoProcessing=''; GPUVideoDecode=''; Title=''}
        continue
    }

    $samples = (Get-Counter '\GPU Engine(*)\Utilization Percentage' -ErrorAction SilentlyContinue).CounterSamples
    $procSamples = $samples | Where-Object { $_.InstanceName -match "pid_$($proc.Id)_" }

    $gpu3d = ($procSamples | Where-Object { $_.InstanceName -match 'engtype_3d$' } | Measure-Object CookedValue -Sum).Sum
    $gpuVp = ($procSamples | Where-Object { $_.InstanceName -match 'engtype_videoprocessing$' } | Measure-Object CookedValue -Sum).Sum
    $gpuVd = ($procSamples | Where-Object { $_.InstanceName -match 'engtype_videodecode$' } | Measure-Object CookedValue -Sum).Sum

    $Results += [pscustomobject]@{
        Renderer = $renderer
        Started = $true
        CPU = [math]::Round($proc.CPU, 2)
        GPU3D = [math]::Round(($gpu3d -as [double]), 2)
        GPUVideoProcessing = [math]::Round(($gpuVp -as [double]), 2)
        GPUVideoDecode = [math]::Round(($gpuVd -as [double]), 2)
        Title = $proc.MainWindowTitle
    }
}

Get-Process -Name PotPlayerMini -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

$Results | Sort-Object GPUVideoProcessing,GPU3D,Renderer | Format-Table -AutoSize
$Results | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'potplayer-renderer-test-results.json') -Encoding UTF8
