@echo off
title DisasterShield - Emergency Operations Command Center
color 0B
cls

echo =====================================================================
echo       DISASTER SHIELD : EMERGENCY COMMAND CENTER SERVER
echo =====================================================================
echo.
echo [*] Starting Incident Command Center Web Server...
echo [*] Local Address: http://localhost:5173
echo.

cd /d "%~dp0apps\web_admin"

:: Check if node_modules exists
if not exist "node_modules\" (
    echo [!] Installing required server dependencies...
    call npm install
)

:: Automatically open browser after 2 seconds in background
start "" cmd /c "timeout /t 2 /nobreak >nul & start http://localhost:5173"

:: Start Vite dev server
echo [*] Server is active! Press Ctrl+C in this terminal to stop.
echo.
call npm run dev

pause
