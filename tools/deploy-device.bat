@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-device.ps1"
exit /b %ERRORLEVEL%
