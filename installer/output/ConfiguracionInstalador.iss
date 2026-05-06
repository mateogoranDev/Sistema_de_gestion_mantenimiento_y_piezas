[Setup]
; --- DATOS DEL PROGRAMA ---
AppName=Proyecto-Mantenimiento
AppVersion=1.0
DefaultDirName={autopf}\Proyecto_Mantenimiento
DefaultGroupName=Proyecto_Mantenimiento
; --- DONDE SE GUARDARÁ EL INSTALADOR
OutputDir=userdocs:Inno Setup Examples Output

[Files]
Source: "C:\Users\informatica2\Desktop\Proyecto_mantenimiento\Win32\Release\Proyecto_mantenimiento.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; CORREGIDO: El nombre del archivo debe coincidir con el de arriba
Name: "{group}\Proyecto Mantenimiento"; Filename: "{app}\Proyecto_mantenimiento.exe"
; CORREGIDO: Añadido .exe al final
Name: "{commondesktop}\Proyecto_Mantenimiento"; Filename: "{app}\Proyecto_mantenimiento.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked