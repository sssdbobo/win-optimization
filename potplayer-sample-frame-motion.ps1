$ErrorActionPreference = 'Stop'

$OutDir = Join-Path $PSScriptRoot 'potplayer-captures'
$RunDir = Join-Path $OutDir ("motion-{0}" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force -Path $RunDir | Out-Null

Add-Type -AssemblyName System.Drawing

Add-Type @'
using System;
using System.Runtime.InteropServices;

public class WinApiMotion {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

  [StructLayout(LayoutKind.Sequential)]
  public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
}
'@

$SW_MINIMIZE = 6

Get-Process -Name Weixin -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowHandle -ne 0 } |
    ForEach-Object { [WinApiMotion]::ShowWindow($_.MainWindowHandle, $SW_MINIMIZE) | Out-Null }

$proc = Get-Process -Name PotPlayerMini -ErrorAction Stop |
    Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -match 'potplayer.*test\.mp4' } |
    Select-Object -First 1

if (-not $proc) {
    throw 'No visible potplayer-test.mp4 window was found.'
}

[WinApiMotion]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
Start-Sleep -Seconds 1

$rect = New-Object WinApiMotion+RECT
[WinApiMotion]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null
$width = [Math]::Max(1, $rect.Right - $rect.Left)
$height = [Math]::Max(1, $rect.Bottom - $rect.Top)

for ($i = 0; $i -lt 20; $i++) {
    $bmp = New-Object Drawing.Bitmap $width, $height
    $graphics = [Drawing.Graphics]::FromImage($bmp)
    $graphics.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
    $graphics.Dispose()
    $path = Join-Path $RunDir ("frame-{0:D2}.png" -f $i)
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Start-Sleep -Milliseconds 300
}

[pscustomobject]@{
    FrameDir = $RunDir
    ProcessId = $proc.Id
    Title = $proc.MainWindowTitle
    Width = $width
    Height = $height
} | Format-List
