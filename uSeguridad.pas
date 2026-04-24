unit uSeguridad;

interface

uses
  System.SysUtils, Vcl.StdCtrls, Vcl.Controls, Vcl.ExtCtrls;

type
  TRolUsuario = (rolVisionado, rolAdmin);

var
  // Variable global que guardará el rol tras el Login
  UsuarioActual_Rol: TRolUsuario = rolVisionado;

procedure ConfigurarPermisosUI(const Componentes: array of TControl);

implementation

procedure ConfigurarPermisosUI(const Componentes: array of TControl);
var
  i: Integer;
begin
  for i := Low(Componentes) to High(Componentes) do
  begin
    // Si el usuario es de solo visionado...
    if UsuarioActual_Rol = rolVisionado then
    begin
      // Bloqueamos Edits y Memos
      if Componentes[i] is TCustomEdit then
        TCustomEdit(Componentes[i]).ReadOnly := True;

      // Desactivamos Botones de acción (Guardar, Eliminar)
      if Componentes[i] is TButton then
        TButton(Componentes[i]).Enabled := False;

      // Bloqueamos Checkboxes o RadioGroups
      if Componentes[i] is TCustomCheckBox then
        TCustomCheckBox(Componentes[i]).Enabled := False;
    end;
  end;
end;

end.
