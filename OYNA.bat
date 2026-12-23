@echo off
rem Kudus Babil Demo V0.4 baslatici (Godot 4.7.2 kurulu olmali)
cd /d "%~dp0"
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot bulunamadi: %GODOT%
  pause
  exit /b 1
)
start "" "%GODOT%" --path .
