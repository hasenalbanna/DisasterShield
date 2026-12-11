@echo off
setlocal

echo ============================================
echo   DisasterShield - Web Admin Cloudflare Deploy
echo ============================================
echo.

if not exist "E:\temp" mkdir "E:\temp"
set "TEMP=E:\temp"
set "TMP=E:\temp"

cd /d "%~dp0apps\web_admin"
if errorlevel 1 (
    echo [ERROR] Could not find apps\web_admin folder.
    pause
    exit /b 1
)

echo [1/2] Building Web Admin production bundle...
call npm run build
if errorlevel 1 (
    echo [ERROR] npm run build failed.
    pause
    exit /b 1
)

echo.
echo [2/2] Deploying to Cloudflare Workers...
call npx --yes wrangler@4.172.1 deploy --name disastershield-monitor
if errorlevel 1 (
    echo [ERROR] wrangler deploy failed. Make sure Node.js is v22.19.0 or newer.
    pause
    exit /b 1
)

echo.
echo ============================================
echo   DEPLOY COMPLETE!
echo   https://disastershield-monitor.hasen-banna118.workers.dev
echo ============================================
pause
