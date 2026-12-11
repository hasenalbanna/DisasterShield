@echo off
setlocal

echo ============================================
echo   DisasterShield - Free Space & Build APK
echo ============================================
echo.

echo [1/4] Cleaning temporary caches on E: to free space...
if exist "E:\gradle_home" rmdir /S /Q "E:\gradle_home"
if exist "E:\temp" rmdir /S /Q "E:\temp"
mkdir "E:\temp"

set "TEMP=E:\temp"
set "TMP=E:\temp"

cd /d "%~dp0apps\mobile"
if errorlevel 1 (
    echo [ERROR] Could not find apps\mobile folder.
    pause
    exit /b 1
)

echo [2/4] Fetching Flutter packages...
call flutter pub get
if errorlevel 1 (
    echo [ERROR] flutter pub get failed.
    pause
    exit /b 1
)

echo.
echo [3/4] Building release APK (arm64-v8a + armeabi-v7a)...
call flutter build apk --release --target-platform android-arm64,android-arm
if errorlevel 1 (
    echo [ERROR] flutter build apk failed. Make sure you have at least 3-5 GB free space.
    pause
    exit /b 1
)

echo.
echo [4/4] Copying APK to dist_apk\DisasterShield.apk...
if not exist "%~dp0dist_apk" mkdir "%~dp0dist_apk"
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "%~dp0dist_apk\DisasterShield.apk" >nul

echo.
echo ============================================
echo   APK READY!
echo   %~dp0dist_apk\DisasterShield.apk
echo ============================================
pause
