unit uDM;

interface

uses
  Winapi.Windows, Winapi.ShlObj, System.SysUtils, System.Classes, System.Variants, System.IOUtils, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Stan.Error, FireDAC.UI.Intf, FireDAC.Phys.Intf, FireDAC.Stan.Def,
  FireDAC.Stan.Pool, FireDAC.Stan.Async, FireDAC.Phys, FireDAC.Phys.SQLite,
  FireDAC.Phys.SQLiteDef, FireDAC.Stan.ExprFuncs,
  FireDAC.Phys.SQLiteWrapper.Stat, FireDAC.VCLUI.Wait, Data.DB,
  FireDAC.DApt,
  FireDAC.Comp.Client;

type
  // Cambiamos TDataModule por TObject o simplemente quitamos la dependencia del DFM
  TdmDatos = class(TComponent)
  private
    function RutaDatosForzada: string;
    function ObtenerRutaDatos: string;
    procedure ConfigurarSQLite;
    procedure ConfigurarTablas;
    procedure ConfigurarProtecciones;
    procedure MigrarHistorialSiHaceFalta;
    procedure AsegurarColumna(const ATabla, AColumna, ADefinicion: string);
    procedure RealizarBackupAutomatico;
  public
    Conexion: TFDConnection;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function RequiereConfiguracionInicial: Boolean;
  end;

var
  dmDatos: TdmDatos;

implementation

{ TdmDatos }

constructor TdmDatos.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Conexion := TFDConnection.Create(Self);

  // Configuración de la conexión a SQLite
  Conexion.Params.DriverID := 'SQLite';
  Conexion.Params.Database := TPath.Combine(ObtenerRutaDatos, 'Almacen.db');
  Conexion.LoginPrompt := False;

  try
    Conexion.Connected := True;
    ConfigurarSQLite;
    ConfigurarTablas;
    RealizarBackupAutomatico;
  except
    on E: Exception do
      raise Exception.Create('Error de base de datos: ' + E.Message);
  end;
end;

function TdmDatos.ObtenerRutaDatos: string;
var
  RutaProgramData: array[0..MAX_PATH] of Char;
  CarpetaBase: string;
begin
  // Si existe una ruta corporativa forzada (por ejemplo, unidad compartida), se usa.
  if RutaDatosForzada <> '' then
  begin
    ForceDirectories(RutaDatosForzada);
    Exit(RutaDatosForzada);
  end;

  if SHGetFolderPath(0, CSIDL_COMMON_APPDATA, 0, SHGFP_TYPE_CURRENT, RutaProgramData) = S_OK then
    CarpetaBase := TPath.Combine(string(RutaProgramData), 'Proyecto_Mantenimiento')
  else
    CarpetaBase := TPath.Combine(ExtractFilePath(ParamStr(0)), 'Datos');

  ForceDirectories(CarpetaBase);
  Result := CarpetaBase;
end;

function TdmDatos.RutaDatosForzada: string;
const
  RUTA_FIJA = '\\SERVIDOR2008\Datos\Mantenimiento';
begin
  // Si la unidad/ruta existe, se utiliza como ubicación principal de datos.
  // Si no existe, se vuelve al comportamiento seguro por defecto (ProgramData).
  if DirectoryExists(RUTA_FIJA) or DirectoryExists('F:\') then
    Result := RUTA_FIJA
  else
    Result := '';
end;

destructor TdmDatos.Destroy;
begin
  Conexion.Free;
  inherited Destroy;
end;

procedure TdmDatos.ConfigurarSQLite;
begin
  // Reduce errores "database is locked" al permitir espera y mejor concurrencia.
  Conexion.ExecSQL('PRAGMA busy_timeout = 10000;');
  Conexion.ExecSQL('PRAGMA journal_mode = WAL;');
  Conexion.ExecSQL('PRAGMA synchronous = NORMAL;');
end;

procedure TdmDatos.ConfigurarTablas;
begin
  Conexion.ExecSQL('PRAGMA foreign_keys = ON;');

  // 1. TABLA DE USUARIOS
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Usuarios (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'NombreUsuario TEXT UNIQUE, ' +
    'Password TEXT, ' +
    'Rol TEXT, ' +
    'EmailRecuperacion TEXT)'
  );
  AsegurarColumna('Usuarios', 'EmailRecuperacion', 'TEXT');
       { -- CAMBIO DE CONTRASEÑAS --}
  Conexion.ExecSQL('INSERT OR IGNORE INTO Usuarios (NombreUsuario, Password, Rol, EmailRecuperacion) VALUES (''admin'', '''', ''ADMIN'', '''')');
  Conexion.ExecSQL('INSERT OR IGNORE INTO Usuarios (NombreUsuario, Password, Rol, EmailRecuperacion) VALUES (''usuario'', '''', ''USER'', '''')');
  Conexion.ExecSQL('UPDATE Usuarios SET Rol = ''ADMIN'' WHERE LOWER(TRIM(NombreUsuario)) = ''admin''');
  Conexion.ExecSQL('UPDATE Usuarios SET Rol = ''USER'' WHERE LOWER(TRIM(NombreUsuario)) = ''usuario''');

  // 2. TABLA DE PROVEEDORES
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Proveedores (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'Nombre TEXT, Contacto TEXT, Telefono TEXT, Especialidad TEXT, ' +
    'Direccion TEXT, Observaciones TEXT)'
  );

  // 3. TABLA DE PIEZAS (Estructura Limpia)
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Piezas (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'Nombre TEXT NOT NULL, ' +
    'Referencia TEXT, ' +
    'Medidas TEXT, ' +
    'Ubicacion TEXT, ' +
    'Cantidad INTEGER NOT NULL DEFAULT 1, ' +
    'StockMinimo INTEGER NOT NULL DEFAULT 0, ' +
    'Estado TEXT, ' +
    'Proveedor TEXT, ' +
    'Observaciones TEXT, ' +
    'FechaCompra DATETIME, ' + // <-- Campo clave para la garantía (1 año, puesto como general)
    'Foto1 BLOB, Foto2 BLOB, Foto3 BLOB)'
  );
  AsegurarColumna('Piezas', 'Ubicacion', 'TEXT');
  AsegurarColumna('Piezas', 'Cantidad', 'INTEGER NOT NULL DEFAULT 1');
  AsegurarColumna('Piezas', 'StockMinimo', 'INTEGER NOT NULL DEFAULT 0');

  // 4. TABLA DE HISTORIAL
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Historial (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'ID_Pieza INTEGER, ' +
    'Tipo TEXT, ' +
    'Fecha DATETIME, ' +
    'Detalles TEXT)'
  );
  MigrarHistorialSiHaceFalta;
  ConfigurarProtecciones;
end;

procedure TdmDatos.AsegurarColumna(const ATabla, AColumna, ADefinicion: string);
var
  Qry: TFDQuery;
begin
  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := Conexion;
    Qry.SQL.Text := 'PRAGMA table_info(' + ATabla + ')';
    Qry.Open;

    while not Qry.Eof do
    begin
      if SameText(Qry.FieldByName('name').AsString, AColumna) then
        Exit;
      Qry.Next;
    end;
    Qry.Close;

    Conexion.ExecSQL('ALTER TABLE ' + ATabla + ' ADD COLUMN ' + AColumna + ' ' + ADefinicion);
  finally
    Qry.Free;
  end;
end;

procedure TdmDatos.MigrarHistorialSiHaceFalta;
var
  SQLCreacion: string;
begin
  SQLCreacion := VarToStr(
    Conexion.ExecSQLScalar(
      'SELECT sql FROM sqlite_master WHERE type = ''table'' AND name = ''Historial'''
    )
  );

  if Pos('FOREIGN KEY', UpperCase(SQLCreacion)) > 0 then
  begin
    Conexion.ExecSQL(
      'CREATE TABLE IF NOT EXISTS Historial_Nuevo (' +
      'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
      'ID_Pieza INTEGER, ' +
      'Tipo TEXT, ' +
      'Fecha DATETIME, ' +
      'Detalles TEXT)'
    );
    Conexion.ExecSQL(
      'INSERT INTO Historial_Nuevo (ID, ID_Pieza, Tipo, Fecha, Detalles) ' +
      'SELECT ID, ID_Pieza, Tipo, Fecha, Detalles FROM Historial'
    );
    Conexion.ExecSQL('DROP TABLE Historial');
    Conexion.ExecSQL('ALTER TABLE Historial_Nuevo RENAME TO Historial');
  end;
end;

procedure TdmDatos.RealizarBackupAutomatico;
var
  CarpetaDatos: string;
  CarpetaBackups: string;
  RutaBackup: string;
  BaseNombre: string;
begin
  if Conexion.Params.Database = '' then Exit;

  CarpetaDatos := ObtenerRutaDatos;
  CarpetaBackups := TPath.Combine(CarpetaDatos, 'Backups');
  ForceDirectories(CarpetaBackups);

  BaseNombre := TPath.GetFileNameWithoutExtension(Conexion.Params.Database);
  RutaBackup := TPath.Combine(CarpetaBackups, BaseNombre + '_' + FormatDateTime('yyyymmdd', Date) + '.db');

  if not TFile.Exists(RutaBackup) then
  begin
    try
      Conexion.ExecSQL('VACUUM main INTO ''' + StringReplace(RutaBackup, '''', '''''', [rfReplaceAll]) + '''');
    except
      // Un fallo de backup no debe impedir abrir la aplicación.
    end;
  end;
end;

procedure TdmDatos.ConfigurarProtecciones;
begin
  Conexion.ExecSQL(
    'CREATE TRIGGER IF NOT EXISTS trg_piezas_validar_insert ' +
    'BEFORE INSERT ON Piezas ' +
    'BEGIN ' +
    '  SELECT CASE ' +
    '    WHEN TRIM(COALESCE(NEW.Nombre, '''')) = '''' THEN RAISE(ABORT, ''El nombre de la pieza es obligatorio.'') ' +
    '    WHEN TRIM(COALESCE(NEW.Referencia, '''')) = '''' THEN RAISE(ABORT, ''La referencia de la pieza es obligatoria.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Piezas WHERE LOWER(TRIM(Nombre)) = LOWER(TRIM(NEW.Nombre))) THEN RAISE(ABORT, ''Ya existe una pieza con ese nombre.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Piezas WHERE LOWER(TRIM(Referencia)) = LOWER(TRIM(NEW.Referencia))) THEN RAISE(ABORT, ''Ya existe una pieza con esa referencia.'') ' +
    '  END; ' +
    'END;'
  );

  Conexion.ExecSQL(
    'CREATE TRIGGER IF NOT EXISTS trg_piezas_validar_update ' +
    'BEFORE UPDATE ON Piezas ' +
    'BEGIN ' +
    '  SELECT CASE ' +
    '    WHEN TRIM(COALESCE(NEW.Nombre, '''')) = '''' THEN RAISE(ABORT, ''El nombre de la pieza es obligatorio.'') ' +
    '    WHEN TRIM(COALESCE(NEW.Referencia, '''')) = '''' THEN RAISE(ABORT, ''La referencia de la pieza es obligatoria.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Piezas WHERE ID <> NEW.ID AND LOWER(TRIM(Nombre)) = LOWER(TRIM(NEW.Nombre))) THEN RAISE(ABORT, ''Ya existe una pieza con ese nombre.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Piezas WHERE ID <> NEW.ID AND LOWER(TRIM(Referencia)) = LOWER(TRIM(NEW.Referencia))) THEN RAISE(ABORT, ''Ya existe una pieza con esa referencia.'') ' +
    '  END; ' +
    'END;'
  );

  Conexion.ExecSQL(
    'CREATE TRIGGER IF NOT EXISTS trg_proveedores_validar_insert ' +
    'BEFORE INSERT ON Proveedores ' +
    'BEGIN ' +
    '  SELECT CASE ' +
    '    WHEN TRIM(COALESCE(NEW.Nombre, '''')) = '''' THEN RAISE(ABORT, ''El nombre del proveedor es obligatorio.'') ' +
    '    WHEN TRIM(COALESCE(NEW.Contacto, '''')) <> '''' AND INSTR(TRIM(NEW.Contacto), ''@'') = 0 THEN RAISE(ABORT, ''El email del proveedor debe contener una @.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Proveedores WHERE LOWER(TRIM(Nombre)) = LOWER(TRIM(NEW.Nombre))) THEN RAISE(ABORT, ''Ya existe un proveedor con ese nombre.'') ' +
    '  END; ' +
    'END;'
  );

  Conexion.ExecSQL(
    'CREATE TRIGGER IF NOT EXISTS trg_proveedores_validar_update ' +
    'BEFORE UPDATE ON Proveedores ' +
    'BEGIN ' +
    '  SELECT CASE ' +
    '    WHEN TRIM(COALESCE(NEW.Nombre, '''')) = '''' THEN RAISE(ABORT, ''El nombre del proveedor es obligatorio.'') ' +
    '    WHEN TRIM(COALESCE(NEW.Contacto, '''')) <> '''' AND INSTR(TRIM(NEW.Contacto), ''@'') = 0 THEN RAISE(ABORT, ''El email del proveedor debe contener una @.'') ' +
    '    WHEN EXISTS (SELECT 1 FROM Proveedores WHERE ID <> NEW.ID AND LOWER(TRIM(Nombre)) = LOWER(TRIM(NEW.Nombre))) THEN RAISE(ABORT, ''Ya existe un proveedor con ese nombre.'') ' +
    '  END; ' +
    'END;'
  );
end;

function TdmDatos.RequiereConfiguracionInicial: Boolean;
var
  Qry: TFDQuery;
begin
  Qry := TFDQuery.Create(nil);
  try
    Qry.Connection := Conexion;
    Qry.SQL.Text :=
      'SELECT COUNT(*) AS Pendientes ' +
      'FROM Usuarios ' +
      'WHERE LOWER(TRIM(NombreUsuario)) IN (''admin'', ''usuario'') ' +
      '  AND TRIM(COALESCE(Password, '''')) = ''''';
    Qry.Open;
    Result := Qry.FieldByName('Pendientes').AsInteger > 0;
  finally
    Qry.Free;
  end;
end;
end.
