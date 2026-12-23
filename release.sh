#!/usr/bin/env bash
# Veröffentlicht die Dateien aus out/:  release.sh windows|usb <Version>  |  release.sh mac <Kennung der Quellen>
set -euo pipefail
README="[Anleitung / Instructions](https://github.com/hardy73/dartbridge-install#readme)"
(cd out; sha256sum DartBridge-* > "SHA256SUMS-$1"; cat "SHA256SUMS-$1")
if [ "$1" != mac ]; then
  TAG="v$2"
  gh release view "$TAG" >/dev/null 2>&1 || gh release create "$TAG" --latest --target "$GITHUB_SHA" -t "DartBridge $2" \
    -n "Windows: **DartBridge-Setup.exe** · Linux / Raspberry Pi / Mac: $README"
  gh release upload "$TAG" out/* --clobber
else
  gh release view mac >/dev/null 2>&1 || gh release create mac --latest=false --target "$GITHUB_SHA" -t "Mac-App" -n "$README"
  gh release upload mac out/* --clobber
  gh release edit mac --latest=false -n "Wird von install.sh geladen / downloaded by install.sh – $README

Quellen: $2"
fi
