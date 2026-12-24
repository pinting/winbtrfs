@echo off
rem SPDX-License-Identifier: LGPL-3.0-or-later
rem Copyright (C) 2026 Denes Tornyi
rem
rem Removes what install.bat installed.
setlocal EnableExtensions DisableDelayedExpansion

set "SELF_BAT=%~f0"
set "SELF_ARGS="
set "ELEVATED="
set "SRC_DIR=%~dp0"
if /I "%~1"=="--elevated" set "ELEVATED=1"

net session >nul 2>&1
if errorlevel 1 (
    if defined ELEVATED (
        echo Error: Administrator privileges are required.
        exit /b 1
    )
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "$q = [char]34; $p = Start-Process -FilePath $env:ComSpec -ArgumentList ('/c ' + $q + $q + $env:SELF_BAT + $q + ' --elevated' + $env:SELF_ARGS + $q) -Verb RunAs -Wait -PassThru; exit $p.ExitCode"
    exit /b
)

call :uninstall
set "RC=%errorlevel%"
rem the window that UAC opened closes at the end
if defined ELEVATED pause
exit /b %RC%

:uninstall
set "INSTALL_DIR=%SystemDrive%\opt\winbtrfs"

echo Uninstalling WinBtrfs driver...
for %%K in (0 1 2 3) do reg delete "HKCR\CLSID\{2690B74F-F353-422D-BB12-401581EEF8F%%K}" /f >nul 2>&1
reg delete "HKCR\*\ShellEx\PropertySheetHandlers\WinBtrfs" /f >nul 2>&1
for %%K in ("Directory\Background\ShellEx\ContextMenuHandlers" "Drive\ShellEx\PropertySheetHandlers" "Folder\ShellEx\ContextMenuHandlers" "Folder\ShellEx\PropertySheetHandlers") do reg delete "HKCR\%%~K\WinBtrfs" /f >nul 2>&1
powershell -NoProfile -Command ^
    "Get-ChildItem $env:SystemRoot\INF\oem*.inf | Where-Object { Select-String -Quiet -SimpleMatch -Path $_.FullName 'ROOT\btrfs' } | ForEach-Object { pnputil /delete-driver $_.Name /force | Out-Null };" ^
    "foreach ($s in 'Root', 'TrustedPublisher') { Get-ChildItem ('Cert:\LocalMachine\' + $s) | Where-Object { $_.Subject -eq ('CN=WinBtrfs on ' + $env:COMPUTERNAME) } | Remove-Item };" ^
    "$m = Add-Type -PassThru -Namespace WinBtrfs -Name File -MemberDefinition '[DllImport(\"kernel32.dll\", CharSet = CharSet.Unicode)] public static extern bool MoveFileEx(string from, IntPtr to, int flags);';" ^
    "foreach ($f in 'drivers\btrfs.sys', 'shellbtrfs.dll', 'ubtrfs.dll', 'mkbtrfs.exe') { $p = Join-Path $env:SystemRoot ('System32\' + $f);" ^
    "  if (Test-Path $p) { Remove-Item -Force $p -ErrorAction SilentlyContinue; if (Test-Path $p) { [void]$m::MoveFileEx($p, [IntPtr]::Zero, 4) } } }"
sc delete btrfs >nul 2>&1
rem its device goes when the driver doesn't run any more: removing it from under mounted volumes can hang Windows
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce" /v WinBtrfs /d "pnputil /remove-device ROOT\BTRFS\0000" /f >nul

echo WinBtrfs uninstallation complete. Restart Windows to unload btrfs.sys.
if /I not "%SRC_DIR%"=="%INSTALL_DIR%\" (
    rmdir /S /Q "%INSTALL_DIR%" >nul 2>&1
    exit /b 0
)
rem the installed copy is in that folder, and goes once this script has ended
cd /d "%SystemDrive%\"
start "" /b cmd /c "ping -n 4 127.0.0.1 >nul & rmdir /S /Q %INSTALL_DIR%"
exit /b 0
