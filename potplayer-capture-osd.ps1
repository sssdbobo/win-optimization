$ErrorActionPreference = 'Stop'

$OutDir = Join-Path $PSScriptRoot 'potplayer-captures'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

Add-Type -AssemblyName System.Drawing

Add-Type @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public class WinApiCapture {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdcBlt, uint nFlags);
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, int dwFlags, UIntPtr dwExtraInfo);

  [StructLayout(LayoutKind.Sequential)]
  public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
}
'@

$proc = Get-Process -Name PotPlayerMini -ErrorAction Stop |
    Where-Object { $_.MainWindowHandle -ne 0 } |
    Sort-Object { if ($_.MainWindowTitle -match 'potplayer-test\.mp4') { 0 } elseif ($_.MainWindowTitle -match '\.mp4') { 1 } else { 2 } }, Id |
    Select-Object -First 1

if (-not $proc) {
    throw 'No visible PotPlayer window was found.'
}

[WinApiCapture]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 500

# Toggle PotPlayer playback info overlay.
[WinApiCapture]::keybd_event(0x09, 0, 0, [UIntPtr]::Zero)
[WinApiCapture]::keybd_event(0x09, 0, 2, [UIntPtr]::Zero)
Start-Sleep -Seconds 2

$rect = New-Object WinApiCapture+RECT
[WinApiCapture]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null
$width = [Math]::Max(1, $rect.Right - $rect.Left)
$height = [Math]::Max(1, $rect.Bottom - $rect.Top)

$bmp = New-Object Drawing.Bitmap $width, $height
$graphics = [Drawing.Graphics]::FromImage($bmp)
$graphics.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$graphics.Dispose()

$path = Join-Path $OutDir ("potplayer-osd-{0}.png" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

[pscustomobject]@{
    Screenshot = $path
    ProcessId = $proc.Id
    Title = $proc.MainWindowTitle
    Width = $width
    Height = $height
} | Format-List
