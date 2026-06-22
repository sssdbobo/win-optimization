# PotPlayer playback stutter checklist

## Changes already applied

- Backed up current PotPlayer and Windows graphics preference registry settings under `D:/Codex项目/venv/win优化/potplayer-backup/`.
- Enabled PotPlayer D3D11 DXVA priority:
  - `HKCU:/Software/Daum/PotPlayerMini/Settings/IntDXVAUseMode = 1`
  - `HKCU:/Software/Daum/PotPlayerMini/Settings/IntDXVAD3D11 = 1`
- Set Windows graphics preference for `C:/Program Files (x86)/DAUM/PotPlayer/PotPlayerMini.exe` to high performance.

## 2026-06-18 retest result

The same video was copied to `D:/potplayer-test.mp4` to avoid Chinese-path command-line noise. VLC played the original file normally, so the issue was narrowed to PotPlayer configuration or runtime state.

A stale PotPlayer process kept the original file open and could not be terminated without administrator rights. After running `run-potplayer-admin-reset.ps1`, only one PotPlayer window remained:

`potplayer-test.mp4 - PotPlayer`

Current stable test baseline:

- `RestoreLastState = 0`
- `AutoAddPL = 0`
- `NoSameFileAddPL = 1`
- `IntDXVAUseMode = 0`
- `IntDXVAD3D11 = 0`
- `MftDecoder = 0`
- `DmoDecoder = 0`

Under this baseline, `potplayer-sample-frame-motion.ps1` captured 20 consecutive frames. All adjacent frame pairs showed visible movement and `near_static_pairs` was `0 of 19`, so the clean software-decode baseline did not show a full video freeze during automated sampling.

## 2026-06-18 follow-up

After the user reopened PotPlayer in another window, the running configuration had reverted to the risky path:

- `MftDecoder = 1`
- `DmoDecoder = 1`
- `IntDXVAD3D11 = 0`

The fix was applied after PotPlayer exited by `potplayer-apply-fix-after-exit.ps1`. After that, opening `D:/potplayer-test.mp4` showed:

- exactly one PotPlayer process
- `MftDecoder = 0`
- `DmoDecoder = 0`
- `IntDXVAUseMode = 0`
- `IntDXVAD3D11 = 0`
- low CPU usage
- 20-frame motion sampling with `near_static_pairs = 0 of 19`

The `023 Static Pods.mp4` file was also tested through a pure ASCII copy at `D:/potplayer-static-pods-test.mp4`. That clip contains static slide segments, so visual frame-difference sampling is not a reliable carding check for that file.

Reusable final script:

```powershell
./potplayer-stable-playback-fix.ps1
```

## 2026-06-18 dock and GPU finding

The laptop is connected to a ThinkPad USB-C Dock and an external `LG HDR 4K` monitor. The machine also has an `OrayIddDriver Device` virtual display driver installed.

High GPU usage was not initially caused by PotPlayer decode. GPU Engine sampling showed heavy `dwm.exe` 3D usage, which points to desktop composition and external-display presentation overhead. With the older renderer path, PotPlayer also used high `videoprocessing` GPU engine:

- `VideoRen2=7`: `GPUVideoProcessing` about `82.98`
- `VideoRen2=8`: `GPUVideoProcessing` about `46.08`
- `VideoRen2=9`: `GPUVideoProcessing` about `22.01`
- `VideoRen2=10`: `GPUVideoProcessing` about `44.68`
- `VideoRen2=11`: `GPUVideoProcessing` about `42.28`

Renderer candidates with low or zero `videoprocessing` were `1`, `3`, `5`, `6`, and `12`. The stable fix now pins:

- `VideoRen2 = 12`
- `IntDXVAUseMode = 0`
- `IntDXVAD3D11 = 0`
- `MftDecoder = 0`
- `DmoDecoder = 0`

After pinning `VideoRen2=12`, PotPlayer no longer appeared on the `videoprocessing` engine during the dynamic test. Remaining high GPU was mainly `dwm.exe`, consistent with the USB-C dock and external monitor presentation path.

All test launches should use muted playback:

```powershell
./potplayer-open-muted-test.ps1 -VideoPath 'D:/potplayer-dynamic-test.mp4'
```

## Important finding

This machine currently uses 32-bit PotPlayer:

`C:/Program Files (x86)/DAUM/PotPlayer/PotPlayerMini.exe`

For high-bitrate 4K, 10-bit HEVC, AV1, large subtitles, or heavy filters, 32-bit PotPlayer is a likely bottleneck. If the stutter continues after the D3D11 DXVA change, the next high-confidence fix is installing 64-bit PotPlayer and retesting with the same file.

## PotPlayer manual settings to verify

Open PotPlayer, press `F5`, then check:

1. `Filter Control` -> `Video Decoder` -> `Built-in Video Codec/DXVA Settings`
   - Enable `Use DXVA`.
   - Enable or choose `Prioritize D3D11 DXVA`.
2. `Video`
   - Set `Video Renderer` to `Built-in Direct3D 11 Video Renderer`.
   - Keep resizer/sharpen/upscale filters on `Auto` or disabled while testing.
3. `Audio` -> `Normalizer/Freeverb`
   - Disable normalizer/effects during stutter testing.

## How to judge the result

Play the problem video and press `Tab` in PotPlayer. Check:

- `Dropped frames` should stop increasing during normal playback.
- Decoder should show hardware decoding such as DXVA/D3D11 for supported codecs.
- CPU should stay comfortably below sustained 80 percent.

## Roll back

Run:

```powershell
./potplayer-restore-last-backup.ps1
```

Then restart PotPlayer.
