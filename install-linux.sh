#!/usr/bin/env bash
# Installiert DartBridge auf Linux als Dienst (startet automatisch).
# Erkennt das System selbst: Raspberry Pi OS, Debian, Ubuntu, Mint (apt) · Fedora (dnf) · Arch, Manjaro (pacman)
# · openSUSE (zypper). Braucht systemd. Erneutes Aufrufen schadet nicht (z. B. nach einem System-Upgrade).
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
ME="$(id -un)"
SUDO=sudo; [ "$(id -u)" = 0 ] && SUDO=""
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in de*) DE=1;; *) DE=0;; esac
t() { if [ "$DE" = 1 ]; then echo "$1"; else echo "$2"; fi; }
fehler() { echo "$(t FEHLER ERROR): $(t "$1" "$2")" >&2; exit 1; }

command -v systemctl >/dev/null || fehler "Dieses System nutzt kein systemd – der Dienst lässt sich hier nicht einrichten." "This system does not use systemd – the service cannot be set up."
[ -z "$SUDO" ] || command -v sudo >/dev/null || fehler "sudo fehlt – bitte als root aufrufen." "sudo is missing – please run as root."

# Python 3.10 bis 3.14 suchen (die Bluetooth-Pakete laufen mit 3.15 noch nicht)
such_python() {
  for p in python3 python3.14 python3.13 python3.12 python3.11 python3.10; do
    if command -v "$p" >/dev/null && "$p" -c 'import sys; sys.exit(not (3, 10) <= sys.version_info < (3, 15))' 2>/dev/null; then echo "$p"; return 0; fi
  done
  return 1
}

# Pakete: Python mit Entwicklungsdateien, Bluetooth, D-Bus und ein C-Compiler (ein Python-Paket wird beim Einrichten übersetzt)
if command -v apt-get >/dev/null; then
  echo "Linux: Debian/Ubuntu/Raspberry Pi OS (apt)"
  $SUDO apt-get update
  $SUDO apt-get install -y python3-venv python3-dev bluez libdbus-1-dev gcc libc6-dev
elif command -v dnf >/dev/null; then
  echo "Linux: Fedora (dnf)"
  $SUDO dnf install -y python3 python3-devel bluez dbus-devel gcc kernel-headers
  such_python >/dev/null || $SUDO dnf install -y python3.14 python3.14-devel
elif command -v pacman >/dev/null; then
  echo "Linux: Arch Linux (pacman)"
  $SUDO pacman -S --needed --noconfirm python bluez bluez-utils dbus gcc linux-api-headers \
    || fehler "Pakete nicht installiert. Meist ist die Paketliste veraltet – erst 'sudo pacman -Syu', dann noch einmal." \
              "Packages not installed. Usually the package list is outdated – run 'sudo pacman -Syu' first, then try again."
elif command -v zypper >/dev/null; then
  echo "Linux: openSUSE (zypper)"
  $SUDO zypper --non-interactive install python3 python3-devel bluez dbus-1-devel gcc linux-glibc-devel
  # Leap 15 hat als Standard nur Python 3.6
  such_python >/dev/null || $SUDO zypper --non-interactive install python311 python311-devel
else
  fehler "Paketverwaltung nicht erkannt (apt, dnf, pacman, zypper)." "Package manager not recognised (apt, dnf, pacman, zypper)."
fi
PY="$(such_python)" || fehler "Kein passendes Python gefunden (nötig: 3.10 bis 3.14)." "No suitable Python found (needed: 3.10 to 3.14)."
echo "Python: $($PY --version 2>&1)"

# Nicht jedes System hat die Gruppe „bluetooth“ und startet den Bluetooth-Dienst von selbst
if getent group bluetooth >/dev/null; then $SUDO usermod -aG bluetooth "$ME" || true; fi
$SUDO systemctl enable --now bluetooth || t "Hinweis: Bluetooth-Dienst nicht gestartet – Autodarts, dartcade, API-Simulation und Webhook laufen trotzdem" \
     "Note: Bluetooth service not started – Autodarts, dartcade, API simulation and webhook still work"
# BlueZ so einstellen, dass Apps sich beim ersten Versuch verbinden (siehe tools/bluez-tuning.sh)
$SUDO bash "$DIR/tools/bluez-tuning.sh" || t "Hinweis: BlueZ-Anpassung übersprungen" "Note: BlueZ tuning skipped"

# Python-Umgebung. Nach einem System-Upgrade mit neuem Python passt die alte nicht mehr -> neu anlegen
ver() { "$1" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null; }
if [ -d "$DIR/.venv" ] && [ "$(ver "$DIR/.venv/bin/python")" != "$(ver "$PY")" ]; then
  t "Python-Umgebung passt nicht mehr zum System – lege sie neu an" "Python environment no longer matches the system – recreating it"
  rm -rf "$DIR/.venv"
fi
"$PY" -m venv "$DIR/.venv"
"$DIR/.venv/bin/pip" install --upgrade pip
"$DIR/.venv/bin/pip" install -r "$DIR/requirements.txt"

# SELinux (Fedora): systemd darf Programme aus dem Benutzerordner nur mit der Kennung bin_t starten
if command -v getenforce >/dev/null && [ "$(getenforce)" != Disabled ]; then
  $SUDO chcon -R -h -t bin_t "$DIR/.venv/bin" || t "Hinweis: SELinux-Kennung nicht gesetzt – startet der Dienst nicht, siehe: journalctl -u dartbridge" \
     "Note: SELinux label not set – if the service does not start, see: journalctl -u dartbridge"
fi

sed -e "s#__DIR__#$DIR#g" -e "s#__USER__#$ME#g" "$DIR/dartbridge.service" | $SUDO tee /etc/systemd/system/dartbridge.service >/dev/null
$SUDO systemctl daemon-reload
$SUDO systemctl enable dartbridge
$SUDO systemctl restart dartbridge

IP="$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -1)" || true
t "Fertig. Oberfläche: http://${IP:-localhost}:3190" "Done. Web interface: http://${IP:-localhost}:3190"
# Eine aktive Firewall nicht selbst ändern, nur sagen, was nötig ist
if systemctl is-active --quiet firewalld 2>/dev/null; then
  t "Die Firewall (firewalld) ist an. Ist die Oberfläche von anderen Geräten aus nicht erreichbar:" \
    "The firewall (firewalld) is on. If the web interface cannot be reached from other devices:"
  echo "  sudo firewall-cmd --permanent --add-port=3190/tcp && sudo firewall-cmd --reload"
  t "  (für die API-Simulation zusätzlich Port 3180/tcp)" "  (for the API simulation also port 3180/tcp)"
fi
