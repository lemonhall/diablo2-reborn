@echo off
setlocal
set "GODOT=E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot 4.7.2 not found at "%GODOT%"
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0"
