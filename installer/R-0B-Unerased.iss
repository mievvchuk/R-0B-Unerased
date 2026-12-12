; Установник гри «R-0B: Unerased» (Inno Setup 6).
; Спершу зберіть гру: build\R-0B-Unerased.exe (див. README, «Збірка exe»).
; Потім:  "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" installer\R-0B-Unerased.iss
; Результат: build\R-0B-Unerased-Setup.exe

#define AppName "R-0B: Unerased"
#define AppVersion "1.1.0"
#define AppExe "R-0B-Unerased.exe"
; Назва для папок і ярликів (без двокрапки — Windows її не дозволяє)
#define AppDirName "R-0B Unerased"

[Setup]
; AppId не змінюйте: за ним Windows упізнає гру при оновленні й видаленні
AppId={{0721D6EC-7904-4C62-B3E2-F6FFFAEDA08E}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=mievvchuk
DefaultDirName={autopf}\{#AppDirName}
DefaultGroupName={#AppDirName}
DisableProgramGroupPage=yes
; Можна встановити для себе без прав адміністратора або для всіх користувачів
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\build
OutputBaseFilename=R-0B-Unerased-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
WizardStyle=modern
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Мова майстра — за регіоном Windows: Україна (uk-UA) → українська, будь-який інший → англійська.
; Англійська стоїть першою в [Languages], тому саме вона діє, коли регіон не збігся.
LanguageDetectionMethod=locale
ShowLanguageDialog=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "ukrainian"; MessagesFile: "compiler:Languages\Ukrainian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\build\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppDirName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppDirName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Збереження гри (%APPDATA%\Godot\app_userdata\...) при видаленні не чіпаємо — прогрес лишається.
