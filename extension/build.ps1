param([switch]$Firefox)
$root = $PSScriptRoot
$dist = Join-Path $root '..\dist'
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$stage = Join-Path $env:TEMP ('pjk-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $stage | Out-Null
Copy-Item (Join-Path $root '*') $stage -Recurse -Force
Remove-Item (Join-Path $stage 'manifest.firefox.json') -Force -ErrorAction SilentlyContinue
if ($Firefox) {
  Copy-Item (Join-Path $root 'manifest.firefox.json') (Join-Path $stage 'manifest.json') -Force
  $out = Join-Path $dist 'popup-jump-killer-firefox.zip'
} else {
  $out = Join-Path $dist 'popup-jump-killer-chromium.zip'
}
if (Test-Path $out) { Remove-Item $out -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $out -Force
Remove-Item $stage -Recurse -Force
'已打包：' + $out