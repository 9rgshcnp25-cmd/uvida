[Setup]
AppName=UVIDA
AppVersion=1.0.0
AppPublisher=UVIDA - Pastor Uriel Campos
DefaultDirName={autopf}\UVIDA
DefaultGroupName=UVIDA
OutputDir=build\windows\instalador
OutputBaseFilename=UVIDA-Setup-1.0.0
Compression=lzma
SolidCompression=yes
WizardStyle=modern
SetupIconFile=windows\runner\resources\app_icon.ico

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "build\windows\x64\runner\Release\uvida.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; NOTE: No use "Flags: ignoreversion" en archivos compartidos del sistema

[Icons]
Name: "{group}\UVIDA"; Filename: "{app}\uvida.exe"
Name: "{group}\Desinstalar UVIDA"; Filename: "{uninstallexe}"
Name: "{autodesktop}\UVIDA"; Filename: "{app}\uvida.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\uvida.exe"; Description: "{cm:LaunchProgram,UVIDA}"; Flags: nowait postinstall skipifsilent
