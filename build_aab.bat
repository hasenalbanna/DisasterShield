@echo off
setlocal

echo ============================================
echo   DisasterShield - Play Store AAB Builder
echo ============================================
echo.

REM Use E:\temp so C: drive does not run out of space during Gradle build
if not exist "E:\temp" mkdir "E:\temp"
set "TEMP=E:\temp"
set "TMP=E:\temp"

cd /d "%~dp0apps\mobile"
if errorlevel 1 (
    echo [ERROR] Could not find apps\mobile folder.
    pause
    exit /b 1
)

echo [1/3] Fetching Flutter packages...
call flutter pub get
if errorlevel 1 (
    echo [ERROR] flutter pub get failed.
    pause
    exit /b 1
)

echo.
echo [2/3] Building release Android App Bundle (.aab) for Play Store...
call flutter build appbundle --release
if errorlevel 1 (
    echo [ERROR] flutter build appbundle failed.
    pause
    exit /b 1
)

echo.
echo [3/3] Copying AAB to dist_apk\DisasterShield.aab...
if not exist "%~dp0dist_apk" mkdir "%~dp0dist_apk"
copy /Y "build\app\outputs\bundle\release\app-release.aab" "%~dp0dist_apk\DisasterShield.aab" >nul

echo.
echo ============================================
echo   PLAY STORE AAB READY!
echo   File: %~dp0dist_apk\DisasterShield.aab
echo ============================================
pause
