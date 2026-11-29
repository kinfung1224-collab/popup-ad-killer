$startup = [Environment]::GetFolderPath('Startup')
$src = Join-Path $PSScriptRoot '启动拦截.cmd'
$lnk = Join-Path $startup '弹窗拦截.lnk'
$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut($lnk)
$s.TargetPath = $src
$s.WorkingDirectory = $PSScriptRoot
$s.WindowStyle = 7
$s.Save()
'已加入开机自启：' + $lnk