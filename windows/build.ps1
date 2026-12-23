# Baut DartBridge-Setup.exe mit eigenem Python. Läuft unter Windows (GitHub Actions). Aufruf: build.ps1 <DartBridge.zip> <Version> <Zielordner>
param([string]$Zip, [string]$Version, [string]$Out)
$ErrorActionPreference = "Stop"
$Here = $PSScriptRoot
$W = Join-Path ([IO.Path]::GetTempPath()) "db-build"; Remove-Item $W -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $W, $Out | Out-Null
function Exec { $exe, $rest = $args | ForEach-Object { $_ }; & $exe @rest; if ($LASTEXITCODE -ne 0) { throw "$exe : Rückgabe $LASTEXITCODE" } }

Expand-Archive $Zip "$W\app"                                   # -> $W\app\dartbridge\...

# offizielles, signiertes Python (NuGet-Paket der Python Software Foundation), neueste 3.13
$all = (Invoke-RestMethod "https://api.nuget.org/v3-flatcontainer/python/index.json").versions
$pv = $all | Where-Object { $_ -match '^3\.13\.\d+$' } | Sort-Object { [version]$_ } | Select-Object -Last 1
Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/python/$pv/python.$pv.nupkg" -OutFile "$W\python.zip"
Expand-Archive "$W\python.zip" "$W\nuget"
Move-Item "$W\nuget\tools" "$W\python"
$py = "$W\python\python.exe"
$sig = Get-AuthenticodeSignature $py
if ($sig.Status -ne "Valid" -or $sig.SignerCertificate.Subject -notmatch "Python Software Foundation") { throw "Python-Signatur ungültig: $($sig.Status)" }
Write-Host "Python $pv, signiert von $($sig.SignerCertificate.Subject)"

# pysetupdi (von bless verlangt) gibt es nicht auf PyPI – fester Stand aus dem Original-Repo
Exec $py -m pip install --disable-pip-version-check "https://github.com/gwangyi/pysetupdi/archive/4b48c1da115f571e82876ee7659e78ec4d1e2ae9.zip"
Exec $py -m pip install --no-warn-script-location --disable-pip-version-check --only-binary=:all: --no-binary=bless -r "$W\app\dartbridge\requirements.txt"
# bless von PyPI braucht unter Windows bleak_winrt (nur bis Python 3.11). Die aktuelle Fassung nutzt die winrt-Pakete.
$winrt = "winrt-runtime", "winrt-Windows.Devices.Bluetooth", "winrt-Windows.Devices.Bluetooth.Advertisement",
         "winrt-Windows.Devices.Bluetooth.GenericAttributeProfile", "winrt-Windows.Devices.Enumeration",
         "winrt-Windows.Foundation", "winrt-Windows.Foundation.Collections", "winrt-Windows.Storage.Streams", "coloredlogs"
Exec $py -m pip install --no-warn-script-location --disable-pip-version-check $winrt
Exec $py -m pip install --disable-pip-version-check --no-deps --force-reinstall "https://github.com/kevincar/bless/archive/55a1549742f02d160d40a34284b524c497e02420.zip"
foreach ($m in "aiohttp", "bleak", "bless", "pynput.keyboard", "win32api") { Exec $py -c "import sys; sys.coinit_flags=0; import $m; print('$m ok')" }
Exec $py -m pip list
Remove-Item "$W\python\Scripts" -Recurse -Force -ErrorAction SilentlyContinue    # feste Pfade vom Bau-Rechner
Get-ChildItem "$W\python" -Recurse -Directory -Filter __pycache__ | Remove-Item -Recurse -Force

Set-Content "$Here\..\LICENSE.txt" (Get-Content "$Here\..\LICENSE.txt" -Raw -Encoding utf8) -Encoding utf8BOM -NoNewline
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) { Exec choco install innosetup -y --no-progress }
Exec $iscc /Qp "/DAppVersion=$Version" "/DW=$W" "/DOut=$((Resolve-Path $Out).Path)" "$Here\DartBridge-Setup.iss"
Get-ChildItem $Out
