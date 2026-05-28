@echo off
REM 这个 BAT 文件用于以 Bypass 模式启动 keep-online.ps1。
REM 必要时可以双击运行。
set scriptDir=%~dp0
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%scriptDir%keep-online.ps1"
