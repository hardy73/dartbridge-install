#!/bin/bash
# DartBridge per USB auf @GERAET@ aufspielen (Mac, Linux) / install DartBridge on the device via USB
cd "$(dirname "$0")" || exit 1
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}$(defaults read -g AppleLocale 2>/dev/null)" in *de_*|de*) DE=1;; *) DE=0;; esac
t() { if [ $DE = 1 ]; then echo "$1"; else echo "$2"; fi; }
echo "=== DartBridge – @GERAET@ ==="; cat VERSION.txt; echo
PY=./.esptool/bin/python
if ! $PY -m esptool version >/dev/null 2>&1; then
  t "Richte esptool ein (einmalig, braucht Internet) …" "Setting up esptool (once, needs internet) …"
  python3 -m venv .esptool && $PY -m pip install -q --disable-pip-version-check esptool || { t "Python 3 fehlt – bitte von python.org installieren." "Python 3 is missing – please install it from python.org."; read -r; exit 1; }
fi
t "1 = Neu installieren (fürs erste Mal; löscht Einstellungen und WLAN)" "1 = New installation (first time; deletes settings and Wi-Fi)"
t "2 = Aktualisieren oder reparieren (Einstellungen und WLAN bleiben)" "2 = Update or repair (keeps settings and Wi-Fi)"
read -r -p "[1/2]: " W
case "$W" in
  1) ARGS="0x0 dartbridge-@NAME@-full.bin";;
  2) ARGS="0xe000 boot_app0.bin 0x10000 dartbridge-@NAME@-firmware.bin 0x610000 dartbridge-@NAME@-littlefs.bin";;
  *) exit 1;;
esac
echo
t "USB-Kabel abziehen. BOOT gedrückt halten, dabei anstecken, dann BOOT loslassen. Danach Enter drücken." \
  "Unplug the USB cable. Hold BOOT while plugging it in, then release BOOT. Then press Enter."
read -r
# shellcheck disable=SC2086
if $PY -m esptool --chip esp32s3 --baud 921600 write_flash $ARGS; then
  t "Fertig! USB-Kabel abziehen und ohne BOOT wieder anstecken." "Done! Unplug the USB cable and plug it in again without BOOT."
  if [ "$W" = 1 ]; then t "Dann mit dem WLAN 'DartBridge-XXXX' verbinden." "Then connect to the Wi-Fi network 'DartBridge-XXXX'."; fi
else
  t "Hat nicht geklappt. Mit gedrücktem BOOT neu anstecken und noch einmal versuchen." "That did not work. Plug it in again while holding BOOT and retry."
fi
read -r -p "Enter"
