@echo off
cd /d "%~dp0"
echo MotoCall kurulumu basliyor...
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter bulunamadi. BENIOKU.md dosyasindaki 1. adimi yap.
  pause
  exit /b 1
)
call flutter create --org com.motocall --project-name motocall --platforms=android,ios .
if errorlevel 1 goto hata
call flutter pub get
if errorlevel 1 goto hata
call dart run flutter_launcher_icons
if errorlevel 1 goto hata
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0araclar\duzenle.ps1"
if errorlevel 1 goto hata
echo.
echo Kurulum tamam! Telefonunu USB ile bagla ve calistir.bat dosyasina cift tikla.
pause
exit /b 0
:hata
echo.
echo Bir hata oldu. Yukaridaki mesajin fotografini cekip bana gonder.
pause
exit /b 1
