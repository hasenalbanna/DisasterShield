@echo off
title DisasterShield - Master Control Center
color 0F
:MENU
cls
echo =====================================================================
echo       DISASTER SHIELD : MASTER OPERATION LAUNCHER
echo =====================================================================
echo.
echo   [1] Start Web Admin Command Center (http://localhost:5173)
echo   [2] Run Mobile App in Google Chrome (Web Simulator)
echo   [3] Run Mobile App Live on Connected Android Phone (USB)
echo   [4] Install Production APK to Connected Phone (Instant Sideload)
echo   [5] Launch BOTH Web Admin + Mobile Web Simulators
echo   [0] Exit
echo.
echo =====================================================================
set /p opt="Select an option [0-5]: "

if "%opt%"=="1" goto ADMIN
if "%opt%"=="2" goto MOBILE_WEB
if "%opt%"=="3" goto MOBILE_PHONE
if "%opt%"=="4" goto INSTALL_APK
if "%opt%"=="5" goto BOTH
if "%opt%"=="0" exit
goto MENU

:ADMIN
start "" "%~dp0START_SERVER.bat"
goto MENU

:MOBILE_WEB
start "" "%~dp0START_MOBILE_WEB.bat"
goto MENU

:MOBILE_PHONE
cls
echo [*] Launching on connected Android device...
cd /d "%~dp0apps\mobile"
call flutter run
pause
goto MENU

:INSTALL_APK
cls
echo [*] Sideloading latest production APK to connected Android phone...
cd /d "%~dp0"
adb install -r dist_apk\DisasterShield.apk
echo.
echo Press any key to return to menu...
pause >nul
goto MENU

:BOTH
start "" "%~dp0START_SERVER.bat"
timeout /t 2 /nobreak >nul
start "" "%~dp0START_MOBILE_WEB.bat"
goto MENU
