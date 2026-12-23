"""Lädt DartBridge aus dem Stable-Kanal, prüft die SHA-256 und gibt die Version aus: fetch-stable.py [Ziel.zip]"""
import hashlib, json, sys, urllib.request
BASE = "https://raw.githubusercontent.com/hardy73/dartbridge-updates/main/"
get = lambda p: urllib.request.urlopen(BASE + p, timeout=60).read()
j = json.loads(get("latest.json"))
e = j.get("pc") or j["pi"]                       # bis 0.54.0 hieß der Eintrag „pi“
if len(sys.argv) > 1:
    d = get(e["zip"])
    if len(d) != e["zip_size"] or hashlib.sha256(d).hexdigest() != e["zip_sha256"]:
        sys.exit("Prüfsumme falsch")
    open(sys.argv[1], "wb").write(d)
print(j["version"])
