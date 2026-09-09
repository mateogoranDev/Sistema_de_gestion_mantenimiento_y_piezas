unit uFormConfiguracionInicial;

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Dialogs,
  Vcl.StdCtrls,
  FireDAC.Comp.Client,
  FireDAC.Stan.Param,
  uDM;

type
  TFormConfiguracionInicial = class(TForm)
  private
    lblTitulo, lblSubtitulo: TLabel;
    lblAdminPass, lblAdminPass2, lblAdminMail: TLabel;
    lblUserPass, lblUserPass2, lblUserMail: TLabel;
    edtAdminPass, edtAdminPass2, edtAdminMail: TEdit;
    edtUserPass, edtUserPass2, edtUserMail: TEdit;
    btnGuardar, btnCancelar: TButton;

    function EmailValido(const AEmail: string): Boolean;
    function GuardarConfiguracion: Boolean;
    procedure btnGuardarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure CrearComponentes;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

constructor TFormConfiguracionInicial.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  CrearComponentes;
end;

procedure TFormConfiguracionInicial.CrearComponentes;
begin
  Caption := 'Configuracion inicial de seguridad';
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  Width := 560;
  Height := 460;
  Font.Name := 'Segoe UI';
  Font.Size := 10;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := Self;
  lblTitulo.Caption := 'Primer inicio: define credenciales';
  lblTitulo.Font.Style := [fsBold];
  lblTitulo.Font.Size := 13;
  lblTitulo.SetBounds(20, 16, 420, 24);

  lblSubtitulo := TLabel.Create(Self);
  lblSubtitulo.Parent := Self;
  lblSubtitulo.Caption := 'Configura contraseña y correo de recuperacion para admin y usuario.';
  lblSubtitulo.SetBounds(20, 44, 500, 20);

  lblAdminPass := TLabel.Create(Self);
  lblAdminPass.Parent := Self;
  lblAdminPass.Caption := 'Contraseña ADMIN:';
  lblAdminPass.SetBounds(20, 86, 200, 20);
  edtAdminPass := TEdit.Create(Self);
  edtAdminPass.Parent := Self;
  edtAdminPass.PasswordChar := '*';
  edtAdminPass.SetBounds(20, 108, 240, 28);

  lblAdminPass2 := TLabel.Create(Self);
  lblAdminPass2.Parent := Self;
  lblAdminPass2.Caption := 'Confirmar ADMIN:';
  lblAdminPass2.SetBounds(280, 86, 200, 20);
  edtAdminPass2 := TEdit.Create(Self);
  edtAdminPass2.Parent := Self;
  edtAdminPass2.PasswordChar := '*';
  edtAdminPass2.SetBounds(280, 108, 240, 28);

  lblAdminMail := TLabel.Create(Self);
  lblAdminMail.Parent := Self;
  lblAdminMail.Caption := 'Correo recuperacion ADMIN:';
  lblAdminMail.SetBounds(20, 146, 220, 20);
  edtAdminMail := TEdit.Create(Self);
  edtAdminMail.Parent := Self;
  edtAdminMail.SetBounds(20, 168, 500, 28);

  lblUserPass := TLabel.Create(Self);
  lblUserPass.Parent := Self;
  lblUserPass.Caption := 'Contraseña USUARIO:';
  lblUserPass.SetBounds(20, 214, 200, 20);
  edtUserPass := TEdit.Create(Self);
  edtUserPass.Parent := Self;
  edtUserPass.PasswordChar := '*';
  edtUserPass.SetBounds(20, 236, 240, 28);

  lblUserPass2 := TLabel.Create(Self);
  lblUserPass2.Parent := Self;
  lblUserPass2.Caption := 'Confirmar USUARIO:';
  lblUserPass2.SetBounds(280, 214, 200, 20);
  edtUserPass2 := TEdit.Create(Self);
  edtUserPass2.Parent := Self;
  edtUserPass2.PasswordChar := '*';
  edtUserPass2.SetBounds(280, 236, 240, 28);

  lblUserMail := TLabel.Create(Self);
  lblUserMail.Parent := Self;
  lblUserMail.Caption := 'Correo recuperacion USUARIO:';
  lblUserMail.SetBounds(20, 274, 220, 20);
  edtUserMail := TEdit.Create(Self);
  edtUserMail.Parent := Self;
  edtUserMail.SetBounds(20, 296, 500, 28);

  btnGuardar := TButton.Create(Self);
  btnGuardar.Parent := Self;
  btnGuardar.Caption := 'Guardar y continuar';
  btnGuardar.Font.Style := [fsBold];
  btnGuardar.Default := True;
  btnGuardar.SetBounds(320, 350, 200, 38);
  btnGuardar.OnClick := btnGuardarClick;

  btnCancelar := TButton.Create(Self);
  btnCancelar.Parent := Self;
  btnCancelar.Caption := 'Cancelar';
  btnCancelar.SetBounds(190, 350, 120, 38);
  btnCancelar.OnClick := btnCancelarClick;
end;

function TFormConfiguracionInicial.EmailValido(const AEmail: string): Boolean;
var
  E: string;
begin
  E := Trim(AEmail);
  Result := (Pos('@', E) > 1) and
            (Pos('.', E) > Pos('@', E) + 1) and
            (Pos(' ', E) = 0);
end;

function TFormConfiguracionInicial.GuardarConfiguracion: Boolean;
var
  Q: TFDQuery;
  AdminPass, UserPass, AdminMail, UserMail: string;
begin
  Result := False;
  AdminPass := Trim(edtAdminPass.Text);
  UserPass := Trim(edtUserPass.Text);
  AdminMail := Trim(edtAdminMail.Text);
  UserMail := Trim(edtUserMail.Text);

  if Length(AdminPass) < 4 then
  begin
    ShowMessage('La contrasena de ADMIN debe tener al menos 4 caracteres.');
    edtAdminPass.SetFocus;
    Exit;
  end;

  if Length(UserPass) < 4 then
  begin
    ShowMessage('La contrasena de USUARIO debe tener al menos 4 caracteres.');
    edtUserPass.SetFocus;
    Exit;
  end;

  if AdminPass <> edtAdminPass2.Text then
  begin
    ShowMessage('La confirmacion de ADMIN no coincide.');
    edtAdminPass2.SetFocus;
    Exit;
  end;

  if UserPass <> edtUserPass2.Text then
  begin
    ShowMessage('La confirmacion de USUARIO no coincide.');
    edtUserPass2.SetFocus;
    Exit;
  end;

  if not EmailValido(AdminMail) then
  begin
    ShowMessage('El correo de recuperacion de ADMIN no es valido.');
    edtAdminMail.SetFocus;
    Exit;
  end;

  if not EmailValido(UserMail) then
  begin
    ShowMessage('El correo de recuperacion de USUARIO no es valido.');
    edtUserMail.SetFocus;
    Exit;
  end;

  Q := TFDQuery.Create(nil);
  try
    Q.Connection := dmDatos.Conexion;

    Q.SQL.Text :=
      'UPDATE Usuarios ' +
      'SET Password = :p, EmailRecuperacion = :e, Rol = ''ADMIN'' ' +
      'WHERE LOWER(TRIM(NombreUsuario)) = ''admin''';
    Q.ParamByName('p').AsString := AdminPass;
    Q.ParamByName('e').AsString := AdminMail;
    Q.ExecSQL;

    Q.SQL.Text :=
      'UPDATE Usuarios ' +
      'SET Password = :p, EmailRecuperacion = :e, Rol = ''USER'' ' +
      'WHERE LOWER(TRIM(NombreUsuario)) = ''usuario''';
    Q.ParamByName('p').AsString := UserPass;
    Q.ParamByName('e').AsString := UserMail;
    Q.ExecSQL;

    Result := True;
  finally
    Q.Free;
  end;
end;

procedure TFormConfiguracionInicial.btnGuardarClick(Sender: TObject);
begin
  if GuardarConfiguracion then
  begin
    ShowMessage('Configuracion inicial guardada correctamente.');
    ModalResult := mrOk;
  end;
end;

procedure TFormConfiguracionInicial.btnCancelarClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

end.
