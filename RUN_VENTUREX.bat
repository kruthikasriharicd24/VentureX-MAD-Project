@echo off
chcp 65001 >nul
setlocal

set "FLUTTER=C:\flutter\bin\flutter.bat"
set "ADB=C:\Users\Srihari\AppData\Local\Android\Sdk\platform-tools\adb.exe"
set "APK=%~dp0build\app\outputs\flutter-apk\app-debug.apk"

cd /d "%~dp0"

echo ============================================================
echo  VentureX - Flutter build and install
echo ============================================================
echo.

if not exist "%~dp0dart_defines.local.json" (
    echo [ERROR] Supabase configuration file not found:
    echo         %~dp0dart_defines.local.json
    echo Copy dart_defines.example.json to dart_defines.local.json and add
    echo your Supabase project URL and publishable key.
    echo.
    pause
    exit /b 1
)

if not exist "%FLUTTER%" (
    echo [ERROR] Flutter SDK not found at:
    echo         %FLUTTER%
    echo Install Flutter 3.50.1 to C:\flutter, then run this script again.
    echo.
    pause
    exit /b 1
)

echo [1/3] Resolving dependencies...
call "%FLUTTER%" pub get
if errorlevel 1 goto :fail

echo.
echo [2/3] Building debug APK...
call "%FLUTTER%" build apk --debug --dart-define-from-file=dart_defines.local.json
if errorlevel 1 goto :fail

echo.
echo [3/3] Installing on connected device...
if not exist "%APK%" (
    echo [ERROR] APK not found at %APK%
    goto :fail
)

if exist "%ADB%" (
    "%ADB%" devices
    "%ADB%" install -r "%APK%"
    if errorlevel 1 (
        echo.
        echo [WARN] Install failed. Start an emulator or connect a device, then run:
        echo        "%ADB%" install -r "%APK%"
    ) else (
        echo.
        echo Installed. Launching VentureX...
        "%ADB%" shell monkey -p com.venturex.app -c android.intent.category.LAUNCHER 1 >nul
    )
) else (
    echo [WARN] adb.exe not found. Install the APK manually from:
    echo        %APK%
)

echo.
echo Done.
echo.
pause
exit /b 0

:fail
echo.
echo [FAILED] Check the output above and try again.
echo.
pause
exit /b 1
