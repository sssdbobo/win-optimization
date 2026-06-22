$ErrorActionPreference = "Stop"

$base = "C:/Users/h'p/AppData/Roaming/io.github.clash-verge-rev.clash-verge-rev"
$rulesFile = "$base/profiles/rgRAjSVD1Gwy.yaml"
$vergeFile = "$base/verge.yaml"
$generatedFiles = @(
  "$base/clash-verge.yaml",
  "$base/clash-verge-check.yaml"
)

$directRules = @(
  "DOMAIN-SUFFIX,microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,microsoftstore.com,DIRECT",
  "DOMAIN-SUFFIX,s-microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,live.com,DIRECT",
  "DOMAIN-SUFFIX,live.net,DIRECT",
  "DOMAIN-SUFFIX,windows.com,DIRECT",
  "DOMAIN-SUFFIX,windows.net,DIRECT",
  "DOMAIN-SUFFIX,windowsupdate.com,DIRECT",
  "DOMAIN-SUFFIX,mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,delivery.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,dl.delivery.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,do.dsp.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,storeedgefd.dsx.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,displaycatalog.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,purchase.mp.microsoft.com,DIRECT",
  "DOMAIN-SUFFIX,login.live.com,DIRECT"
)

$bypassHosts = @(
  "*.microsoft.com",
  "*.microsoftstore.com",
  "*.s-microsoft.com",
  "*.live.com",
  "*.live.net",
  "*.windows.com",
  "*.windows.net",
  "*.windowsupdate.com",
  "*.mp.microsoft.com",
  "*.delivery.mp.microsoft.com",
  "*.dl.delivery.mp.microsoft.com",
  "*.do.dsp.mp.microsoft.com",
  "*.storeedgefd.dsx.mp.microsoft.com",
  "*.displaycatalog.mp.microsoft.com",
  "*.purchase.mp.microsoft.com"
)

function Add-UniqueParts {
  param(
    [string] $Existing,
    [string[]] $Additions
  )
  $parts = @()
  if ($Existing) {
    $parts += $Existing -split ";" | Where-Object { $_ }
  }
  foreach ($item in $Additions) {
    if ($parts -notcontains $item) {
      $parts += $item
    }
  }
  return ($parts -join ";")
}

function Update-RulesEnhancement {
  $content = Get-Content -LiteralPath $rulesFile -Raw
  $prepend = "prepend:`r`n" + (($directRules | ForEach-Object { "  - $_" }) -join "`r`n")
  if ($content -match "(?s)prepend:\s*(\[[^\r\n]*\]|.*?)(\r?\n\r?\nappend:)") {
    $content = [regex]::Replace($content, "(?s)prepend:\s*(\[[^\r\n]*\]|.*?)(\r?\n\r?\nappend:)", "$prepend`r`n`r`nappend:")
  } else {
    $content = "$prepend`r`n`r`nappend: []`r`n`r`ndelete: []`r`n"
  }
  Set-Content -LiteralPath $rulesFile -Value $content -Encoding UTF8
}

function Update-VergeBypass {
  $content = Get-Content -LiteralPath $vergeFile -Raw
  $match = [regex]::Match($content, "(?m)^system_proxy_bypass:\s*(.*)$")
  $current = if ($match.Success) { $match.Groups[1].Value.Trim() } else { "" }
  $newValue = Add-UniqueParts -Existing $current -Additions $bypassHosts
  if ($match.Success) {
    $content = [regex]::Replace($content, "(?m)^system_proxy_bypass:.*$", "system_proxy_bypass: $newValue")
  } else {
    $content += "`r`nsystem_proxy_bypass: $newValue`r`n"
  }
  Set-Content -LiteralPath $vergeFile -Value $content -Encoding UTF8
}

function Update-GeneratedConfig {
  foreach ($file in $generatedFiles) {
    if (!(Test-Path -LiteralPath $file)) { continue }
    $lines = [System.Collections.Generic.List[string]](Get-Content -LiteralPath $file)
    $anchor = $lines.IndexOf("- DOMAIN-SUFFIX,microsoft.com,DIRECT")
    if ($anchor -lt 0) { continue }
    for ($i = $directRules.Count - 1; $i -ge 0; $i--) {
      $rule = "- $($directRules[$i])"
      if ($lines -notcontains $rule) {
        $lines.Insert($anchor + 1, $rule)
      }
    }
    Set-Content -LiteralPath $file -Value $lines -Encoding UTF8
  }
}

function Update-WindowsProxyBypass {
  $path = "HKCU:/Software/Microsoft/Windows/CurrentVersion/Internet Settings"
  $props = Get-ItemProperty -Path $path
  $newValue = Add-UniqueParts -Existing $props.ProxyOverride -Additions $bypassHosts
  Set-ItemProperty -Path $path -Name ProxyOverride -Value $newValue
}

Update-RulesEnhancement
Update-VergeBypass
Update-GeneratedConfig
Update-WindowsProxyBypass

cmd /c "CheckNetIsolation.exe LoopbackExempt -a -n=microsoft.windowsstore_8wekyb3d8bbwe >nul 2>nul"
cmd /c "CheckNetIsolation.exe LoopbackExempt -a -n=microsoft.storepurchaseapp_8wekyb3d8bbwe >nul 2>nul"

Write-Host "Microsoft Store Clash bypass rules have been written."
Write-Host "If Clash Verge was running, fully quit it from the tray and open it again."
