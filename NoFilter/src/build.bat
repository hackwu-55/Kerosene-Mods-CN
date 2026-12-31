@echo off
setlocal
cd /d "%~dp0"
if /i "%VSCMD_ARG_TGT_ARCH%"=="x64" goto compile
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" goto missing
for /f "usebackq delims=" %%D in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VCROOT=%%D"
if not defined VCROOT goto missing
call "%VCROOT%\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 exit /b 1
:compile
if not exist build mkdir build
cl /nologo /std:c++17 /utf-8 /W4 /WX /O2 /EHsc /MT /LD NoFilter.cpp /Fo:build\NoFilter.obj /Fe:..\NoFilter.asi /link /NOLOGO /IMPLIB:build\NoFilter.lib
exit /b %errorlevel%
:missing
echo Use an x64 Native Tools prompt or install Visual Studio C++ Build Tools.
exit /b 1
