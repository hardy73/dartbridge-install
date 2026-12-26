"""Baut DartBridge-Stick-USB.zip und DartBridge-Dial-USB.zip aus dem Stable-Kanal: build.py <Zielordner>"""
import time, hashlib, json, sys, urllib.request, zipfile
from pathlib import Path
BASE = "https://raw.githubusercontent.com/hardy73/dartbridge-updates/main/"
HERE, out = Path(__file__).resolve().parent, Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)


def load(url):
    for i in range(6):                       # GitHub antwortet manchmal kurz mit 503 – dann nochmal versuchen
        try:
            return urllib.request.urlopen(url, timeout=120).read()
        except OSError:
            if i == 5:
                raise
            time.sleep(10 * (i + 1))


def get(path, sha=None):
    d = load(BASE + path)
    if sha and hashlib.sha256(d).hexdigest() != sha:
        sys.exit(f"Prüfsumme falsch: {path}")
    return d


info = json.loads(get("latest.json"))
for name, title in (("stick", "Stick (Waveshare ESP32-S3-LCD-1.47)"), ("dial", "Dial (OpenNextion ONX2424G013)")):
    e = info[name]
    boot = {k: (b["address"], get(b["file"], b["sha256"])) for k, b in e["boot"].items()}
    fw, fs = get(e["firmware"], e["firmware_sha256"]), get(e["littlefs"], e["littlefs_sha256"])
    full = bytearray(b"\xff" * (0x610000 + len(fs)))                 # vollständiges Abbild ab Adresse 0
    for addr, d in (*boot.values(), (0x10000, fw), (0x610000, fs)):
        full[addr:addr + len(d)] = d
    d = f"DartBridge-{name.capitalize()}-USB"
    with zipfile.ZipFile(out / f"{d}.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        def add(n, data, mode=0o644):
            i = zipfile.ZipInfo(f"{d}/{n}", (2026, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED
            i.external_attr, i.create_system = mode << 16, 3
            z.writestr(i, data)
        add(f"dartbridge-{name}-full.bin", bytes(full)); add(f"dartbridge-{name}-firmware.bin", fw)
        add(f"dartbridge-{name}-littlefs.bin", fs); add("boot_app0.bin", boot["boot_app0"][1])
        add("VERSION.txt", f"Version {info['version']}\n")
        add("LICENSE.txt", (HERE.parent / "LICENSE.txt").read_bytes()); add("licenses.txt", get("licenses.txt"))
        for f in ("Aufspielen-Mac-Linux.command", "Aufspielen-Windows.cmd"):
            t = (HERE / f).read_text(encoding="utf-8").replace("@NAME@", name).replace("@GERAET@", title.split(" (")[0])
            add(f, t.replace("\n", "\r\n") if f.endswith(".cmd") else t, 0o755)
    print(out / f"{d}.zip", (out / f"{d}.zip").stat().st_size // 1024, "KB, Version", info["version"])
