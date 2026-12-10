@echo off
setlocal

echo ============================================
echo   DisasterShield - Android APK Builder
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
echo [2/3] Building release APK for real Android phones (arm64-v8a + armeabi-v7a)...
call flutter build apk --release --target-platform android-arm64,android-arm
if errorlevel 1 (
    echo [ERROR] flutter build apk failed.
    pause
    exit /b 1
)

echo.
echo [3/3] Copying APK to dist_apk\DisasterShield.apk...
if not exist "%~dp0dist_apk" mkdir "%~dp0dist_apk"
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "%~dp0dist_apk\DisasterShield.apk" >nul

echo.
echo ============================================
echo   BUILD SUCCESS!
echo   APK ready at:
echo   %~dp0dist_apk\DisasterShield.apk
echo ============================================
pause
