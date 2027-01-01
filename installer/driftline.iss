; Driftline Windows desktop installer (Inno Setup 6).
;
; Pass /DAppVersion=<version> and /DOutputBaseFilename=<name> from ISCC:
;   ISCC.exe /DAppVersion=1.4.0 /DOutputBaseFilename=Driftline-win-v1.4.0-windows-x64-setup installer\driftline.iss
;
; OutputBaseFilename excludes the .exe extension; Inno Setup appends it.
; The [Files] entry bundles the complete Flutter Release folder, including
; optional VC++ runtime DLLs (msvcp140.dll / vcruntime140*.dll) if present.

#ifndef AppVersion
  #define AppVersion "0.1.4"
#endif

#ifndef OutputBaseFilename
  #define OutputBaseFilename "Driftline-win-v" + AppVersion + "-windows-x64-setup"
#endif

#ifndef ReleaseDir
  #define ReleaseDir "..\build\windows\x64\runner\Release"
#endif

[Setup]
AppId={{8F3E4A2C-D9F1-4E9A-A6C5-2B9D0E7F3A11}
AppName=Driftline
AppVersion={#AppVersion}
AppVerName=Driftline {#AppVersion}
AppPublisher=Driftline
AppPublisherURL=https://github.com/bdiptesh99/Driftline
AppSupportURL=https://github.com/bdiptesh99/Driftline/issues
AppUpdatesURL=https://github.com/bdiptesh99/Driftline/releases
DefaultDirName={autopf}\Driftline
DefaultGroupName=Driftline
DisableProgramGroupPage=yes
AllowNoIcons=yes
LicenseFile=..\LICENSE
OutputDir=..\build\windows
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\driftline.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=admin

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Driftline"; Filename: "{app}\driftline.exe"
Name: "{autodesktop}\Driftline"; Filename: "{app}\driftline.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\driftline.exe"; Description: "{cm:LaunchProgram,Driftline}"; Flags: nowait postinstall skipifsilent
