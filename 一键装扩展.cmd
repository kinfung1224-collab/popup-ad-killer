@echo off
chcp 65001 >nul
rem 一键把两个窗口摆好：扩展页 + 扩展文件夹
start "" "msedge.exe" "edge://extensions"
start "" "explorer.exe" "%~dp0extension"
echo.
echo 两个窗口已经打开：
echo   1) Edge 的扩展页 —— 打开左下角「开发人员模式」
echo   2) extension 文件夹 —— 等下要选它
echo.
echo 然后在扩展页左上角点「加载解压缩的扩展」，选上面那个文件夹。
pause