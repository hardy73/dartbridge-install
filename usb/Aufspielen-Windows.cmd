@echo off
rem DartBridge per USB auf @GERAET@ aufspielen / install DartBridge on the device via USB
cd /d "%~dp0"
echo === DartBridge - @GERAET@ ===
type VERSION.txt
echo.
set PY=".esptool\Scripts\python.exe"
%PY% -m esptool version >nul 2>&1
if errorlevel 1 (
  echo Richte esptool ein / setting up esptool ...
  py -3 -m venv .esptool 2>nul || python -m venv .esptool
  %PY% -m pip install -q --disable-pip-version-check esptool
)
%PY% -m esptool version >nul 2>&1
if errorlevel 1 (
  echo Python 3 fehlt - bitte von python.org installieren. / Python 3 is missing - please install it from python.org.
  pause
  exit /b 1
)
echo 1 = Neu installieren, loescht Einstellungen und WLAN / new installation, deletes settings and Wi-Fi
echo 2 = Aktualisieren oder reparieren, Einstellungen bleiben / update or repair, keeps settings
set W=
set /p W=[1/2]: 
set ARGS=
if "%W%"=="1" set ARGS=0x0 dartbridge-@NAME@-full.bin
if "%W%"=="2" set ARGS=0xe000 boot_app0.bin 0x10000 dartbridge-@NAME@-firmware.bin 0x610000 dartbridge-@NAME@-littlefs.bin
if "%ARGS%"=="" exit /b 1
echo.
echo USB-Kabel abziehen. BOOT gedrueckt halten, dabei anstecken, dann BOOT loslassen.
echo Unplug the USB cable. Hold BOOT while plugging it in, then release BOOT.
pause
%PY% -m esptool --chip esp32s3 --baud 921600 write_flash %ARGS%
if errorlevel 1 (
  echo Hat nicht geklappt. Mit gedruecktem BOOT neu anstecken und noch einmal versuchen. / Failed. Plug it in again while holding BOOT and retry.
) else (
  echo Fertig! USB-Kabel abziehen und ohne BOOT wieder anstecken. / Done! Unplug and plug in again without BOOT.
  echo Beim ersten Mal: mit dem WLAN "DartBridge-XXXX" verbinden. / First time: connect to the Wi-Fi "DartBridge-XXXX".
)
pause
