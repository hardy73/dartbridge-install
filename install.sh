#!/usr/bin/env bash
# DartBridge installieren oder aktualisieren – Linux, Raspberry Pi und macOS
# Install or update DartBridge – Linux, Raspberry Pi and macOS
#
#   curl -fsSL https://raw.githubusercontent.com/hardy73/dartbridge-install/main/install.sh | bash
#
# Optionen / options (… | bash -s -- --beta):
#   --beta        Beta-Kanal statt Stable / beta channel instead of stable
#   --uninstall   entfernen, Einstellungen werden gesichert / remove, settings are backed up
# Ordner unter Linux / folder on Linux: DARTBRIDGE_DIR (Standard/default: ~/dartbridge)

main() {
set -euo pipefail
UPD="${DB_UPDATE_BASE:-https://raw.githubusercontent.com/hardy73/dartbridge-updates/main}"
RAW="${DB_RAW_BASE:-https://raw.githubusercontent.com/hardy73/dartbridge-install/main}"
REL="${DB_RELEASE_BASE:-https://github.com/hardy73/dartbridge-install/releases/download/mac}"
PORT=3190
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in de*) DE=1;; *) DE=0;; esac
OS="$(uname -s)"
if [ "$OS" = Darwin ] && defaults read -g AppleLocale 2>/dev/null | grep -q '^de'; then DE=1; fi
t() { if [ "$DE" = 1 ]; then echo "$1"; else echo "$2"; fi; }
fail() { echo "$(t FEHLER ERROR): $(t "$1" "$2")" >&2; exit 1; }

CH=stable; REMOVE=0
for a in "$@"; do
  case "$a" in
    --beta) CH=beta;; --uninstall) REMOVE=1;;
    *) fail "Unbekannte Option: $a" "Unknown option: $a";;
  esac
done

if [ "$OS" = Darwin ]; then ROOT="$HOME/Library/Application Support/DartBridge/app"; else
  ROOT="${DARTBRIDGE_DIR:-}"
  # läuft DartBridge hier schon als Dienst, dessen Ordner weiterbenutzen
  if [ -z "$ROOT" ]; then ROOT="$(sed -n 's/^WorkingDirectory=//p' /etc/systemd/system/dartbridge.service 2>/dev/null | head -1 || true)"; fi
  ROOT="${ROOT:-$HOME/dartbridge}"
fi
MACBASE="$HOME/Library/Application Support/DartBridge"
MACAPP="$HOME/Applications/DartBridge.app"
AGENT="$HOME/Library/LaunchAgents/de.dartbridge.app.plist"
SUDO=sudo; [ "$(id -u)" = 0 ] && SUDO=""
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

sha() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
get() { curl -fsSL --retry 3 --connect-timeout 20 -o "$2" "$1" || fail "Download fehlgeschlagen: $1" "Download failed: $1"; }
up() { curl -fs -m 2 "http://127.0.0.1:$PORT/api/status" >/dev/null 2>&1; }
mac_quit() { pkill -f "DartBridge.app/Contents/MacOS/DartBridge" 2>/dev/null || true; pkill -f "$MACBASE/.*-m dartbridge" 2>/dev/null || true; sleep 1; }

# ---------------------------------------------------------------- Entfernen
if [ "$REMOVE" = 1 ]; then
  [ -f "$ROOT/dartbridge/__init__.py" ] || fail "DartBridge nicht gefunden: $ROOT" "DartBridge not found: $ROOT"
  if [ -e "$ROOT/.git" ]; then fail "$ROOT ist ein Entwickler-Ordner (git) – nichts gelöscht" "$ROOT is a developer folder (git) – nothing deleted"; fi
  if [ "$OS" = Darwin ]; then
    mac_quit; rm -f "$AGENT"; rm -rf "$MACAPP"
  else
    $SUDO systemctl disable --now dartbridge 2>/dev/null || true
    $SUDO rm -f /etc/systemd/system/dartbridge.service; $SUDO systemctl daemon-reload || true
  fi
  BAK="$HOME/DartBridge-Backup-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BAK"
  if [ -f "$ROOT/config.json" ]; then cp "$ROOT/config.json" "$BAK/"; fi
  if [ -d "$ROOT/profiles" ]; then cp -R "$ROOT/profiles" "$BAK/"; fi
  if [ "$OS" = Darwin ]; then rm -rf "$MACBASE"; else rm -rf "$ROOT"; fi
  t "DartBridge wurde entfernt. Einstellungen gesichert: $BAK" "DartBridge has been removed. Settings backed up: $BAK"
  return 0
fi

# ---------------------------------------------------------------- Voraussetzungen
command -v curl >/dev/null || fail "curl fehlt" "curl is missing"
case "$OS" in
  Linux)
    command -v systemctl >/dev/null || fail "Dieses System nutzt kein systemd." "This system does not use systemd."
    if ! command -v unzip >/dev/null; then
      if command -v apt-get >/dev/null; then $SUDO apt-get update; $SUDO apt-get install -y unzip
      elif command -v dnf >/dev/null; then $SUDO dnf install -y unzip
      elif command -v pacman >/dev/null; then $SUDO pacman -S --needed --noconfirm unzip
      elif command -v zypper >/dev/null; then $SUDO zypper --non-interactive install unzip
      else fail "unzip fehlt" "unzip is missing"; fi
    fi;;
  Darwin)
    [ "$(id -u)" != 0 ] || fail "Bitte ohne sudo aufrufen." "Please run without sudo."
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 12 ] || fail "macOS 12 oder neuer nötig." "macOS 12 or later is required.";;
  *) fail "Nur für Linux und macOS. Für Windows gibt es DartBridge-Setup.exe." "Linux and macOS only. For Windows use DartBridge-Setup.exe.";;
esac
if [ -e "$ROOT/.git" ]; then fail "$ROOT ist ein Entwickler-Ordner (git)." "$ROOT is a developer folder (git)."; fi

# ---------------------------------------------------------------- DartBridge laden und prüfen
BASE="$UPD"; if [ "$CH" = beta ]; then BASE="$UPD/beta"; fi
get "$BASE/latest.json" "$TMP/latest.json"
val() { sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p" "$TMP/latest.json" | head -1; }
VER="$(val version)"; ZIP="$(val zip)"; SUM="$(val zip_sha256)"
if [ -z "$VER" ] || [ -z "$ZIP" ] || [ -z "$SUM" ]; then fail "Update-Kanal nicht lesbar" "Cannot read the update channel"; fi
t "Lizenz (kostenlos nutzbar, Weitergabe und Änderung nicht erlaubt): https://github.com/hardy73/dartbridge-install/blob/main/LICENSE.txt" \
  "License (free to use, no redistribution or modification): https://github.com/hardy73/dartbridge-install/blob/main/LICENSE.txt"
t "Lade DartBridge $VER ($CH) …" "Downloading DartBridge $VER ($CH) …"
get "$BASE/$ZIP" "$TMP/dartbridge.zip"
[ "$(sha "$TMP/dartbridge.zip")" = "$SUM" ] || fail "Prüfsumme von DartBridge stimmt nicht" "DartBridge checksum mismatch"
unzip -q "$TMP/dartbridge.zip" -d "$TMP/neu"
[ -f "$TMP/neu/dartbridge/dartbridge/__init__.py" ] || fail "Unerwarteter Inhalt der ZIP" "Unexpected ZIP contents"

# ---------------------------------------------------------------- Linux
if [ "$OS" = Linux ]; then
  get "$RAW/install-linux.sh" "$TMP/neu/dartbridge/install-linux.sh"
  mkdir -p "$ROOT" 2>/dev/null || true
  [ -w "$ROOT" ] || fail "Kein Schreibrecht in $ROOT – bitte als der Benutzer aufrufen, dem der Ordner gehört." "Cannot write to $ROOT – please run as the user who owns that folder."
  cp -R "$TMP/neu/dartbridge/." "$ROOT/"          # Einstellungen (config.json) stehen nicht in der ZIP und bleiben
  chmod +x "$ROOT/install-linux.sh"
  bash "$ROOT/install-linux.sh"
  return 0
fi

# ---------------------------------------------------------------- macOS
ARCH=x86_64; if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ]; then ARCH=arm64; fi
PKG="DartBridge-Mac-$ARCH.tar.gz"
t "Lade die Mac-App ($ARCH) …" "Downloading the Mac app ($ARCH) …"
get "$REL/SHA256SUMS-mac" "$TMP/SHA256SUMS"
get "$REL/$PKG" "$TMP/$PKG"
[ "$(sha "$TMP/$PKG")" = "$(sed -n "s/^\([0-9a-f]\{64\}\) [ *]$PKG\$/\1/p" "$TMP/SHA256SUMS")" ] || fail "Prüfsumme der Mac-App stimmt nicht" "Mac app checksum mismatch"
mkdir "$TMP/mac"; tar -xzf "$TMP/$PKG" -C "$TMP/mac"
mac_quit
mkdir -p "$ROOT" "$HOME/Applications"
OLD=""; if [ -x "$ROOT/.venv/bin/python" ]; then OLD="$("$ROOT/.venv/bin/python" -c 'import sys; print(sys.version)' 2>/dev/null || true)"; fi
rm -rf "$MACBASE/python"; mv "$TMP/mac/python" "$MACBASE/python"
PY="$MACBASE/python/bin/python3"
if [ "$OLD" != "$("$PY" -c 'import sys; print(sys.version)')" ]; then rm -rf "$ROOT/.venv"; fi
cp -R "$TMP/neu/dartbridge/." "$ROOT/"
t "Richte Python-Pakete ein …" "Setting up Python packages …"
[ -x "$ROOT/.venv/bin/python" ] || "$PY" -m venv "$ROOT/.venv"
"$ROOT/.venv/bin/python" -m pip install -q --disable-pip-version-check -r "$ROOT/requirements.txt" || fail "Python-Pakete nicht installiert (Internet?)" "Python packages not installed (internet?)"
rm -rf "$MACAPP"; mv "$TMP/mac/DartBridge.app" "$MACAPP"
open "$MACAPP" || fail "App lässt sich nicht starten: $MACAPP" "Cannot start the app: $MACAPP"
for _ in $(seq 1 60); do if up; then break; fi; sleep 1; done
up || fail "DartBridge antwortet nicht. Protokoll: $ROOT/dartbridge.log" "DartBridge does not respond. Log: $ROOT/dartbridge.log"
t "Fertig. DartBridge $VER läuft: http://localhost:$PORT" "Done. DartBridge $VER is running: http://localhost:$PORT"
t "Symbol oben in der Menüleiste: Oberfläche öffnen, Autostart, Beenden. Bitte Bluetooth erlauben, wenn macOS fragt." \
  "Icon in the menu bar: open web interface, start at login, quit. Please allow Bluetooth when macOS asks."
}
main "$@"
