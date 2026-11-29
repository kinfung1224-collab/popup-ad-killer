$cand = Join-Path $PSScriptRoot 'candidates.txt'
if (-not (Test-Path $cand)) { Write-Output '没有 candidates.txt，先跑 -WatchNew 攒候选'; exit 1 }
$lines = Get-Content $cand -Encoding UTF8 | Where-Object { $_.Trim() -ne '' }
$out = @()
foreach ($l in $lines) {
  if ($l -match 'class=([^ ]+)') { $out += ('class:' + $matches[1]) }
}
$out = $out | Sort-Object -Unique
Add-Content -Path (Join-Path $PSScriptRoot 'rules.txt') -Value ($out -join "`r`n") -Encoding UTF8
Write-Output ('已采纳 ' + $out.Count + ' 条规则')