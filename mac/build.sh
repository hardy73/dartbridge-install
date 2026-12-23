#!/usr/bin/env bash
# Baut DartBridge-Mac-<arch>.tar.gz (DartBridge.app + Python). Läuft auf macOS. Aufruf: mac/build.sh arm64|x86_64 <Zielordner>
set -euo pipefail
cd "$(dirname "$0")/.."
ARCH="$1"; OUT="$(mkdir -p "$2" && cd "$2" && pwd)"; W="$(mktemp -d)"; A="$W/DartBridge.app"
mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
swiftc -O -target "$ARCH-apple-macos12" mac/DartBridge.swift -o "$A/Contents/MacOS/DartBridge"
sed "s/__VERSION__/$(cat VERSION)/" mac/Info.plist > "$A/Contents/Info.plist"; plutil -lint "$A/Contents/Info.plist"
mkdir "$W/DartBridge.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon-mac-1024.png --out "$W/DartBridge.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) assets/icon-mac-1024.png --out "$W/DartBridge.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$W/DartBridge.iconset" -o "$A/Contents/Resources/DartBridge.icns"
# eigenständiges Python (python-build-standalone), Prüfsumme aus derselben Veröffentlichung
PA="$ARCH"; [ "$ARCH" = arm64 ] && PA=aarch64
B=https://github.com/astral-sh/python-build-standalone/releases/latest/download
curl -fsSL --retry 3 "$B/SHA256SUMS" -o "$W/sums"
F="$(grep -oE "cpython-3\.13\.[0-9]+\+[0-9]+-$PA-apple-darwin-install_only_stripped\.tar\.gz" "$W/sums" | head -1)"
curl -fsSL --retry 3 "$B/${F//+/%2B}" -o "$W/py.tar.gz"
[ "$(shasum -a 256 "$W/py.tar.gz" | cut -d' ' -f1)" = "$(grep -F "$F" "$W/sums" | cut -d' ' -f1)" ] || { echo "Python: Prüfsumme falsch"; exit 1; }
tar -xzf "$W/py.tar.gz" -C "$W"
# Lizenztexte von Python und seinen Bestandteilen (OpenSSL, SQLite …) stecken nur im vollständigen Archiv
L="$(grep -oE "cpython-3\.13\.[0-9]+\+[0-9]+-$PA-apple-darwin-[a-z+-]*full\.tar\.zst" "$W/sums" | grep -v freethreaded | head -1)"
curl -fsSL --retry 3 "$B/${L//+/%2B}" -o "$W/full.tar.zst"
[ "$(shasum -a 256 "$W/full.tar.zst" | cut -d' ' -f1)" = "$(grep -F "$L" "$W/sums" | cut -d' ' -f1)" ] || { echo "Python-Lizenzen: Prüfsumme falsch"; exit 1; }
mkdir "$W/full"; tar -xf "$W/full.tar.zst" -C "$W/full" python/licenses; mv "$W/full/python/licenses" "$W/python/licenses"; ls "$W/python/licenses"
cp LICENSE.txt "$A/Contents/Resources/LICENSE.txt"
codesign --force -s - "$A"; codesign --verify --strict "$A"
tar -czf "$OUT/DartBridge-Mac-$ARCH.tar.gz" -C "$W" DartBridge.app python
echo "$F → $(du -h "$OUT/DartBridge-Mac-$ARCH.tar.gz" | cut -f1)"
