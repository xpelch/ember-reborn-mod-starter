@echo off
setlocal
rem A PowerShell 7 parent passes its module path down, and Windows PowerShell then loses built-in commands.
set "PSModulePath="
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\mod.ps1" %*
exit /b %ERRORLEVEL%
