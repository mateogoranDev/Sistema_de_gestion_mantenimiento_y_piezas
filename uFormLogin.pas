unit uFormLogin;

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Variants,
  System.Classes,
  System.Hash,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Dialogs,
  Vcl.StdCtrls,
  FireDAC.Comp.Client,
  Data.DB,
  FireDAC.Stan.Param,
  uSeguridad,
  uDM;

type
  TFormLogin = class(TForm)
  private
    lblUsuario, lblPassword: TLabel;
    edtUsuario: TEdit;
    edtPassword: TEdit;
    btnEntrar: TButton;

    procedure CrearComponentes;
  protected
    procedure btnEntrarClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  FormLogin: TFormLogin;

implementation

{$R *.dfm}

{ TFormLogin }

constructor TFormLogin.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Position := poScreenCenter;
  BorderStyle := bsDialog;
  Caption := 'Iniciar Sesión';
  Width := 300;
  Height := 220;

  CrearComponentes;
end;

procedure TFormLogin.CrearComponentes;
begin
  lblUsuario := TLabel.Create(Self);
  lblUsuario.Parent := Self;
  lblUsuario.Left := 30;
  lblUsuario.Top := 20;
  lblUsuario.Caption := 'Usuario:';

  edtUsuario := TEdit.Create(Self);
  edtUsuario.Parent := Self;
  edtUsuario.Left := 30;
  edtUsuario.Top := 38;
  edtUsuario.Width := 220;

  lblPassword := TLabel.Create(Self);
  lblPassword.Parent := Self;
  lblPassword.Left := 30;
  lblPassword.Top := 70;
  lblPassword.Caption := 'Contraseña:';

  edtPassword := TEdit.Create(Self);
  edtPassword.Parent := Self;
  edtPassword.Left := 30;
  edtPassword.Top := 88;
  edtPassword.Width := 220;
  edtPassword.PasswordChar := '*';

  btnEntrar := TButton.Create(Self);
  btnEntrar.Parent := Self;
  btnEntrar.Left := 90;
  btnEntrar.Top := 130;
  btnEntrar.Width := 100;
  btnEntrar.Caption := 'Entrar';
  btnEntrar.Default := True;
  btnEntrar.OnClick := btnEntrarClick;
end;

procedure TFormLogin.btnEntrarClick(Sender: TObject);
var
  Q: TFDQuery;
begin

  if Trim(edtUsuario.Text) = '' then
  begin
    ShowMessage('Debe introducir un usuario.');
    edtUsuario.SetFocus;
    Exit;
  end;

  if Trim(edtPassword.Text) = '' then
  begin
    ShowMessage('Debe introducir una contraseña.');
    edtPassword.SetFocus;
    Exit;
  end;

  Q := TFDQuery.Create(nil);

  try

    Q.Connection := dmDatos.Conexion;

    Q.SQL.Text :=
      'SELECT Rol ' +
      'FROM Usuarios ' +
      'WHERE NombreUsuario=:U ' +
      'AND Password=:P ' +
      'AND Activo=1';

    Q.ParamByName('U').AsString := Trim(edtUsuario.Text);
    Q.ParamByName('P').AsString :=
      THashSHA2.GetHashString(
        Trim(edtPassword.Text),
        THashSHA2.TSHA2Version.SHA256);

    Q.Open;

    if Q.IsEmpty then
    begin
      ShowMessage('Usuario o contraseña incorrectos.');
      edtPassword.Clear;
      edtPassword.SetFocus;
      Exit;
    end;

    if SameText(Q.FieldByName('Rol').AsString, 'ADMIN') then
      UsuarioActual_Rol := rolAdmin
    else
      UsuarioActual_Rol := rolVisionado;

    // Guardamos la fecha del último acceso para tener un dato básico
    // de control de uso de la aplicación.
    Q.Close;
    Q.SQL.Text := 'UPDATE Usuarios SET UltimoAcceso = CURRENT_TIMESTAMP WHERE NombreUsuario = :U';
    Q.ParamByName('U').AsString := Trim(edtUsuario.Text);
    Q.ExecSQL;

    ModalResult := mrOk;

  finally
    Q.Free;
  end;

end;

end.
