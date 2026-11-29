@echo off
chcp 65001 >nul
set "DEST=C:\AdBlock"
set "SRC=%~dp0"
echo.
echo  把工具装到本机：%DEST%
echo  装好后 U 盘可以拔掉，扩展不会再失效。
echo.
if not exist "%DEST%" mkdir "%DEST%"
robocopy "%SRC%." "%DEST%" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo 复制失败，可能是权限问题。
  pause
  exit /b 1
)
echo  已复制到 %DEST%
echo.
echo  现在建桌面快捷方式...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ws=New-Object -ComObject WScript.Shell; $l=Join-Path $env:USERPROFILE 'Desktop\Edge 带拦截.lnk'; $s=$ws.CreateShortcut($l); $s.TargetPath='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'; $s.Arguments='--load-extension=\"C:\AdBlock\extension\" --no-first-run'; $s.Save(); Write-Output ('  快捷方式: ' + $l)"
echo.
echo  完成。以后从桌面「Edge 带拦截」打开浏览器即可。
pause
