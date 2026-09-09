unit uFormUsuarios;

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
  Vcl.DBGrids,
  Data.DB,
  FireDAC.Comp.Client,
  System.Hash,
  uDM;

type
  TFormUsuarios = class(TForm)
  private
    FIDUsuarioSeleccionado: Integer;

    { Componentes Visuales }
    lblUsuario, lblPassword, lblRol: TLabel;
    edtUsuario, edtPassword: TEdit;
    cmbRol: TComboBox;
    btnGuardar, btnBorrar, btnLimpiar, btnCambiarClave: TButton;
    gridUsuarios: TDBGrid;

    dsUsuarios: TDataSource;
    qryUsuarios: TFDQuery;

    procedure CrearComponentes;
    procedure RefrescarTabla;
    procedure ConfigurarColumnasGrid;
    procedure GridGetText(Sender: TField; var Text: string; DisplayText: Boolean);

    { Eventos }
    procedure btnGuardarClick(Sender: TObject);
    procedure btnBorrarClick(Sender: TObject);
    procedure btnLimpiarClick(Sender: TObject);
    procedure btnCambiarClaveClick(Sender: TObject);
    procedure gridUsuariosDblClick(Sender: TObject);

  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  FormUsuarios: TFormUsuarios;

implementation

constructor TFormUsuarios.Create(AOwner: TComponent);
begin
  // Aquí es donde usamos CreateNew en lugar de Create
  inherited CreateNew(AOwner);
  CrearComponentes;
  RefrescarTabla;
end;

procedure TFormUsuarios.CrearComponentes;
begin
  Self.Caption := 'Panel de control - Gestión de usuarios';
  Self.Position := poScreenCenter;
  Self.Width := 550;
  Self.Height := 500;

  qryUsuarios := TFDQuery.Create(Self);
  qryUsuarios.Connection := dmDatos.Conexion;
  dsUsuarios := TDataSource.Create(Self);
  dsUsuarios.DataSet := qryUsuarios;

  // Formulario Izquierda
  lblUsuario := TLabel.Create(Self); lblUsuario.Parent := Self;
  lblUsuario.Caption := 'Nombre de usuario:';
  lblUsuario.SetBounds(20, 20, 150, 20);
  edtUsuario := TEdit.Create(Self); edtUsuario.Parent := Self;
  edtUsuario.SetBounds(20, 40, 180, 25);

  lblPassword := TLabel.Create(Self); lblPassword.Parent := Self;
  lblPassword.Caption := 'Contraseña / Nueva clave:';
  lblPassword.SetBounds(20, 80, 180, 20);
  edtPassword := TEdit.Create(Self); edtPassword.Parent := Self;
  edtPassword.PasswordChar := '*';
  edtPassword.SetBounds(20, 100, 180, 25);

  lblRol := TLabel.Create(Self); lblRol.Parent := Self;
  lblRol.Caption := 'Rol del sistema:';
  lblRol.SetBounds(20, 140, 150, 20);
  cmbRol := TComboBox.Create(Self); cmbRol.Parent := Self;
  cmbRol.Style := csDropDownList;
  cmbRol.Items.Add('ADMIN');
  cmbRol.Items.Add('OPERARIO');
  cmbRol.SetBounds(20, 160, 180, 25);

  // Botones de Acción
  btnGuardar := TButton.Create(Self); btnGuardar.Parent := Self;
  btnGuardar.Caption := 'Añadir / Crear';
  btnGuardar.SetBounds(20, 210, 180, 30);
  btnGuardar.OnClick := btnGuardarClick;

  btnCambiarClave := TButton.Create(Self); btnCambiarClave.Parent := Self;
  btnCambiarClave.Caption := '🔄 Actualizar contraseña';
  btnCambiarClave.SetBounds(20, 245, 180, 30);
  btnCambiarClave.OnClick := btnCambiarClaveClick;
  btnCambiarClave.Enabled := False;

  btnBorrar := TButton.Create(Self); btnBorrar.Parent := Self;
  btnBorrar.Caption := '❌ Eliminar usuario';
  btnBorrar.SetBounds(20, 290, 180, 30);
  btnBorrar.OnClick := btnBorrarClick;

  btnLimpiar := TButton.Create(Self); btnLimpiar.Parent := Self;
  btnLimpiar.Caption := 'Nuevo / Limpiar';
  btnLimpiar.SetBounds(20, 325, 180, 30);
  btnLimpiar.OnClick := btnLimpiarClick;

  // Grid Derecha
  gridUsuarios := TDBGrid.Create(Self); gridUsuarios.Parent := Self;
  gridUsuarios.DataSource := dsUsuarios;
  gridUsuarios.SetBounds(220, 40, 290, 400);
  gridUsuarios.Options := gridUsuarios.Options + [dgRowSelect];
  gridUsuarios.ReadOnly := True;
  gridUsuarios.OnDblClick := gridUsuariosDblClick;
end;

procedure TFormUsuarios.RefrescarTabla;
begin
  qryUsuarios.Close;
  qryUsuarios.SQL.Text := 'SELECT ID, NombreUsuario, Rol, Activo FROM Usuarios ORDER BY ID ASC';
  qryUsuarios.Open;

  // Asignamos el evento de forma clásica
  if qryUsuarios.FindField('NombreUsuario') <> nil then
    qryUsuarios.FieldByName('NombreUsuario').OnGetText := GridGetText;

  if qryUsuarios.FindField('Rol') <> nil then
    qryUsuarios.FieldByName('Rol').OnGetText := GridGetText;

  ConfigurarColumnasGrid;
end;

procedure TFormUsuarios.ConfigurarColumnasGrid;
begin
  if gridUsuarios.Columns.Count >= 3 then
  begin
    gridUsuarios.Columns[0].Width := 30;
    gridUsuarios.Columns[1].Width := 130;
    gridUsuarios.Columns[2].Width := 90;
  end;
end;

procedure TFormUsuarios.btnGuardarClick(Sender: TObject);
var
  Q: TFDQuery;
  HashClave: string;
begin
  if (Trim(edtUsuario.Text) = '') or (Trim(edtPassword.Text) = '') or (cmbRol.ItemIndex = -1) then
  begin
    ShowMessage('Por favor, rellene todos los campos (Usuario, Contraseña y Rol).');
    Exit;
  end;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := dmDatos.Conexion;
    Q.SQL.Text := 'SELECT COUNT(*) FROM Usuarios WHERE UPPER(NombreUsuario) = UPPER(:U)';
    Q.ParamByName('U').AsString := Trim(edtUsuario.Text);
    Q.Open;
    if Q.Fields[0].AsInteger > 0 then
    begin
      ShowMessage('Error: El nombre de usuario ya está registrado.');
      Exit;
    end;
  finally Q.Free; end;

  HashClave := THashSHA2.GetHashString(Trim(edtPassword.Text), THashSHA2.TSHA2Version.SHA256);

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := dmDatos.Conexion;
    Q.SQL.Text := 'INSERT INTO Usuarios (NombreUsuario, Password, Rol, Activo) VALUES (:U, :P, :R, 1)';
    Q.ParamByName('U').AsString := Trim(edtUsuario.Text);
    Q.ParamByName('P').AsString := HashClave;
    Q.ParamByName('R').AsString := cmbRol.Text;
    Q.ExecSQL;

    ShowMessage('Usuario creado correctamente.');
    btnLimpiarClick(nil);
    RefrescarTabla;
  finally Q.Free; end;
end;

procedure TFormUsuarios.btnCambiarClaveClick(Sender: TObject);
var
  Q: TFDQuery;
  HashClave: string;
begin
  if FIDUsuarioSeleccionado = 0 then Exit;
  if Trim(edtPassword.Text) = '' then
  begin
    ShowMessage('Escriba la nueva contraseña en el campo correspondiente.');
    Exit;

  end;

  if MessageDlg('¿Está seguro de cambiar la contraseña a este usuario?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    HashClave := THashSHA2.GetHashString(Trim(edtPassword.Text), THashSHA2.TSHA2Version.SHA256);

    Q := TFDQuery.Create(nil);
    try
      Q.Connection := dmDatos.Conexion;
      Q.SQL.Text := 'UPDATE Usuarios SET Password = :P WHERE ID = :ID';
      Q.ParamByName('P').AsString := HashClave;
      Q.ParamByName('ID').AsInteger := FIDUsuarioSeleccionado;
      Q.ExecSQL;

      ShowMessage('Contraseña actualizada con éxito.');
      btnLimpiarClick(nil);
    finally Q.Free; end;
  end;
end;

procedure TFormUsuarios.gridUsuariosDblClick(Sender: TObject);
begin
  if qryUsuarios.IsEmpty then Exit;

  FIDUsuarioSeleccionado := qryUsuarios.FieldByName('ID').AsInteger;
  edtUsuario.Text := qryUsuarios.FieldByName('NombreUsuario').AsString;
  cmbRol.ItemIndex := cmbRol.Items.IndexOf(qryUsuarios.FieldByName('Rol').AsString);

  edtUsuario.ReadOnly := True;
  edtPassword.Clear;
  btnGuardar.Enabled := False;
  btnCambiarClave.Enabled := True;
end;

procedure TFormUsuarios.btnBorrarClick(Sender: TObject);
var Q: TFDQuery;
begin
  if FIDUsuarioSeleccionado = 0 then
  begin
    ShowMessage('Haga doble clic sobre un usuario en la tabla para seleccionarlo.');
    Exit;
  end;

  if SameText(edtUsuario.Text, 'admin') then
  begin
    ShowMessage('Por seguridad, no se puede eliminar el usuario administrador principal.');
    Exit;
  end;

  if MessageDlg('¿Seguro que desea eliminar al usuario "' + edtUsuario.Text + '"?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Q := TFDQuery.Create(nil);
    try
      Q.Connection := dmDatos.Conexion;
      Q.SQL.Text := 'DELETE FROM Usuarios WHERE ID = :ID';
      Q.ParamByName('ID').AsInteger := FIDUsuarioSeleccionado;
      Q.ExecSQL;

      ShowMessage('Usuario eliminado.');
      btnLimpiarClick(nil);
      RefrescarTabla;
    finally Q.Free; end;
  end;
end;

procedure TFormUsuarios.btnLimpiarClick(Sender: TObject);
begin
  FIDUsuarioSeleccionado := 0;
  edtUsuario.Clear;
  edtUsuario.ReadOnly := False;
  edtPassword.Clear;
  cmbRol.ItemIndex := -1;
  btnGuardar.Enabled := True;
  btnCambiarClave.Enabled := False;
end;


procedure TFormUsuarios.GridGetText(Sender: TField; var Text: string; DisplayText: Boolean);
begin
  if Assigned(Sender) then
    Text := Sender.AsString;
end;


end.
