unit uFormLogin;

interface

uses
  Winapi.Windows, System.SysUtils, System.Variants, System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, Data.DB,
  FireDAC.Comp.Client, FireDAC.Stan.Param, uDM;

type
  TFormLogin = class(TForm)
  private
    { Componentes declarados como campos de clase }
    lblUsuario, lblPassword: TLabel;
    edtUsuario: TEdit;
    edtPassword: TEdit;
    btnEntrar, btnRecuperar: TButton;

    procedure btnEntrarClick(Sender: TObject);
    procedure btnRecuperarClick(Sender: TObject);
    procedure CrearComponentes;
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  FormLogin: TFormLogin;
  EsAdmin: Boolean;

implementation

constructor TFormLogin.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  CrearComponentes;
end;

procedure TFormLogin.CrearComponentes;
begin
  { Configuración del Formulario }
  Self.Caption := 'Acceso al Sistema';
  Self.BorderStyle := bsDialog;
  Self.Position := poScreenCenter;
  Self.Width := 320;
  Self.Height := 330;

  lblUsuario := TLabel.Create(Self);
  lblUsuario.Parent := Self;
  lblUsuario.Caption := 'Usuario:';
  lblUsuario.SetBounds(40, 30, 210, 20);

  edtUsuario := TEdit.Create(Self);
  edtUsuario.Parent := Self;
  edtUsuario.SetBounds(40, 50, 210, 25);

  lblPassword := TLabel.Create(Self);
  lblPassword.Parent := Self;
  lblPassword.Caption := 'Contraseña:';
  lblPassword.SetBounds(40, 95, 210, 20);

  edtPassword := TEdit.Create(Self);
  edtPassword.Parent := Self;
  edtPassword.PasswordChar := '*';
  edtPassword.SetBounds(40, 115, 210, 25);

  btnEntrar := TButton.Create(Self);
  btnEntrar.Parent := Self;
  btnEntrar.Caption := 'ENTRAR';
  btnEntrar.Default := True;
  btnEntrar.SetBounds(40, 170, 230, 36);
  btnEntrar.OnClick := btnEntrarClick;

  btnRecuperar := TButton.Create(Self);
  btnRecuperar.Parent := Self;
  btnRecuperar.Caption := 'Recuperar contraseña';
  btnRecuperar.SetBounds(40, 215, 230, 30);
  btnRecuperar.OnClick := btnRecuperarClick;
end;

procedure TFormLogin.btnEntrarClick(Sender: TObject);
var
  qry: TFDQuery;
  Usuario: string;
begin
  if not Assigned(dmDatos) then Exit;

  Usuario := Trim(edtUsuario.Text);
  if Usuario = '' then
  begin
    ShowMessage('Introduce un nombre de usuario.');
    edtUsuario.SetFocus;
    Exit;
  end;

  qry := TFDQuery.Create(nil);
  try
    qry.Connection := dmDatos.Conexion;
    qry.SQL.Text := 'SELECT Rol FROM Usuarios WHERE NombreUsuario = :u AND Password = :p';
    qry.ParamByName('u').AsString := Usuario;
    qry.ParamByName('p').AsString := edtPassword.Text;
    qry.Open;

    if not qry.IsEmpty then
    begin
      EsAdmin := (qry.FieldByName('Rol').AsString = 'ADMIN');
      Self.ModalResult := mrOk;
    end
    else
      ShowMessage('Acceso denegado: Usuario o contraseña incorrectos');
  finally
    qry.Free;
  end;
end;

procedure TFormLogin.btnRecuperarClick(Sender: TObject);
var
  Qry: TFDQuery;
  Usuario, Email, NuevaPass, Confirmacion: string;
  UsuarioID: Integer;
begin
  if not InputQuery('Recuperar contraseña', 'Usuario (admin/usuario):', Usuario) then Exit;
  Usuario := Trim(Usuario);
  if Usuario = '' then Exit;

  if not InputQuery('Recuperar contraseña', 'Correo de recuperación:', Email) then Exit;
  Email := Trim(Email);
  if Email = '' then Exit;

  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := dmDatos.Conexion;

    // Al usar COALESCE aseguramos que si el campo es NULL en la BD se transforme en texto vacío '' y no rompa la comparación
    Qry.SQL.Text :=
      'SELECT ID FROM Usuarios ' +
      'WHERE LOWER(TRIM(NombreUsuario)) = LOWER(TRIM(:u)) ' +
      '  AND LOWER(TRIM(COALESCE(EmailRecuperacion, ''''))) = LOWER(TRIM(:e))';

    Qry.ParamByName('u').AsString := Usuario;
    Qry.ParamByName('e').AsString := Email;
    Qry.Open;

    if Qry.IsEmpty then
    begin
      ShowMessage('No coincide el usuario con el correo de recuperación registrado.');
      Exit;
    end;

    UsuarioID := Qry.FieldByName('ID').AsInteger;
    Qry.Close;

    // Solicitar nueva contraseña
    if not InputQuery('Recuperar contraseña', 'Nueva contraseña:', NuevaPass) then Exit;
    NuevaPass := Trim(NuevaPass);
    if Length(NuevaPass) < 4 then
    begin
      ShowMessage('La nueva contraseña debe tener al menos 4 caracteres.');
      Exit;
    end;

    if not InputQuery('Recuperar contraseña', 'Confirmar nueva contraseña:', Confirmacion) then Exit;
    if NuevaPass <> Confirmacion then
    begin
      ShowMessage('La confirmación no coincide.');
      Exit;
    end;

    // Actualizamos contraseña utilizando el ID localizado
    Qry.SQL.Text := 'UPDATE Usuarios SET Password = :p WHERE ID = :id';
    Qry.ParamByName('p').AsString := NuevaPass;
    Qry.ParamByName('id').AsInteger := UsuarioID;
    Qry.ExecSQL;

    ShowMessage('Contraseña actualizada correctamente.');

  finally
    Qry.Free;
  end;
end;

end.
