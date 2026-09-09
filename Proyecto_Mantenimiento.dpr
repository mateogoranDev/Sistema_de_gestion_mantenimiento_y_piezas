program Proyecto_Mantenimiento;

uses
  Vcl.Forms,
  System.SysUtils,
  Vcl.Controls,
  uFormPrincipal in 'uFormPrincipal.pas' {FormPiezas},
  uDM in 'uDM.pas' {dmDatos},
  uFormLogin in 'uFormLogin.pas' {FormLogin},
  uFormProveedores in 'uFormProveedores.pas' {Form1},
  uConstantes in 'uConstantes.pas',
  uFormUsuarios in 'uFormUsuarios.pas';

{$R *.res}

var
  FormLogin: TFormLogin;
  LogueadoCorrectamente: Boolean;

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;

  { 1. INICIALIZAR BASE DE DATOS }
  dmDatos := TdmDatos.Create(Application);

  { 2. LANZAR EL LOGIN DE FORMA CONTROLADA }
  LogueadoCorrectamente := False;
  FormLogin := TFormLogin.Create(nil);
  try
    // Si el usuario se valida con éxito, guardamos el resultado
    if FormLogin.ShowModal = mrOk then
      LogueadoCorrectamente := True;
  finally
    FormLogin.Free; // Liberamos el Login inmediatamente
  end;

  { 3. EVALUAR EL RESULTADO DEL LOGIN }
  if LogueadoCorrectamente then
  begin
    // Si se logueó bien, creamos el formulario principal y arrancamos el ciclo de la app
    Application.CreateForm(TFormPiezas, FormPiezas);
  Application.Run;
  end
  else
  begin
    // Si cancela o cierra el login, destruimos el DataModule y cerramos limpiamente
    dmDatos.Free;
    Application.Terminate;
  end;
end.
