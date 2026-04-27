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
    btnEntrar: TButton;

    procedure btnEntrarClick(Sender: TObject);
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
  Self.Width := 300;
  Self.Height := 260;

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
  btnEntrar.SetBounds(40, 170, 210, 40);
  btnEntrar.OnClick := btnEntrarClick;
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

end.
