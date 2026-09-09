unit uSeguridad;

interface

uses
  System.SysUtils,
  Vcl.StdCtrls,
  Vcl.Controls,
  Vcl.ExtCtrls;

type
  TRolUsuario = (rolVisionado, rolAdmin);

var
  UsuarioActual_Rol: TRolUsuario = rolVisionado;

function EsAdministrador: Boolean;
procedure ConfigurarPermisosUI(const Componentes: array of TControl);

implementation

function EsAdministrador: Boolean;
begin
  Result := UsuarioActual_Rol = rolAdmin;
end;

procedure ConfigurarPermisosUI(const Componentes: array of TControl);
var
  I: Integer;
begin
  for I := Low(Componentes) to High(Componentes) do
  begin
    if UsuarioActual_Rol = rolVisionado then
    begin
      if Componentes[I] is TCustomEdit then
        TCustomEdit(Componentes[I]).ReadOnly := True;

      if Componentes[I] is TButton then
        TButton(Componentes[I]).Enabled := False;

      if Componentes[I] is TCustomCheckBox then
        TCustomCheckBox(Componentes[I]).Enabled := False;
    end;
  end;
end;

end.
