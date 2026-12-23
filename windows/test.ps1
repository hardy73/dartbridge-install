# Testet die fertige Setup.exe: installieren, starten, aktualisieren, entfernen
param([string]$Setup)
$ErrorActionPreference = "Stop"; $ProgressPreference = "SilentlyContinue"
$D = "$env:LOCALAPPDATA\Programs\DartBridge"
function Check($c, $t) { if (-not $c) { if (Test-Path "$D\dartbridge.log") { Get-Content "$D\dartbridge.log" -Tail 40 }; throw "FEHLER: $t" }; Write-Host "ok: $t" }
function Install { $p = Start-Process $Setup "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /TASKS=autostart,firewall /LOG=$env:TEMP\setup.log" -Wait -PassThru; Check ($p.ExitCode -eq 0) "Setup gibt 0 zurück" }
function Status { try { Invoke-RestMethod http://127.0.0.1:3190/api/status -TimeoutSec 3 } catch { $null } }
function StartDB { $p = Start-Process powershell "-NoProfile -ExecutionPolicy Bypass -File `"$D\windows\start.ps1`" -NoBrowser" -PassThru; if (-not $p.WaitForExit(60000)) { $p.Kill() }; Check (Status) "DartBridge antwortet auf Port 3190" }

Install
Check (Test-Path "$D\.venv\Scripts\pythonw.exe") ".venv vorhanden"
$base = & "$D\.venv\Scripts\python.exe" -c "import sys; print(sys.base_prefix)"
Check ($base -eq "$D\python") "nutzt das mitgelieferte Python ($base)"
& "$D\.venv\Scripts\python.exe" -c "import aiohttp, bleak, bless, pynput.keyboard, win32api"; Check ($LASTEXITCODE -eq 0) "Pakete laden"
Check (Test-Path "$([Environment]::GetFolderPath('Startup'))\DartBridge.lnk") "Autostart angelegt"
Check (Test-Path "$([Environment]::GetFolderPath('Desktop'))\DartBridge.lnk") "Desktop-Symbol angelegt"
$ic = (New-Object -ComObject WScript.Shell).CreateShortcut("$([Environment]::GetFolderPath('Desktop'))\DartBridge.lnk").IconLocation
Check ($ic -like "$D\DartBridge.ico*" -and (Get-FileHash "$D\DartBridge.ico").Hash -eq (Get-FileHash "$PSScriptRoot\dartbridge.ico").Hash) "Desktop-Symbol nutzt das neue Icon"
Check (Get-NetFirewallRule -DisplayName "DartBridge (3190)") "Firewall-Regel angelegt"
StartDB
& "$D\.venv\Scripts\python.exe" -m pip install --disable-pip-version-check -r "$D\requirements.txt" | Out-Host; Check ($LASTEXITCODE -eq 0) "pip für spätere Updates läuft"
if (-not (Test-Path "$D\config.json")) { "{}" | Set-Content "$D\config.json" -Encoding ASCII }
$cfg = (Get-FileHash "$D\config.json").Hash
Install                                                        # zweites Mal, während DartBridge läuft
Check ((Get-FileHash "$D\config.json").Hash -eq $cfg) "Einstellungen bleiben bei erneuter Installation"
StartDB
Start-Process "$D\unins000.exe" "/VERYSILENT /SUPPRESSMSGBOXES" -Wait
for ($i = 0; $i -lt 30 -and (Test-Path $D); $i++) { Start-Sleep 1 }
if (Test-Path $D) { Get-ChildItem $D -Recurse | Select-Object -First 10 | Out-Host }
Check (-not (Test-Path $D)) "Ordner entfernt"
Check (-not (Status)) "DartBridge beendet"
Check (-not (Test-Path "$([Environment]::GetFolderPath('Startup'))\DartBridge.lnk")) "Autostart entfernt"
Check (Test-Path "$([Environment]::GetFolderPath('MyDocuments'))\DartBridge-Einstellungen\config.json") "Einstellungen gesichert"
