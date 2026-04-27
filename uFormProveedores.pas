unit uFormProveedores;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.DBGrids, Vcl.Grids, Data.DB, FireDAC.Comp.Client, FireDAC.Stan.Param, uDM, uFormLogin;

type
  TFormProveedores = class(TForm)
  private
    FIDSeleccionado: Integer;

    { Componentes }
    edtBuscar: TEdit;
    edtNombre, edtDireccion, edtTelefono, edtMail, edtEspecialidad: TEdit;
    memoObservaciones: TMemo;
    gridProveedores: TDBGrid;
    dsProveedores: TDataSource;
    qryProveedores: TFDQuery;
    btnGuardar, btnNuevo, btnBorrar: TButton;

    procedure CrearComponentes;
    procedure RefrescarTabla;
    procedure btnGuardarClick(Sender: TObject);
    procedure gridProveedoresDblClick(Sender: TObject);
    procedure btnNuevoClick(Sender: TObject);
    procedure btnBorrarClick(Sender: TObject);
    procedure edtBuscarChange(Sender: TObject);
    procedure LimpiarFormulario;
    procedure AplicarPermisos;
    function EmailValido(const AEmail: string): Boolean;
    function TelefonoValido(const ATelefono: string): Boolean;
    function FormularioTieneCambios: Boolean;
    function ConfirmarLimpiarFormulario: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

function TextoNormalizado(const Valor: string): string;
begin
  Result := Trim(Valor);
end;

constructor TFormProveedores.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  FIDSeleccionado := 0;
  CrearComponentes;
  AplicarPermisos;
end;

procedure TFormProveedores.CrearComponentes;
var
  lbl, lblTitulo, lblSubtitulo: TLabel;
  pnlCabecera, pnlFormulario, pnlBusqueda: TPanel;
begin
  Self.Caption := 'Gestión de Proveedores';
  Self.Width := 900;
  Self.Height := 790;
  Self.Position := poScreenCenter;
  Self.Color := $00F5F7FA;
  Self.Font.Name := 'Segoe UI';
  Self.Font.Size := 10;
  Self.DoubleBuffered := True;

  pnlCabecera := TPanel.Create(Self);
  pnlCabecera.Parent := Self;
  pnlCabecera.Align := alTop;
  pnlCabecera.Height := 82;
  pnlCabecera.BevelOuter := bvNone;
  pnlCabecera.Color := $00E7EEF7;
  pnlCabecera.ParentBackground := False;
  pnlCabecera.BorderWidth := 1;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := pnlCabecera;
  lblTitulo.Caption := 'Gestión de proveedores';
  lblTitulo.Font.Name := 'Segoe UI Semibold';
  lblTitulo.Font.Size := 17;
  lblTitulo.Font.Color := $00303B52;
  lblTitulo.SetBounds(20, 10, 340, 32);

  lblSubtitulo := TLabel.Create(Self);
  lblSubtitulo.Parent := pnlCabecera;
  lblSubtitulo.Caption := 'Contactos, especialidades y soporte de compras';
  lblSubtitulo.Font.Name := 'Segoe UI';
  lblSubtitulo.Font.Size := 10;
  lblSubtitulo.Font.Color := $00657589;
  lblSubtitulo.SetBounds(22, 44, 360, 22);

  pnlFormulario := TPanel.Create(Self);
  pnlFormulario.Parent := Self;
  pnlFormulario.SetBounds(20, 102, 860, 250);
  pnlFormulario.BevelOuter := bvNone;
  pnlFormulario.Color := clWhite;
  pnlFormulario.ParentBackground := False;
  pnlFormulario.BorderWidth := 1;

  pnlBusqueda := TPanel.Create(Self);
  pnlBusqueda.Parent := Self;
  pnlBusqueda.SetBounds(20, 442, 860, 72);
  pnlBusqueda.BevelOuter := bvNone;
  pnlBusqueda.Color := $00EDF3F8;
  pnlBusqueda.ParentBackground := False;
  pnlBusqueda.BorderWidth := 1;

  { --- 1. PRIMERO CREAMOS LOS OBJETOS DE DATOS --- }
  qryProveedores := TFDQuery.Create(Self);
  qryProveedores.Connection := dmDatos.Conexion;

  dsProveedores := TDataSource.Create(Self);
  dsProveedores.DataSet := qryProveedores;

  { --- 2. LUEGO LOS COMPONENTES VISUALES --- }
  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Nombre:'; lbl.SetBounds(20, 18, 120, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtNombre := TEdit.Create(Self); edtNombre.Parent := pnlFormulario; edtNombre.SetBounds(20, 40, 260, 28);
  edtNombre.MaxLength := 100;
  edtNombre.Ctl3D := False;

  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Teléfono:'; lbl.SetBounds(300, 18, 100, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtTelefono := TEdit.Create(Self); edtTelefono.Parent := pnlFormulario; edtTelefono.SetBounds(300, 40, 180, 28);
  edtTelefono.MaxLength := 30;
  edtTelefono.Ctl3D := False;

  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Email:'; lbl.SetBounds(20, 80, 100, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtMail := TEdit.Create(Self); edtMail.Parent := pnlFormulario; edtMail.SetBounds(20, 102, 260, 28);
  edtMail.MaxLength := 120;
  edtMail.Ctl3D := False;

  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Especialidad:'; lbl.SetBounds(300, 80, 100, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtEspecialidad := TEdit.Create(Self); edtEspecialidad.Parent := pnlFormulario; edtEspecialidad.SetBounds(300, 102, 260, 28);
  edtEspecialidad.MaxLength := 80;
  edtEspecialidad.Ctl3D := False;

  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Dirección:'; lbl.SetBounds(20, 142, 100, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtDireccion := TEdit.Create(Self); edtDireccion.Parent := pnlFormulario; edtDireccion.SetBounds(20, 164, 540, 28);
  edtDireccion.MaxLength := 180;
  edtDireccion.Ctl3D := False;

  lbl := TLabel.Create(Self); lbl.Parent := pnlFormulario; lbl.Caption := 'Observaciones:'; lbl.SetBounds(580, 18, 120, 20);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  memoObservaciones := TMemo.Create(Self); memoObservaciones.Parent := pnlFormulario; memoObservaciones.SetBounds(580, 40, 260, 152);
  memoObservaciones.Ctl3D := False;
  memoObservaciones.Color := $00FCFCFC;

  btnGuardar := TButton.Create(Self);
  btnGuardar.Parent := Self;
  btnGuardar.Caption := 'Guardar proveedor';
  btnGuardar.SetBounds(20, 374, 180, 40);
  btnGuardar.OnClick := btnGuardarClick;
  btnGuardar.Font.Style := [fsBold];
  btnGuardar.Default := True;

  btnNuevo := TButton.Create(Self);
  btnNuevo.Parent := Self;
  btnNuevo.Caption := 'Nuevo';
  btnNuevo.SetBounds(214, 374, 120, 40);
  btnNuevo.OnClick := btnNuevoClick;
  btnNuevo.Font.Style := [fsBold];

  btnBorrar := TButton.Create(Self);
  btnBorrar.Parent := Self;
  btnBorrar.Caption := 'Borrar';
  btnBorrar.SetBounds(348, 374, 120, 40);
  btnBorrar.OnClick := btnBorrarClick;
  btnBorrar.Font.Style := [fsBold];

  lbl := TLabel.Create(Self); lbl.Parent := pnlBusqueda; lbl.Caption := 'Buscar proveedor:'; lbl.SetBounds(16, 8, 180, 22);
  lbl.Font.Style := [fsBold]; lbl.Font.Color := $00404B5A;
  edtBuscar := TEdit.Create(Self); edtBuscar.Parent := pnlBusqueda; edtBuscar.SetBounds(16, 30, 340, 30);
  edtBuscar.OnChange := edtBuscarChange;
  edtBuscar.Ctl3D := False;

  gridProveedores := TDBGrid.Create(Self);
  gridProveedores.Parent := Self;
  gridProveedores.DataSource := dsProveedores;
  gridProveedores.SetBounds(20, 530, 860, 220);
  gridProveedores.Options := gridProveedores.Options + [dgRowSelect];
  gridProveedores.ReadOnly := True;
  gridProveedores.OnDblClick := gridProveedoresDblClick;
  gridProveedores.TitleFont.Style := [fsBold];
  gridProveedores.Font.Name := 'Segoe UI';
  gridProveedores.Font.Size := 9;
  gridProveedores.Ctl3D := False;
  gridProveedores.Color := $00FCFCFC;
  gridProveedores.FixedColor := $00E7EEF7;
  gridProveedores.DrawingStyle := gdsGradient;

  RefrescarTabla;
end;

procedure TFormProveedores.RefrescarTabla;
begin
  qryProveedores.Close;
  qryProveedores.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) as Nombre, ' + // CAST a VARCHAR fuerza al Grid a mostrarlo
    'CAST(Telefono AS VARCHAR(20)) as Telefono, ' +
    'CAST(Especialidad AS VARCHAR(50)) as Especialidad ' +
    'FROM Proveedores ' +
    'WHERE Nombre LIKE :busc OR Telefono LIKE :busc OR Especialidad LIKE :busc ' +
    'ORDER BY Nombre';
  qryProveedores.ParamByName('busc').AsString := '%' + TextoNormalizado(edtBuscar.Text) + '%';
  qryProveedores.Open;
end;

function TFormProveedores.EmailValido(const AEmail: string): Boolean;
var
  Email: string;
begin
  Email := TextoNormalizado(AEmail);
  Result := (Email = '') or
            ((Pos('@', Email) > 1) and
             (Pos('.', Email) > Pos('@', Email) + 1) and
             (Pos(' ', Email) = 0));
end;

function TFormProveedores.TelefonoValido(const ATelefono: string): Boolean;
var
  Caracter: Char;
  Telefono: string;
begin
  Telefono := TextoNormalizado(ATelefono);
  Result := True;

  for Caracter in Telefono do
    if not CharInSet(Caracter, ['0'..'9', ' ', '+', '-', '/', '(', ')']) then
      Exit(False);
end;

procedure TFormProveedores.LimpiarFormulario;
begin
  FIDSeleccionado := 0;
  btnGuardar.Caption := 'GUARDAR PROVEEDOR';
  edtNombre.Clear;
  edtTelefono.Clear;
  edtMail.Clear;
  edtEspecialidad.Clear;
  edtDireccion.Clear;
  memoObservaciones.Clear;
  edtNombre.SetFocus;
end;

procedure TFormProveedores.AplicarPermisos;
begin
  edtNombre.ReadOnly := not EsAdmin;
  edtTelefono.ReadOnly := not EsAdmin;
  edtMail.ReadOnly := not EsAdmin;
  edtEspecialidad.ReadOnly := not EsAdmin;
  edtDireccion.ReadOnly := not EsAdmin;
  memoObservaciones.ReadOnly := not EsAdmin;

  btnGuardar.Visible := EsAdmin;
  btnNuevo.Visible := EsAdmin;
  btnBorrar.Visible := EsAdmin;

  if EsAdmin then
    Caption := 'Gestión de Proveedores'
  else
    Caption := 'Gestión de Proveedores - [MODO LECTURA]';
end;

function TFormProveedores.FormularioTieneCambios: Boolean;
begin
  Result :=
    (FIDSeleccionado <> 0) or
    (TextoNormalizado(edtNombre.Text) <> '') or
    (TextoNormalizado(edtTelefono.Text) <> '') or
    (TextoNormalizado(edtMail.Text) <> '') or
    (TextoNormalizado(edtEspecialidad.Text) <> '') or
    (TextoNormalizado(edtDireccion.Text) <> '') or
    (Trim(memoObservaciones.Text) <> '');
end;

function TFormProveedores.ConfirmarLimpiarFormulario: Boolean;
begin
  if not FormularioTieneCambios then
    Exit(True);

  Result := MessageDlg('Se perderán los datos no guardados del proveedor. ¿Quieres limpiar el formulario?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure TFormProveedores.btnGuardarClick(Sender: TObject);
var
  QryValidacion: TFDQuery;
  Nombre, Telefono, Email, Especialidad, Direccion, Observaciones: string;
begin
  if not EsAdmin then
  begin
    ShowMessage('Solo un administrador puede modificar proveedores.');
    Exit;
  end;

  Nombre := TextoNormalizado(edtNombre.Text);
  Telefono := TextoNormalizado(edtTelefono.Text);
  Email := TextoNormalizado(edtMail.Text);
  Especialidad := TextoNormalizado(edtEspecialidad.Text);
  Direccion := TextoNormalizado(edtDireccion.Text);
  Observaciones := Trim(memoObservaciones.Text);

  if Nombre = '' then
  begin
    ShowMessage('El nombre es obligatorio');
    Exit;
  end;

  if not EmailValido(Email) then
  begin
    ShowMessage('Introduce un email válido. Debe contener una @ y no tener espacios.');
    edtMail.SetFocus;
    Exit;
  end;

  if not TelefonoValido(Telefono) then
  begin
    ShowMessage('El teléfono solo puede contener números, espacios y los símbolos + - / ( ).');
    edtTelefono.SetFocus;
    Exit;
  end;

  QryValidacion := TFDQuery.Create(nil);
  try
    try
      QryValidacion.Connection := dmDatos.Conexion;
      QryValidacion.SQL.Text :=
        'SELECT COUNT(*) AS Total ' +
        'FROM Proveedores ' +
        'WHERE ID <> :id AND LOWER(TRIM(Nombre)) = LOWER(TRIM(:nom))';
      QryValidacion.ParamByName('id').AsInteger := FIDSeleccionado;
      QryValidacion.ParamByName('nom').AsString := Nombre;
      QryValidacion.Open;

      if QryValidacion.FieldByName('Total').AsInteger > 0 then
      begin
        ShowMessage('Ya existe un proveedor con ese nombre.');
        edtNombre.SetFocus;
        Exit;
      end;

      QryValidacion.Close;

      if FIDSeleccionado = 0 then
      begin
        QryValidacion.SQL.Text :=
          'INSERT INTO Proveedores (Nombre, Contacto, Telefono, Especialidad, Direccion, Observaciones) ' +
          'VALUES (:nom, :cont, :tel, :esp, :dir, :obs)';
      end
      else
      begin
        QryValidacion.SQL.Text :=
          'UPDATE Proveedores ' +
          'SET Nombre = :nom, Contacto = :cont, Telefono = :tel, Especialidad = :esp, ' +
          '    Direccion = :dir, Observaciones = :obs ' +
          'WHERE ID = :id';
        QryValidacion.ParamByName('id').AsInteger := FIDSeleccionado;
      end;

      QryValidacion.ParamByName('nom').AsString := Nombre;
      QryValidacion.ParamByName('cont').AsString := Email;
      QryValidacion.ParamByName('tel').AsString := Telefono;
      QryValidacion.ParamByName('esp').AsString := Especialidad;
      QryValidacion.ParamByName('dir').AsString := Direccion;
      QryValidacion.ParamByName('obs').AsString := Observaciones;
      QryValidacion.ExecSQL;

      RefrescarTabla;
      ShowMessage('Proveedor guardado correctamente.');
      LimpiarFormulario;
    except
      on E: Exception do ShowMessage('Error al guardar: ' + E.Message);
    end;
  finally
    QryValidacion.Free;
  end;
end;

procedure TFormProveedores.gridProveedoresDblClick(Sender: TObject);
var
  QryDetalle: TFDQuery;
begin
  if qryProveedores.IsEmpty then Exit;

  FIDSeleccionado := qryProveedores.FieldByName('ID').AsInteger;
  QryDetalle := TFDQuery.Create(nil);
  try
    QryDetalle.Connection := dmDatos.Conexion;
    QryDetalle.SQL.Text :=
      'SELECT Nombre, Contacto, Telefono, Especialidad, Direccion, Observaciones ' +
      'FROM Proveedores WHERE ID = :id';
    QryDetalle.ParamByName('id').AsInteger := FIDSeleccionado;
    QryDetalle.Open;

    if not QryDetalle.IsEmpty then
    begin
      edtNombre.Text := QryDetalle.FieldByName('Nombre').AsString;
      edtMail.Text := QryDetalle.FieldByName('Contacto').AsString;
      edtTelefono.Text := QryDetalle.FieldByName('Telefono').AsString;
      edtEspecialidad.Text := QryDetalle.FieldByName('Especialidad').AsString;
      edtDireccion.Text := QryDetalle.FieldByName('Direccion').AsString;
      memoObservaciones.Text := QryDetalle.FieldByName('Observaciones').AsString;
      btnGuardar.Caption := 'ACTUALIZAR PROVEEDOR';
    end;
  finally
    QryDetalle.Free;
  end;
end;

procedure TFormProveedores.btnNuevoClick(Sender: TObject);
begin
  if not ConfirmarLimpiarFormulario then Exit;
  LimpiarFormulario;
end;

procedure TFormProveedores.btnBorrarClick(Sender: TObject);
var
  QryUso, QryBorrar: TFDQuery;
begin
  if not EsAdmin then
  begin
    ShowMessage('Solo un administrador puede borrar proveedores.');
    Exit;
  end;

  if FIDSeleccionado = 0 then
  begin
    ShowMessage('Selecciona un proveedor con doble clic antes de borrarlo.');
    Exit;
  end;

  QryUso := TFDQuery.Create(nil);
  try
    QryUso.Connection := dmDatos.Conexion;
    QryUso.SQL.Text :=
      'SELECT COUNT(*) AS Total FROM Piezas WHERE LOWER(TRIM(Proveedor)) = LOWER(TRIM(:nombre))';
    QryUso.ParamByName('nombre').AsString := TextoNormalizado(edtNombre.Text);
    QryUso.Open;

    if QryUso.FieldByName('Total').AsInteger > 0 then
    begin
      ShowMessage('No se puede borrar este proveedor porque está asignado a una o más piezas.');
      Exit;
    end;
  finally
    QryUso.Free;
  end;

  if MessageDlg('¿Seguro que quieres borrar este proveedor?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  QryBorrar := TFDQuery.Create(nil);
  try
    QryBorrar.Connection := dmDatos.Conexion;
    QryBorrar.SQL.Text := 'DELETE FROM Proveedores WHERE ID = :id';
    QryBorrar.ParamByName('id').AsInteger := FIDSeleccionado;
    QryBorrar.ExecSQL;
  finally
    QryBorrar.Free;
  end;

  RefrescarTabla;
  LimpiarFormulario;
  ShowMessage('Proveedor borrado correctamente.');
end;

procedure TFormProveedores.edtBuscarChange(Sender: TObject);
begin
  RefrescarTabla;
end;

end.
