@echo off
rem Baseline Technologies - Versal VMK180 Starter
setlocal DisableDelayedExpansion
set "PSEXE="
for %%I in (pwsh.exe) do set "PSEXE=%%~$PATH:I"
if not defined PSEXE if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PSEXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PSEXE if exist "%LOCALAPPDATA%\VMK180\pwsh.path" set /p "PSEXE="<"%LOCALAPPDATA%\VMK180\pwsh.path"
if not defined PSEXE goto missing
if not exist "%PSEXE%" goto missing
"%PSEXE%" -NoLogo -NoProfile -File "%~dp0vm.ps1" %*
exit /b %ERRORLEVEL%

:missing
echo PowerShell 7 required. Add pwsh.exe to PATH or see README.md. 1>&2
exit /b 1
