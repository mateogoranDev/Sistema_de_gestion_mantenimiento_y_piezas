unit uDM;

interface

uses
  System.SysUtils, System.Classes, FireDAC.Stan.Intf, FireDAC.Stan.Option,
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
    procedure ConfigurarTablas;
  public
    Conexion: TFDConnection;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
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
  Conexion.Params.Database := 'Almacen.db';
  Conexion.LoginPrompt := False;

  try
    Conexion.Connected := True;
    ConfigurarTablas;
  except
    on E: Exception do
      raise Exception.Create('Error de base de datos: ' + E.Message);
  end;
end;

destructor TdmDatos.Destroy;
begin
  Conexion.Free;
  inherited Destroy;
end;

procedure TdmDatos.ConfigurarTablas;
begin
  // 1. TABLA DE USUARIOS
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Usuarios (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'NombreUsuario TEXT UNIQUE, ' +
    'Password TEXT, ' +
    'Rol TEXT)'
  );

  Conexion.ExecSQL('INSERT OR IGNORE INTO Usuarios (NombreUsuario, Password, Rol) VALUES ('''', '''', ''ADMIN'')');
  Conexion.ExecSQL('INSERT OR IGNORE INTO Usuarios (NombreUsuario, Password, Rol) VALUES (''usuario'', '''', ''USER'')');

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
    'Estado TEXT, ' +
    'Proveedor TEXT, ' +
    'Observaciones TEXT, ' +
    'FechaCompra DATETIME, ' + // <-- Campo clave para la garantía
    'Foto1 BLOB, Foto2 BLOB, Foto3 BLOB)'
  );

  // 4. TABLA DE HISTORIAL
  Conexion.ExecSQL(
    'CREATE TABLE IF NOT EXISTS Historial (' +
    'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'ID_Pieza INTEGER, ' +
    'Tipo TEXT, ' +
    'Fecha DATETIME, ' +
    'Detalles TEXT, ' +
    'FOREIGN KEY(ID_Pieza) REFERENCES Piezas(ID))'
  );

  Conexion.ExecSQL('PRAGMA foreign_keys = ON;');
end;
end.
