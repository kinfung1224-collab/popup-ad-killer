@echo off
chcp 65001 >nul
rem 用 %~dp0 动态取当前所在盘符，U 盘插哪个口都能用
set "EXT=%~dp0extension"
if not exist "%EXT%\manifest.json" (
  echo 找不到 extension 文件夹，请把本文件放在 adblock 根目录下。
  pause
  exit /b 1
)
tasklist /fi "imagename eq msedge.exe" 2>nul | find /i "msedge.exe" >nul
if not errorlevel 1 (
  echo Edge 正在运行，参数会被忽略。
  echo 请先关掉所有 Edge 窗口，再运行本文件。
  echo 或者用「安装到本机.cmd」装好，以后直接用桌面快捷方式。
  pause
  exit /b 1
)
start "" "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --load-extension="%EXT%" --no-first-run
exit /b 0
