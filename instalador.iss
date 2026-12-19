[Setup]
AppName=UVIDA
AppVersion=1.0
AppPublisher=UVIDA
DefaultDirName={autopf}\UVIDA
DefaultGroupName=UVIDA
OutputDir=installer
OutputBaseFilename=UVIDA-Setup
SetupIconFile=uvida.ico
UninstallDisplayIcon={app}\uvida.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "Crear icono en el Escritorio"; GroupDescription: "Iconos:"

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\UVIDA"; Filename: "{app}\uvida.exe"
Name: "{commondesktop}\UVIDA"; Filename: "{app}\uvida.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\uvida.exe"; Description: "Abrir UVIDA"; Flags: nowait postinstall skipifsilent