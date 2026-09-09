unit uClases;

interface

uses
  System.SysUtils,
  Vcl.StdCtrls,
  Vcl.Controls,
  Vcl.ExtCtrls,
  Vcl.DBGrids,
  uDM;

type
  TRolUsuario = (rolVisionado, rolAdmin);

var
  // Esta será la única variable global de control para todo el proyecto
  UsuarioActual_Rol: TRolUsuario = rolVisionado;

procedure ConfigurarPermisosUI(const Componentes: array of TControl);
function EsAdmin: Boolean;

implementation

// Función auxiliar para verificar si el usuario es administrador
function EsAdmin: Boolean;
begin
  Result := (UsuarioActual_Rol = rolAdmin);
end;

procedure ConfigurarPermisosUI(const Componentes: array of TControl);
var
  i: Integer;
  EsModoLectura: Boolean;
begin
  EsModoLectura := (UsuarioActual_Rol = rolVisionado);

  for i := Low(Componentes) to High(Componentes) do
  begin
    // Si el componente no está asignado en memoria, saltamos al siguiente
    if not Assigned(Componentes[i]) then Continue;

    // 1. Control de Edits, Memos, etc. (Heredan de TCustomEdit)
    if Componentes[i] is TCustomEdit then
      TCustomEdit(Componentes[i]).ReadOnly := EsModoLectura;

    // 2. Control de Botones de acción
    if Componentes[i] is TButton then
      TButton(Componentes[i]).Enabled := not EsModoLectura;

    // 3. Control de CheckBoxes
    if Componentes[i] is TCheckBox then
      TCheckBox(Componentes[i]).Enabled := not EsModoLectura;

    // 4. Control de ComboBoxes (Desplegables)
    if Componentes[i] is TComboBox then
      TComboBox(Componentes[i]).Enabled := not EsModoLectura;

    // 5. MEJORA: Control de Grids (Para evitar interacciones si es visionado)
    if Componentes[i] is TDBGrid then
    begin
      TDBGrid(Componentes[i]).ReadOnly := True; // Siempre lectura en el grid
      // Si es modo lectura, podemos desactivar el Grid para que no dispare el OnDblClick
      if EsModoLectura then
        TDBGrid(Componentes[i]).OnDblClick := nil;
    end;
  end;
end;

end.
