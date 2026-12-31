@echo off
setlocal
set "engine=E:\Godot_v471\Godot_v4.7.1-stable_win64.exe"
if not exist "%engine%" set "engine=%~d0\Software\Godot\Godot_v4.7.1-stable_win64.exe"
if defined GODOT_471 set "engine=%GODOT_471%"
if not exist "%engine%" (
    echo Godot 4.7.1 was not found. Set GODOT_471 to the full path to the executable.
    pause
    exit /b 1
)
start "" "%engine%" --path "%~dp0." %*
exit /b %errorlevel%
