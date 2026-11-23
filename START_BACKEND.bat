@echo off
title MS Service Backend Server (Port 8000)
echo ========================================================
echo       MS SERVICE BACKEND SERVER (DJANGO + DATABASE)
echo ========================================================
echo.

cd /d "D:\flutter\ms_service_backend"

echo [1/3] Checking ADB Reverse for USB-connected Android phones...
where adb >nul 2>&1
if %ERRORLEVEL% equ 0 (
    adb reverse tcp:8000 tcp:8000
    echo     [OK] adb reverse tcp:8000 set via system adb!
) else if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" (
    "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
    echo     [OK] adb reverse tcp:8000 set via Android SDK!
) else (
    echo     [INFO] adb not found. If phone is on Wi-Fi (192.168.31.247:8000), adb is not needed.
)

echo.
echo [2/3] Checking Database Migrations...
python manage.py migrate --no-input

echo.
echo [3/3] Starting Django Server on 0.0.0.0:8000...
echo ========================================================
echo Server is LIVE and listening for Admin, Tech, Customer:
echo   - Local PC / USB Reverse: http://127.0.0.1:8000
echo   - Android Wi-Fi LAN IP  : http://192.168.31.247:8000
echo.
echo LOGIN CREDENTIALS:
echo   - Admin Portal      : admin@msservice.in  /  admin  (or Admin@123)
echo   - Technician Portal : 9789290690          /  123456 (or 9789290690)
echo   - Customer Portal   : 9840123456          /  password123
echo ========================================================
echo (IMPORTANT: Keep this command prompt window OPEN while testing apps)
echo.

python manage.py runserver 0.0.0.0:8000
pause

