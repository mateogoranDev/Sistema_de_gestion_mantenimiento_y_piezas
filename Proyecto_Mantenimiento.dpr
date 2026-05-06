program Proyecto_Mantenimiento;

uses
  Vcl.Forms,
  System.SysUtils,
  Vcl.Controls,
  uFormPrincipal in 'uFormPrincipal.pas' {FormPiezas},
  uDM in 'uDM.pas' {dmDatos},
  uFormLogin in 'uFormLogin.pas' {FormLogin},
  uFormProveedores in 'uFormProveedores.pas' {FormProveedores},
  uFormResumen in 'uFormResumen.pas' {FormResumen},
  uFormConfiguracionInicial in 'uFormConfiguracionInicial.pas' {FormConfiguracionInicial};

{$R *.res}

var
  FormConfiguracionInicial: TFormConfiguracionInicial;

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;

  { 1. INICIALIZAR DATOS }
  // Creamos el DataModule primero para que el Login tenga conexión a la DB
  dmDatos := TdmDatos.Create(Application);

  // Configuración obligatoria en primer inicio (cuando admin/usuario no tienen contraseña)
  if dmDatos.RequiereConfiguracionInicial then
  begin
    FormConfiguracionInicial := TFormConfiguracionInicial.Create(nil);
    try
      if FormConfiguracionInicial.ShowModal <> mrOk then
      begin
        Application.Terminate;
        Exit;
      end;
    finally
      FormConfiguracionInicial.Free;
    end;
  end;

  { 2. LANZAR EL LOGIN }
  // IMPORTANTE: Usamos TFormLogin (la clase), no uFormLogin (la unidad)
  FormLogin := TFormLogin.Create(nil);
  try
    // Mostramos el login. Si el usuario pulsa el botón que tiene ModalResult := mrOk...
    if FormLogin.ShowModal = mrOk then
    begin
      { 3. SI EL LOGIN ES CORRECTO, CREAMOS EL PRINCIPAL }
      Application.CreateForm(TFormPiezas, FormPiezas);
  Application.Run;
    end
    else
    begin
      // Si cierran la ventana o fallan, cerramos todo
      Application.Terminate;
    end;
  finally
    // Liberamos la memoria del login
    FormLogin.Free;
  end;
end.
