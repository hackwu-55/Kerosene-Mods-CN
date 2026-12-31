@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
echo Kerosene Mods CN   v1.1.0
echo 请退出游戏。先选扩展，再选 Kerosene 安装位置。
echo [A] 全部安装
echo [1] No Filter 去滤镜
echo [2] Enhanced Gore 血腥增强
echo [3] Gun Fu 枪斗术
echo [Q] 退出
choice /C A123Q /N /M "请输入 A、1、2、3 或 Q "
if errorlevel 5 exit /b 0
if errorlevel 4 (set "MODNAME=GunFu") else if errorlevel 3 (set "MODNAME=EnhancedGore") else if errorlevel 2 (set "MODNAME=NoFilter") else (set "MODNAME=All")
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Install.ps1" -Mod "%MODNAME%"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" echo 安装未完成，请查看上方提示。
pause
exit /b %RC%
