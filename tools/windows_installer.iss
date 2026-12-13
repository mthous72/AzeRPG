; Windows installer for AzeRPG (#319), built with Inno Setup 6.
; tools/check.ps1 -Release runs it after the Windows release build:
;
;   ISCC.exe /DSourceDir=<release folder> /DAppVersion=<x.y.z> /DOutputDir=<folder>
;            /DOutputName=<file name without .exe> tools\windows_installer.iss
;
; It installs for the current user, with no admin rights, into
; %LOCALAPPDATA%\Programs\AzeRPG. A newer version installs over an older one.
; Uninstalling removes the program but never the player's data, which the app
; keeps in %APPDATA%\io.github.mthous72\AzeRPG (%APPDATA%\<CompanyName>\<ProductName>,
; set by client\tool\configure_windows_runner.ps1; #369).

#ifndef SourceDir
  #error Pass /DSourceDir=<the Windows release folder>
#endif
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif
#ifndef OutputName
  #define OutputName "azerpg-windows-setup"
#endif

#define AppName "AzeRPG"
#define AppExe "azerpg_client.exe"

[Setup]
; Never change AppId: Windows uses it to find the installed copy to upgrade.
AppId={{CD7272BC-B0E1-4EF9-8A58-8D3ECA0E3E09}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppName}
AppPublisherURL=https://github.com/mthous72/AzeRPG
VersionInfoVersion={#AppVersion}
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename={#OutputName}
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; The whole release folder: the app, its DLLs, data\ and the bundled runtime.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; An upgrade replaces the app's files; drop the old assets so none linger.
Type: filesandordirs; Name: "{app}\data"

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
