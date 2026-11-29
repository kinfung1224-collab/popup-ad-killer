@echo off
chcp 65001 >nul
taskkill /f /im powershell.exe /fi "WINDOWTITLE eq*popup*" >nul 2>&1
powershell -NoProfile -Command "$p = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*popup-killer.ps1*' }; if ($p) { $p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; '已停止' } else { '没有在跑' }"
pause
