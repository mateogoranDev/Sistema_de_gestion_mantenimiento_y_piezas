                                unit uFormProveedores;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Variants,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Dialogs,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.DBGrids,
  Data.DB,
  FireDAC.Comp.Client,
  uDM;

type
  TFormProveedores = class(TForm)
  private
    { ID para controlar si estamos insertando (0) o editando (>0) }
    FIDSeleccionado: Integer;

    { Componentes }
    edtNombre, edtDireccion, edtTelefono, edtMail, edtEspecialidad: TEdit;
    memoObservaciones: TMemo;
    gridProveedores: TDBGrid;
    dsProveedores: TDataSource;
    qryProveedores: TFDQuery;
    btnGuardar: TButton;

    procedure CrearComponentes;
    procedure RefrescarTabla;
    procedure btnGuardarClick(Sender: TObject);
    procedure gridProveedoresDblClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

constructor TFormProveedores.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);

  FIDSeleccionado := 0;

  CrearComponentes;
end;

procedure TFormProveedores.CrearComponentes;
var
  lbl: TLabel;
begin
  Self.Caption := 'Gestión de Proveedores';
  Self.Width := 500;
  Self.Height := 650;
  Self.Position := poScreenCenter;

  { --- 1. PRIMERO CREAMOS LOS OBJETOS DE DATOS --- }
  qryProveedores := TFDQuery.Create(Self);
  qryProveedores.Connection := dmDatos.Conexion;

  dsProveedores := TDataSource.Create(Self);
  dsProveedores.DataSet := qryProveedores;

  { --- 2. LUEGO LOS COMPONENTES VISUALES --- }
  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Nombre:'; lbl.SetBounds(20, 20, 100, 20);
  edtNombre := TEdit.Create(Self); edtNombre.Parent := Self; edtNombre.SetBounds(20, 40, 200, 25);

  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Teléfono:'; lbl.SetBounds(240, 20, 100, 20);
  edtTelefono := TEdit.Create(Self); edtTelefono.Parent := Self; edtTelefono.SetBounds(240, 40, 200, 25);

  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Email:'; lbl.SetBounds(20, 80, 100, 20);
  edtMail := TEdit.Create(Self); edtMail.Parent := Self; edtMail.SetBounds(20, 100, 200, 25);

  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Especialidad:'; lbl.SetBounds(240, 80, 100, 20);
  edtEspecialidad := TEdit.Create(Self); edtEspecialidad.Parent := Self; edtEspecialidad.SetBounds(240, 100, 200, 25);

  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Dirección:'; lbl.SetBounds(20, 140, 100, 20);
  edtDireccion := TEdit.Create(Self); edtDireccion.Parent := Self; edtDireccion.SetBounds(20, 160, 420, 25);

  lbl := TLabel.Create(Self); lbl.Parent := Self; lbl.Caption := 'Observaciones:'; lbl.SetBounds(20, 200, 100, 20);
  memoObservaciones := TMemo.Create(Self); memoObservaciones.Parent := Self; memoObservaciones.SetBounds(20, 220, 420, 60);

  btnGuardar := TButton.Create(Self);
  btnGuardar.Parent := Self;
  btnGuardar.Caption := 'GUARDAR PROVEEDOR';
  btnGuardar.SetBounds(20, 300, 180, 35);
  btnGuardar.OnClick := btnGuardarClick;

  gridProveedores := TDBGrid.Create(Self);
  gridProveedores.Parent := Self;
  gridProveedores.DataSource := dsProveedores;
  gridProveedores.SetBounds(20, 350, 440, 230);
  gridProveedores.Options := gridProveedores.Options + [dgRowSelect];
  gridProveedores.ReadOnly := True;
  gridProveedores.OnDblClick := gridProveedoresDblClick;

  RefrescarTabla;
end;

procedure TFormProveedores.RefrescarTabla;
begin
  qryProveedores.Close;
  qryProveedores.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) as Nombre, ' +
    'CAST(Telefono AS VARCHAR(20)) as Telefono, ' +
    'CAST(Email AS VARCHAR(100)) as Email, ' +
    'CAST(Especialidad AS VARCHAR(50)) as Especialidad, ' +
    'CAST(Direccion AS VARCHAR(200)) as Direccion, ' +
    'Observaciones ' +
    'FROM Proveedores ORDER BY Nombre';
  qryProveedores.Open;

  // SOLUCIÓN AL ERROR: Ocultamos los campos técnicos desde el DataSet de forma segura
  if not qryProveedores.IsEmpty then
  begin
    qryProveedores.FieldByName('ID').Visible := False;
    qryProveedores.FieldByName('Email').Visible := False;
    qryProveedores.FieldByName('Direccion').Visible := False;
    qryProveedores.FieldByName('Observaciones').Visible := False;
  end;
end;

procedure TFormProveedores.btnGuardarClick(Sender: TObject);
var
  Qry: TFDQuery;
begin
  if Trim(edtNombre.Text) = '' then
  begin
    ShowMessage('El nombre es obligatorio');
    Exit;
  end;

  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := dmDatos.Conexion;

    if FIDSeleccionado = 0 then
    begin
      Qry.SQL.Text :=
        'INSERT INTO Proveedores (Nombre, Telefono, Email, Especialidad, Direccion, Observaciones) ' +
        'VALUES (:nom, :tel, :mail, :esp, :dir, :obs)';
    end
    else
    begin
      Qry.SQL.Text :=
        'UPDATE Proveedores SET Nombre = :nom, Telefono = :tel, Email = :mail, ' +
        'Especialidad = :esp, Direccion = :dir, Observaciones = :obs WHERE ID = :id';
      Qry.ParamByName('id').AsInteger := FIDSeleccionado;
    end;

    Qry.ParamByName('nom').AsString  := Trim(edtNombre.Text);
    Qry.ParamByName('tel').AsString  := Trim(edtTelefono.Text);
    Qry.ParamByName('mail').AsString := Trim(edtMail.Text);
    Qry.ParamByName('esp').AsString  := Trim(edtEspecialidad.Text);
    Qry.ParamByName('dir').AsString  := Trim(edtDireccion.Text);
    Qry.ParamByName('obs').AsString  := Trim(memoObservaciones.Text);
    Qry.ExecSQL;

    RefrescarTabla;
    ShowMessage('Proveedor guardado correctamente.');

    FIDSeleccionado := 0;
    btnGuardar.Caption := 'GUARDAR PROVEEDOR';

    edtNombre.Clear; edtTelefono.Clear; edtMail.Clear;
    edtEspecialidad.Clear; edtDireccion.Clear; memoObservaciones.Clear;
    edtNombre.SetFocus;
  except
    on E: Exception do ShowMessage('Error al guardar: ' + E.Message);
  end;
  Qry.Free;
end;

procedure TFormProveedores.gridProveedoresDblClick(Sender: TObject);
begin
  if qryProveedores.IsEmpty then Exit;

  FIDSeleccionado := qryProveedores.FieldByName('ID').AsInteger;

  edtNombre.Text         := qryProveedores.FieldByName('Nombre').AsString;
  edtTelefono.Text       := qryProveedores.FieldByName('Telefono').AsString;
  edtMail.Text           := qryProveedores.FieldByName('Email').AsString;
  edtEspecialidad.Text   := qryProveedores.FieldByName('Especialidad').AsString;
  edtDireccion.Text      := qryProveedores.FieldByName('Direccion').AsString;
  memoObservaciones.Text := qryProveedores.FieldByName('Observaciones').AsString;

  btnGuardar.Caption := 'ACTUALIZAR PROVEEDOR';
end;

end.
