unit uClases;

interface

uses System.SysUtils;

type
  TPieza = class
  private
    FID: Integer;
    FNombre: string;
    FMedidas: string;
    FEstado: string; // Nueva o Reparar
    FUltimaCompra: TDateTime;
  public
    property ID: Integer read FID write FID;
    property Nombre: string read FNombre write FNombre;
    property Medidas: string read FMedidas write FMedidas;
    property Estado: string read FEstado write FEstado;
    property UltimaCompra: TDateTime read FUltimaCompra write FUltimaCompra;

    function Guardar: Boolean;
  end;

implementation

uses uDM;

function TPieza.Guardar: Boolean;
begin
  try
    dmDatos.Conexion.ExecSQL(
      'INSERT INTO Piezas (Nombre, Medidas, Estado, Fecha_Adquisicion) ' +
      'VALUES (:nom, :med, :est, :fec)',
      [FNombre, FMedidas, FEstado, FUltimaCompra]
    );
    Result := True;
  except
    Result := False;
  end;
end;

end.
