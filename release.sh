#!/usr/bin/env bash
# Veröffentlicht die Dateien aus out/ im Release v$V: release.sh <Name der Prüfsummendatei>
set -euo pipefail
cd out; sha256sum DartBridge-* > "$1"; cat "$1"; cd ..
if ! gh release view "v$V" >/dev/null 2>&1; then
  gh release create "v$V" --latest --target "$GITHUB_SHA" -t "DartBridge $V" \
    -n "Windows: **DartBridge-Setup.exe** · Linux / Raspberry Pi / Mac: [Anleitung / Instructions](https://github.com/hardy73/dartbridge-install#readme)"
fi
gh release upload "v$V" out/* --clobber
