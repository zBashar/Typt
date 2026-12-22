@echo off
rem Builds build\Typt.exe with the free Visual Studio Build Tools (Desktop development with C++). Not tried yet: the released exe is built by build.sh.
setlocal & cd /d "%~dp0"
if defined VCINSTALLDIR goto ready
for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do call "%%i\VC\Auxiliary\Build\vcvars64.bat" >nul
:ready
if not exist build mkdir build
rc /nologo /c65001 /fo build\app.res res\app.rc || exit /b 1
cl /nologo /std:c++20 /utf-8 /EHsc /MT /O1 /DUNICODE /D_UNICODE /D_CRT_SECURE_NO_WARNINGS /Fobuild\ src\main.cpp build\app.res /Fe:build\Typt.exe /link /SUBSYSTEM:WINDOWS /MANIFEST:NO user32.lib gdi32.lib shell32.lib shlwapi.lib ole32.lib oleaut32.lib uuid.lib advapi32.lib dwmapi.lib windowscodecs.lib winhttp.lib bcrypt.lib powrprof.lib version.lib crypt32.lib
