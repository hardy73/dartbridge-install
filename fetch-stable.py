"""Lädt DartBridge aus dem Stable-Kanal, prüft die SHA-256 und gibt die Version aus: fetch-stable.py [Ziel.zip]"""
import hashlib, json, sys, time, urllib.request
BASE = "https://raw.githubusercontent.com/hardy73/dartbridge-updates/main/"
def get(p, tries=6):                              # GitHub ist manchmal kurz überlastet (503) – dann nochmal versuchen
    for i in range(tries):
        try: return urllib.request.urlopen(BASE + p, timeout=60).read()
        except OSError:
            if i == tries - 1: raise
            time.sleep(5 * (i + 1))
j = json.loads(get("latest.json"))
e = j.get("pc") or j["pi"]                       # bis 0.54.0 hieß der Eintrag „pi“
if len(sys.argv) > 1:
    d = get(e["zip"])
    if len(d) != e["zip_size"] or hashlib.sha256(d).hexdigest() != e["zip_sha256"]:
        sys.exit("Prüfsumme falsch")
    open(sys.argv[1], "wb").write(d)
print(j["version"])
