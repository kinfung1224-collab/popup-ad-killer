Add-Type -AssemblyName System.Windows.Forms
$f = New-Object System.Windows.Forms.Form
$f.Text = '今日热点 · 立即查看'
$f.Width = 420; $f.Height = 300; $f.TopMost = $true
[System.Windows.Forms.Application]::Run($f)