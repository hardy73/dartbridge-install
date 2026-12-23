#!/usr/bin/env bash
# Testet install.sh und die Mac-App mit dem frisch gebauten Paket: mac/test.sh <Ordner>
set -euo pipefail
OUT="$(cd "$1" && pwd)"; (cd "$OUT" && shasum -a 256 DartBridge-Mac-*.tar.gz > SHA256SUMS-mac)
export DB_RELEASE_BASE="file://$OUT"
R="$HOME/Library/Application Support/DartBridge/app"
up() { curl -fs -m 2 http://127.0.0.1:3190/api/status >/dev/null; }
wait_up() { for _ in $(seq 1 40); do if up; then return 0; fi; sleep 1; done; return 1; }
py() { pgrep -f -- "-m dartbridge" | head -1; }
trap 'echo "Zeile $LINENO"; tail -40 "$R/dartbridge.log" || true; ps ax | grep -i dartbridge || true' ERR
cat install.sh | bash
up; echo "ok: läuft"
"$R/.venv/bin/python" -c "import aiohttp, bleak, bless, pynput.keyboard"; echo "ok: Pakete laden"
P="$(ps -o ppid= -p "$(py)" | tr -d ' ')"; ps -o command= -p "$P" | grep -q DartBridge.app; echo "ok: von der App gestartet"
O="$(py)"; kill "$O"; sleep 2; wait_up; [ "$(py)" != "$O" ]; echo "ok: App startet DartBridge nach Absturz neu"
sleep 3; screencapture -x "$OUT/mac.png" 2>/dev/null || true
echo '{"probe": 1}' > "$R/probe.json"
cat install.sh | bash; up; [ -f "$R/probe.json" ]; echo "ok: erneute Installation behält eigene Dateien"
pkill -f DartBridge.app/Contents/MacOS/DartBridge; sleep 5; ! up; ! pgrep -f -- "-m dartbridge"; echo "ok: Beenden beendet alles"
cat install.sh | bash -s -- --uninstall; [ ! -e "$R" ] && [ ! -e "$HOME/Applications/DartBridge.app" ]; echo "ok: entfernt"
rm -f "$OUT/SHA256SUMS-mac"
