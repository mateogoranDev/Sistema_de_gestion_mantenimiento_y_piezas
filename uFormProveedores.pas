unit uFormProveedores;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.DBGrids, Data.DB, FireDAC.Comp.Client, uDM;

type
  TFormProveedores = class(TForm)
  private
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
    procedure gridProveedoresDblClick(Sender: TObject); // Añadido aquí
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

constructor TFormProveedores.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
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
  btnGuardar.SetBounds(20, 300, 150, 35);
  btnGuardar.OnClick := btnGuardarClick;

  gridProveedores := TDBGrid.Create(Self);
  gridProveedores.Parent := Self;
  gridProveedores.DataSource := dsProveedores;
  gridProveedores.SetBounds(20, 350, 440, 230);
  gridProveedores.Options := gridProveedores.Options + [dgRowSelect];
  gridProveedores.ReadOnly := True;
  gridProveedores.OnDblClick := gridProveedoresDblClick; // Asignado después de crear el grid

  RefrescarTabla;
end;

procedure TFormProveedores.RefrescarTabla;
begin
  qryProveedores.Close;
  qryProveedores.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) as Nombre, ' + // CAST a VARCHAR fuerza al Grid a mostrarlo.
    'CAST(Telefono AS VARCHAR(20)) as Telefono, ' +
    'CAST(Especialidad AS VARCHAR(50)) as Especialidad ' +
    'FROM Proveedores ORDER BY Nombre';
  qryProveedores.Open;
end;

procedure TFormProveedores.btnGuardarClick(Sender: TObject);
begin
  if edtNombre.Text = '' then
  begin
    ShowMessage('El nombre es obligatorio');
    Exit;
  end;

  try
    dmDatos.Conexion.ExecSQL(
      'INSERT INTO Proveedores (Nombre, Contacto, Telefono, Especialidad) ' +
      'VALUES (:nom, :cont, :tel, :esp)',
      [edtNombre.Text, edtMail.Text, edtTelefono.Text, edtEspecialidad.Text]
    );

    RefrescarTabla;
    ShowMessage('Proveedor guardado correctamente.');

    edtNombre.Clear; edtTelefono.Clear; edtMail.Clear;
    edtEspecialidad.Clear; edtDireccion.Clear; memoObservaciones.Clear;
  except
    on E: Exception do ShowMessage('Error al guardar: ' + E.Message);
  end;
end;

procedure TFormProveedores.gridProveedoresDblClick(Sender: TObject);
begin
  if qryProveedores.IsEmpty then Exit;

  // Cargamos los datos de la fila seleccionada en los cuadros de texto
  edtNombre.Text := qryProveedores.FieldByName('Nombre').AsString;
  edtTelefono.Text := qryProveedores.FieldByName('Telefono').AsString;
  edtEspecialidad.Text := qryProveedores.FieldByName('Especialidad').AsString;
  // Añadir el resto de campos si estan incluidos en la SELECT de RefrescarTabla
  //de momento con esto me puede valer.
end;

end.
