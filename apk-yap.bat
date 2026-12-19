@echo off
cd /d "%~dp0"
echo Android kurulum dosyasi (APK) hazirlaniyor...
call flutter build apk --release
if errorlevel 1 (
  echo Bir hata oldu. Yukaridaki mesajin fotografini cekip bana gonder.
  pause
  exit /b 1
)
echo.
echo Hazir: build\app\outputs\flutter-apk\app-release.apk
explorer build\app\outputs\flutter-apk
pause
