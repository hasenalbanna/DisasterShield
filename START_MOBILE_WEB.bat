@echo off
title DisasterShield - Mobile App (Web Simulator)
color 0A
cls

echo =====================================================================
echo       DISASTER SHIELD : MOBILE APP (CHROME RUNTIME)
echo =====================================================================
echo.
echo [*] Launching DisasterShield Mobile in Google Chrome...
echo [*] Speech Recognition & TTS Audio active.
echo.

cd /d "%~dp0apps\mobile"

call flutter run -d chrome

pause
