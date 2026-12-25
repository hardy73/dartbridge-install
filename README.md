<img src="assets/icon-512.png" width="96" alt="DartBridge">

# DartBridge – Installation

DartBridge verbindet Autodarts oder ein Bluetooth-Dartboard mit deinen Darts-Apps.

**[Zur kompletten Anleitung](https://hardy73.github.io/dartbridge-install/anleitung/)** mit Bildern und Hilfe bei Problemen.

[English below](#english)

| System | So geht's |
|---|---|
| **Windows 10/11** | [**DartBridge-Setup.exe herunterladen**](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Setup.exe) und starten |
| **Linux, Raspberry Pi, Mac** | Terminal öffnen und den Befehl unten einfügen |
| **Stick und Dial (ESP32-S3)** | [**Im Browser installieren**](https://hardy73.github.io/dartbridge-install/) (Chrome oder Edge am Computer) |

```bash
curl -fsSL https://raw.githubusercontent.com/hardy73/dartbridge-install/main/install.sh | bash
```

Danach im Browser **http://localhost:3190** öffnen (von anderen Geräten: `http://<IP-Adresse>:3190`).

Den Befehl oder das Setup noch einmal auszuführen aktualisiert DartBridge, deine Einstellungen bleiben. Neue Versionen gibt es auch in der Oberfläche unter **System → Update**.

### Windows
- Python und alle Pakete sind im Setup enthalten. Administratorrechte braucht nur die Firewall-Freigabe.
- Das Setup ist nicht signiert. Zeigt Windows „Der Computer wurde durch Windows geschützt“: **Weitere Informationen → Trotzdem ausführen**. Prüfsumme: `SHA256SUMS-windows` beim [Release](https://github.com/hardy73/dartbridge-install/releases/latest).
- Entfernen: Einstellungen → Apps → DartBridge. Deine Einstellungen werden nach `Dokumente\DartBridge-Einstellungen` gesichert.

### Mac (macOS 12 oder neuer, Apple Silicon und Intel)
- Ohne `sudo` aufrufen. DartBridge liegt danach in `~/Applications` und zeigt ein Symbol in der Menüleiste: Oberfläche öffnen, bei der Anmeldung starten, beenden.
- Fragt macOS nach **Bluetooth** oder dem **lokalen Netzwerk**, bitte erlauben.
- Verbindet sich die Darts-App zum ersten Mal, fragt der Mac eventuell nach: die Verbindung **am Mac bestätigen**, sonst kommt sie nicht zustande.
- Für den Tastatur-Ausgang zusätzlich: Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen → DartBridge.

### Linux und Raspberry Pi
- Raspberry Pi OS, Debian 12, Ubuntu, Mint, Fedora, Arch, Manjaro, openSUSE. Nötig sind systemd und Python 3.10 oder neuer (wird bei Bedarf installiert).
- DartBridge liegt in `~/dartbridge` und startet als Dienst automatisch mit. Protokoll: `journalctl -u dartbridge -f`
- Anderer Ordner: `… | DARTBRIDGE_DIR=/pfad bash`

### Stick und Dial
Unterstützt werden der **Stick** (Waveshare ESP32-S3-LCD-1.47) und das **Dial** (OpenNextion ONX2424G013).
1. Diese Seite in Chrome oder Edge öffnen: **https://hardy73.github.io/dartbridge-install/**
2. BOOT gedrückt halten, das Gerät dabei per USB anstecken und BOOT loslassen.
3. Auf „Verbinden und installieren“ klicken, danach das Gerät ohne BOOT neu anstecken.
4. Mit dem WLAN „DartBridge-XXXX“ verbinden und das Heim-WLAN einrichten.

Spätere Updates gehen ohne Kabel in der Oberfläche unter **System → Update**.

Ohne Chrome oder Edge: [DartBridge-Stick-USB.zip](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Stick-USB.zip) oder [DartBridge-Dial-USB.zip](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Dial-USB.zip) laden, entpacken und `Aufspielen-…` starten (braucht Python 3). Blockiert der Mac das Skript: im Terminal `bash ` eintippen, das Skript ins Fenster ziehen und Enter drücken.

### Entfernen (Linux, Raspberry Pi, Mac)
Einstellungen werden vorher in deinen Benutzerordner gesichert.
```bash
curl -fsSL https://raw.githubusercontent.com/hardy73/dartbridge-install/main/install.sh | bash -s -- --uninstall
```

### Lizenz
© Dirk Hartmann. DartBridge ist kostenlos nutzbar, auch in Vereinen, Kneipen und Firmen. Weitergabe und Änderung sind nicht erlaubt: [LICENSE.txt](LICENSE.txt). Verwendete Bibliotheken: [licenses.txt](https://github.com/hardy73/dartbridge-updates/blob/main/licenses.txt). DartBridge ist ein unabhängiges Projekt; genannte Marken gehören ihren jeweiligen Inhabern.

---

# English

DartBridge connects Autodarts or a Bluetooth dartboard to your favorite dart apps.

**[Open the complete guide](https://hardy73.github.io/dartbridge-install/guide/)** with pictures and troubleshooting.

| System | How to install |
|---|---|
| **Windows 10/11** | [**Download DartBridge-Setup.exe**](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Setup.exe) and run it |
| **Linux, Raspberry Pi, Mac** | Open a terminal and paste the command below |
| **Stick and Dial (ESP32-S3)** | [**Install in your browser**](https://hardy73.github.io/dartbridge-install/) (Chrome or Edge on a computer) |

```bash
curl -fsSL https://raw.githubusercontent.com/hardy73/dartbridge-install/main/install.sh | bash
```

Then open **http://localhost:3190** in your browser (from other devices: `http://<IP address>:3190`).

Running the command or the setup again updates DartBridge and keeps your settings. New versions are also offered in the web interface under **System → Update**.

### Windows
- Python and all packages are included. Only the firewall option needs administrator rights.
- The setup is not signed. If Windows shows “Windows protected your PC”, choose **More info → Run anyway**. Checksum: `SHA256SUMS-windows` in the [release](https://github.com/hardy73/dartbridge-install/releases/latest).
- Uninstall: Settings → Apps → DartBridge. Your settings are backed up to `Documents\DartBridge-Einstellungen`.

### Mac (macOS 12 or later, Apple silicon and Intel)
- Run it without `sudo`. DartBridge is placed in `~/Applications` and shows a menu bar icon: open web interface, start at login, quit.
- When macOS asks for **Bluetooth** or **local network** access, please allow it.
- When the dart app connects for the first time, your Mac may ask for confirmation: **accept the connection on the Mac**, otherwise it will not be established.
- Keyboard output also needs: System Settings → Privacy & Security → Accessibility → DartBridge.

### Linux and Raspberry Pi
- Raspberry Pi OS, Debian 12, Ubuntu, Mint, Fedora, Arch, Manjaro, openSUSE. Requires systemd and Python 3.10 or later (installed if needed).
- DartBridge lives in `~/dartbridge` and starts automatically as a service. Log: `journalctl -u dartbridge -f`
- Different folder: `… | DARTBRIDGE_DIR=/path bash`

### Stick and Dial
Supported devices are the **Stick** (Waveshare ESP32-S3-LCD-1.47) and the **Dial** (OpenNextion ONX2424G013).
1. Open this page in Chrome or Edge: **https://hardy73.github.io/dartbridge-install/**
2. Hold BOOT while plugging the device in via USB, then release BOOT.
3. Click “Connect and install”, then plug the device in again without BOOT.
4. Connect to the Wi-Fi network “DartBridge-XXXX” and set up your home Wi-Fi.

Later updates work without a cable in the web interface under **System → Update**.

Without Chrome or Edge: download [DartBridge-Stick-USB.zip](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Stick-USB.zip) or [DartBridge-Dial-USB.zip](https://github.com/hardy73/dartbridge-install/releases/latest/download/DartBridge-Dial-USB.zip), unpack it and run `Aufspielen-…` (needs Python 3). If your Mac blocks the script, type `bash ` in the terminal, drag the script into the window and press Enter.

### Uninstall (Linux, Raspberry Pi, Mac)
Your settings are backed up to your home folder first.
```bash
curl -fsSL https://raw.githubusercontent.com/hardy73/dartbridge-install/main/install.sh | bash -s -- --uninstall
```

### License
© Dirk Hartmann. DartBridge is free to use, also for clubs, pubs and companies. Redistribution and modification are not permitted: [LICENSE.txt](LICENSE.txt). Libraries used: [licenses.txt](https://github.com/hardy73/dartbridge-updates/blob/main/licenses.txt). DartBridge is an independent project; trademarks belong to their respective owners.
