; DartBridge-Setup.exe – DartBridge (Stable) samt eigenem Python und allen Paketen. Gebaut von build.ps1.
; Gleiche AppId und gleicher Ordner wie die bisherige Installation: aktualisiert diese, Einstellungen bleiben.
#define Ps "{sys}\WindowsPowerShell\v1.0\powershell.exe"
#define PsArgs "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """"{app}\windows\"

[Setup]
AppId={{7E4F3B2A-5C1D-4E8B-9A6F-DA27B21D6E01}
AppName=DartBridge
AppVersion={#AppVersion}
AppPublisher=DartBridge
AppPublisherURL=https://github.com/hardy73/dartbridge-install
DefaultDirName={localappdata}\Programs\DartBridge
DisableDirPage=yes
UsePreviousAppDir=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
MinVersion=10.0.17763
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#Out}
OutputBaseFilename=DartBridge-Setup
SetupIconFile=dartbridge.ico
LicenseFile=..\LICENSE.txt
UninstallDisplayIcon={app}\DartBridge.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ShowLanguageDialog=auto
CloseApplications=no

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[CustomMessages]
en.TAuto=Start DartBridge automatically at sign-in
de.TAuto=DartBridge bei der Anmeldung automatisch starten
en.TFw=Allow access from phone/tablet in your home network (asks for admin rights)
de.TFw=Zugriff von Handy/Tablet im Heimnetz erlauben (fragt nach Admin-Rechten)
en.Env=Setting up Python …
de.Env=Python wird eingerichtet …
en.Start=Start DartBridge now
de.Start=DartBridge jetzt starten
en.LStop=Quit DartBridge
de.LStop=DartBridge beenden
en.LCon=DartBridge with console (troubleshooting)
de.LCon=DartBridge mit Konsole (Fehlersuche)
en.LBt=DartBridge Bluetooth unlock
de.LBt=DartBridge Bluetooth-Freigabe
en.LTest=DartBridge Bluetooth test
de.LTest=DartBridge Bluetooth-Test
en.LUn=Uninstall DartBridge
de.LUn=DartBridge deinstallieren
en.EnvFail=Python could not be set up. DartBridge will not start.
de.EnvFail=Python konnte nicht eingerichtet werden. DartBridge startet so nicht.

[Tasks]
Name: "autostart"; Description: "{cm:TAuto}"; Flags: unchecked
Name: "firewall"; Description: "{cm:TFw}"; Flags: unchecked

[InstallDelete]
Type: filesandordirs; Name: "{app}\python"
Type: filesandordirs; Name: "{app}\.venv"
Type: files; Name: "{userprograms}\DartBridge\*.lnk"

[Files]
Source: "{#W}\app\dartbridge\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion
; eigener Name: Windows merkt sich Symbole je Datei und zeigte sonst weiter das alte
Source: "..\LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "dartbridge.ico"; DestDir: "{app}"; DestName: "DartBridge.ico"; Flags: ignoreversion
Source: "dartbridge.ico"; DestDir: "{app}\windows"; Flags: ignoreversion
Source: "{#W}\python\*"; DestDir: "{app}\python"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{userprograms}\DartBridge\DartBridge"; Filename: "{#Ps}"; Parameters: "{#PsArgs}start.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"; Flags: runminimized
Name: "{userprograms}\DartBridge\{cm:LStop}"; Filename: "{#Ps}"; Parameters: "{#PsArgs}stop.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"; Flags: runminimized
Name: "{userprograms}\DartBridge\{cm:LCon}"; Filename: "{app}\windows\Konsole.cmd"; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"
Name: "{userprograms}\DartBridge\{cm:LBt}"; Filename: "{app}\windows\Bluetooth-Freigabe.cmd"; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"
Name: "{userprograms}\DartBridge\{cm:LTest}"; Filename: "{app}\windows\Bluetooth-Test.cmd"; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"
Name: "{userprograms}\DartBridge\{cm:LUn}"; Filename: "{uninstallexe}"
Name: "{userdesktop}\DartBridge"; Filename: "{#Ps}"; Parameters: "{#PsArgs}start.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"; Flags: runminimized
Name: "{userstartup}\DartBridge"; Filename: "{#Ps}"; Parameters: "{#PsArgs}start.ps1"" -NoBrowser"; WorkingDir: "{app}"; IconFilename: "{app}\DartBridge.ico"; Flags: runminimized; Tasks: autostart

[Run]
Filename: "{cmd}"; Parameters: "/c netsh advfirewall firewall delete rule name=""DartBridge (3190)"" & netsh advfirewall firewall add rule name=""DartBridge (3190)"" dir=in action=allow protocol=TCP localport=3190 profile=private"; \
  Verb: runas; Flags: shellexec waituntilterminated runhidden; Tasks: firewall
Filename: "{#Ps}"; Parameters: "{#PsArgs}start.ps1"""; Description: "{cm:Start}"; Flags: postinstall nowait skipifsilent runhidden

[UninstallRun]
; beendet DartBridge, sichert die Einstellungen nach Dokumente\DartBridge-Einstellungen, entfernt Firewall-Regel und Ordner
Filename: "{#Ps}"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\windows\uninstall.ps1"" -Silent -KeepSettings"; \
  RunOnceId: "DartBridgeUninstall"; Flags: waituntilterminated runhidden

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
// laufendes DartBridge beenden, bevor Dateien ersetzt werden
function PrepareToInstall(var NeedsRestart: Boolean): String;
var R: Integer;
begin
  Exec(ExpandConstant('{#Ps}'), '-NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name like ''python%''\" | Where-Object { $_.CommandLine -match ''-m dartbridge'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Start-Sleep 1"',
       '', SW_HIDE, ewWaitUntilTerminated, R);
  Result := '';
end;

// .venv auf Basis des mitgelieferten Pythons: braucht kein Internet, spätere Pakete landen in .venv
procedure CurStepChanged(CurStep: TSetupStep);
var R: Integer;
begin
  if CurStep = ssPostInstall then begin
    WizardForm.StatusLabel.Caption := CustomMessage('Env');
    if not Exec(ExpandConstant('{app}\python\python.exe'), ExpandConstant('-I -m venv --clear --without-pip --system-site-packages "{app}\.venv"'),
                ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, R) or (R <> 0) then
      SuppressibleMsgBox(CustomMessage('EnvFail'), mbError, MB_OK, IDOK);
  end;
end;
