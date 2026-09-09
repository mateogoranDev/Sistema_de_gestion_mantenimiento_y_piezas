unit uDM;

interface

uses
  System.SysUtils,
  System.Classes,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Option,
  FireDAC.Stan.Error,
  FireDAC.UI.Intf,
  FireDAC.Phys.Intf,
  FireDAC.Stan.Def,
  FireDAC.Stan.Pool,
  FireDAC.Stan.Async,
  FireDAC.Phys,
  FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteDef,
  FireDAC.Stan.ExprFuncs,
  FireDAC.Phys.SQLiteWrapper.Stat,
  FireDAC.VCLUI.Wait, Data.DB,
  FireDAC.DApt,
  FireDAC.Comp.Client,
  System.Hash;

type
  // Mantenemos la herencia de TComponent para que no necesite archivo DFM
  TdmDatos = class(TComponent)
  private
    procedure ConfigurarTablas;
    procedure CrearAdministradorInicial;
    function CampoExiste(const Tabla, Campo: string): Boolean;
  public
    Conexion: TFDConnection;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    { Métodos reutilizables para todo el proyecto }
    function EjecutarConsulta(const SQL: string; const Parametros: array of Variant): TFDQuery; overload;
    function EjecutarConsulta(const SQL: string): TFDQuery; overload;
    procedure EjecutarSQL(const SQL: string; const Parametros: array of Variant); overload;
    procedure EjecutarSQL(const SQL: string); overload;
  end;

var
  dmDatos: TdmDatos;

implementation

{ TdmDatos }

constructor TdmDatos.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Conexion := TFDConnection.Create(Self);

  // Configuración limpia de SQLite
  Conexion.Params.DriverID := 'SQLite';
  // La base de datos se guarda junto al ejecutable para no depender de la
  // carpeta desde la que se lance el programa.
  Conexion.Params.Database := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'Almacen.db';
  Conexion.LoginPrompt := False;

  try
    Conexion.Connected := True;

    // Soporte de Claves Foráneas activo inmediatamente
    Conexion.ExecSQL('PRAGMA foreign_keys = ON;');

    // Inicializamos la base de datos de manera limpia
    ConfigurarTablas;
    CrearAdministradorInicial;
  except
    on E: Exception do
      raise Exception.Create('Error de base de datos: ' + E.Message);
  end;
end;

destructor TdmDatos.Destroy;
begin
  if Assigned(Conexion) then
  begin
    Conexion.Connected := False;
    Conexion.Free;
  end;
  inherited Destroy;
end;

procedure TdmDatos.ConfigurarTablas;
begin
  // Las tablas se crean si es una instalación nueva.
  // Si ya existe una base de datos de una versión anterior, añadimos solo
  // los campos que faltan. Así no se pierden los datos del usuario.

  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Usuarios (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT,' +
    'NombreUsuario TEXT NOT NULL UNIQUE,' +
    'Password TEXT NOT NULL,' +
    'Rol TEXT NOT NULL,' +
    'Activo INTEGER NOT NULL DEFAULT 1,' +
    'FechaCreacion DATETIME DEFAULT CURRENT_TIMESTAMP,' +
    'UltimoAcceso DATETIME)'
  );

  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Proveedores (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'Nombre TEXT, Telefono TEXT, Email TEXT, Especialidad TEXT, ' +
    'Direccion TEXT, Observaciones TEXT)'
  );

  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Piezas (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'Nombre TEXT NOT NULL, Referencia TEXT, Medidas TEXT, ' +
    'Cantidad INTEGER NOT NULL DEFAULT 1, StockMinimo INTEGER NOT NULL DEFAULT 0, ' +
    'Estado TEXT, Proveedor TEXT, Observaciones TEXT, FechaCompra DATETIME, ' +
    'Foto1 BLOB, Foto2 BLOB, Foto3 BLOB)'
  );

  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Historial (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ID_Pieza INTEGER, Tipo TEXT, ' +
    'Fecha DATETIME, Detalles TEXT, ' +
    'FOREIGN KEY(ID_Pieza) REFERENCES Piezas(ID))'
  );

  // Migración sencilla de bases de datos antiguas.
  if not CampoExiste('Usuarios', 'Activo') then
    Conexion.ExecSQL('ALTER TABLE Usuarios ADD COLUMN Activo INTEGER NOT NULL DEFAULT 1');
  if not CampoExiste('Usuarios', 'FechaCreacion') then
    Conexion.ExecSQL('ALTER TABLE Usuarios ADD COLUMN FechaCreacion DATETIME');
  if not CampoExiste('Usuarios', 'UltimoAcceso') then
    Conexion.ExecSQL('ALTER TABLE Usuarios ADD COLUMN UltimoAcceso DATETIME');
  if not CampoExiste('Proveedores', 'Email') then
    Conexion.ExecSQL('ALTER TABLE Proveedores ADD COLUMN Email TEXT');
  if not CampoExiste('Piezas', 'Cantidad') then
    Conexion.ExecSQL('ALTER TABLE Piezas ADD COLUMN Cantidad INTEGER NOT NULL DEFAULT 1');
  if not CampoExiste('Piezas', 'StockMinimo') then
    Conexion.ExecSQL('ALTER TABLE Piezas ADD COLUMN StockMinimo INTEGER NOT NULL DEFAULT 0');
end;

function TdmDatos.CampoExiste(const Tabla, Campo: string): Boolean;
var
  Q: TFDQuery;
begin
  Result := False;
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.SQL.Text := 'PRAGMA table_info(' + Tabla + ')';
    Q.Open;
    while not Q.Eof do
    begin
      if SameText(Q.FieldByName('name').AsString, Campo) then
      begin
        Result := True;
        Break;
      end;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TdmDatos.CrearAdministradorInicial;
var
  Q: TFDQuery;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.SQL.Text := 'SELECT COUNT(*) FROM Usuarios';
    Q.Open;

    if Q.Fields[0].AsInteger = 0 then
    begin
      Q.Close;
      Q.SQL.Text :=
        'INSERT INTO Usuarios (NombreUsuario, Password, Rol, Activo, FechaCreacion) ' +
        'VALUES (:U, :P, :R, 1, CURRENT_TIMESTAMP)';

      // Usuario inicial para poder entrar en una instalación nueva.
      // Se puede cambiar desde Gestión de usuarios.
      Q.ParamByName('U').AsString := 'admin';
      Q.ParamByName('P').AsString := THashSHA2.GetHashString('admin', THashSHA2.TSHA2Version.SHA256);
      Q.ParamByName('R').AsString := 'ADMIN';
      Q.ExecSQL;
    end
    else
    begin
      // Algunas versiones antiguas tenían el usuario creado pero sin clave.
      // Lo dejamos operativo para no bloquear la aplicación.
      Q.Close;
      Q.SQL.Text :=
        'UPDATE Usuarios SET Password=:P, Rol=''ADMIN'', Activo=1 ' +
        'WHERE LOWER(TRIM(NombreUsuario))=''admin'' AND (Password IS NULL OR Password='''')';
      Q.ParamByName('P').AsString := THashSHA2.GetHashString('admin', THashSHA2.TSHA2Version.SHA256);
      Q.ExecSQL;
    end;
  finally
    Q.Free;
  end;
end;

{ ============================================================================
  MÉTODOS GLOBALES DE AYUDA (Reutilizables desde cualquier formulario)
  ============================================================================ }

function TdmDatos.EjecutarConsulta(const SQL: string): TFDQuery;
begin
  Result := EjecutarConsulta(SQL, []);
end;

function TdmDatos.EjecutarConsulta(const SQL: string; const Parametros: array of Variant): TFDQuery;
var
  I: Integer;
begin
  Result := TFDQuery.Create(nil);
  try
    Result.Connection := Conexion;
    Result.SQL.Text := SQL;

    for I := 0 to Length(Parametros) - 1 do
      Result.Params[I].Value := Parametros[I];

    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

procedure TdmDatos.EjecutarSQL(const SQL: string);
begin
  EjecutarSQL(SQL, []);
end;

procedure TdmDatos.EjecutarSQL(const SQL: string; const Parametros: array of Variant);
var
  Q: TFDQuery;
  I: Integer;
begin
  Q := TFDQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.SQL.Text := SQL;

    for I := 0 to Length(Parametros) - 1 do
      Q.Params[I].Value := Parametros[I];

    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

end.
