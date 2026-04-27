unit uFormResumen;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.DateUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.DBGrids, Vcl.Grids,
  Data.DB, FireDAC.Comp.Client, uDM;

type
  TFormResumen = class(TForm)
  private
    pnlCabecera: TPanel;
    lblTitulo, lblSubtitulo: TLabel;

    pnlStock, pnlGarantia, pnlReparacion: TPanel;
    lblStockTitulo, lblStockContador: TLabel;
    lblGarantiaTitulo, lblGarantiaContador: TLabel;
    lblReparacionTitulo, lblReparacionContador: TLabel;

    qryStockBajo, qryGarantias, qryReparacion: TFDQuery;
    dsStockBajo, dsGarantias, dsReparacion: TDataSource;
    gridStockBajo, gridGarantias, gridReparacion: TDBGrid;

    btnCerrar: TButton;

    procedure CrearComponentes;
    procedure PrepararConsultas;
    procedure RefrescarResumen;
    procedure FormShow(Sender: TObject);
    procedure btnCerrarClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

constructor TFormResumen.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  CrearComponentes;
  PrepararConsultas;
end;

procedure TFormResumen.CrearComponentes;
begin
  Caption := 'Resumen operativo';
  Position := poScreenCenter;
  Width := 1180;
  Height := 780;
  Color := $00F5F7FA;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  DoubleBuffered := True;
  OnShow := FormShow;

  pnlCabecera := TPanel.Create(Self);
  pnlCabecera.Parent := Self;
  pnlCabecera.Align := alTop;
  pnlCabecera.Height := 82;
  pnlCabecera.BevelOuter := bvNone;
  pnlCabecera.Color := $00E7EEF7;
  pnlCabecera.ParentBackground := False;
  pnlCabecera.BorderWidth := 1;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := pnlCabecera;
  lblTitulo.Caption := 'Resumen de alertas de mantenimiento';
  lblTitulo.Font.Name := 'Segoe UI Semibold';
  lblTitulo.Font.Size := 17;
  lblTitulo.Font.Color := $00303B52;
  lblTitulo.SetBounds(20, 10, 520, 32);

  lblSubtitulo := TLabel.Create(Self);
  lblSubtitulo.Parent := pnlCabecera;
  lblSubtitulo.Caption := 'Stock bajo, garantias proximas a vencer y piezas en reparacion';
  lblSubtitulo.Font.Name := 'Segoe UI';
  lblSubtitulo.Font.Size := 10;
  lblSubtitulo.Font.Color := $00657589;
  lblSubtitulo.SetBounds(22, 44, 560, 22);

  pnlStock := TPanel.Create(Self);
  pnlStock.Parent := Self;
  pnlStock.SetBounds(20, 98, 1138, 185);
  pnlStock.BevelOuter := bvNone;
  pnlStock.Color := clWhite;
  pnlStock.ParentBackground := False;
  pnlStock.BorderWidth := 1;

  lblStockTitulo := TLabel.Create(Self);
  lblStockTitulo.Parent := pnlStock;
  lblStockTitulo.Caption := 'Stock bajo o al limite';
  lblStockTitulo.Font.Style := [fsBold];
  lblStockTitulo.Font.Color := $00303B52;
  lblStockTitulo.SetBounds(12, 10, 240, 22);

  lblStockContador := TLabel.Create(Self);
  lblStockContador.Parent := pnlStock;
  lblStockContador.Caption := 'Total: 0';
  lblStockContador.Font.Style := [fsBold];
  lblStockContador.Font.Color := clRed;
  lblStockContador.SetBounds(980, 10, 120, 22);

  pnlGarantia := TPanel.Create(Self);
  pnlGarantia.Parent := Self;
  pnlGarantia.SetBounds(20, 292, 1138, 185);
  pnlGarantia.BevelOuter := bvNone;
  pnlGarantia.Color := clWhite;
  pnlGarantia.ParentBackground := False;
  pnlGarantia.BorderWidth := 1;

  lblGarantiaTitulo := TLabel.Create(Self);
  lblGarantiaTitulo.Parent := pnlGarantia;
  lblGarantiaTitulo.Caption := 'Garantias proximas a vencer (30 dias)';
  lblGarantiaTitulo.Font.Style := [fsBold];
  lblGarantiaTitulo.Font.Color := $00303B52;
  lblGarantiaTitulo.SetBounds(12, 10, 320, 22);

  lblGarantiaContador := TLabel.Create(Self);
  lblGarantiaContador.Parent := pnlGarantia;
  lblGarantiaContador.Caption := 'Total: 0';
  lblGarantiaContador.Font.Style := [fsBold];
  lblGarantiaContador.Font.Color := $00007DFF;
  lblGarantiaContador.SetBounds(980, 10, 120, 22);

  pnlReparacion := TPanel.Create(Self);
  pnlReparacion.Parent := Self;
  pnlReparacion.SetBounds(20, 486, 1138, 185);
  pnlReparacion.BevelOuter := bvNone;
  pnlReparacion.Color := clWhite;
  pnlReparacion.ParentBackground := False;
  pnlReparacion.BorderWidth := 1;

  lblReparacionTitulo := TLabel.Create(Self);
  lblReparacionTitulo.Parent := pnlReparacion;
  lblReparacionTitulo.Caption := 'Piezas en reparacion';
  lblReparacionTitulo.Font.Style := [fsBold];
  lblReparacionTitulo.Font.Color := $00303B52;
  lblReparacionTitulo.SetBounds(12, 10, 200, 22);

  lblReparacionContador := TLabel.Create(Self);
  lblReparacionContador.Parent := pnlReparacion;
  lblReparacionContador.Caption := 'Total: 0';
  lblReparacionContador.Font.Style := [fsBold];
  lblReparacionContador.Font.Color := clRed;
  lblReparacionContador.SetBounds(980, 10, 120, 22);

  btnCerrar := TButton.Create(Self);
  btnCerrar.Parent := Self;
  btnCerrar.Caption := 'Cerrar';
  btnCerrar.SetBounds(1038, 686, 120, 36);
  btnCerrar.Font.Style := [fsBold];
  btnCerrar.OnClick := btnCerrarClick;
end;

procedure TFormResumen.PrepararConsultas;
begin
  qryStockBajo := TFDQuery.Create(Self);
  qryStockBajo.Connection := dmDatos.Conexion;

  qryGarantias := TFDQuery.Create(Self);
  qryGarantias.Connection := dmDatos.Conexion;

  qryReparacion := TFDQuery.Create(Self);
  qryReparacion.Connection := dmDatos.Conexion;

  dsStockBajo := TDataSource.Create(Self);
  dsStockBajo.DataSet := qryStockBajo;

  dsGarantias := TDataSource.Create(Self);
  dsGarantias.DataSet := qryGarantias;

  dsReparacion := TDataSource.Create(Self);
  dsReparacion.DataSet := qryReparacion;

  gridStockBajo := TDBGrid.Create(Self);
  gridStockBajo.Parent := pnlStock;
  gridStockBajo.DataSource := dsStockBajo;
  gridStockBajo.SetBounds(12, 36, 1112, 136);
  gridStockBajo.ReadOnly := True;
  gridStockBajo.Options := gridStockBajo.Options + [dgRowSelect];

  gridGarantias := TDBGrid.Create(Self);
  gridGarantias.Parent := pnlGarantia;
  gridGarantias.DataSource := dsGarantias;
  gridGarantias.SetBounds(12, 36, 1112, 136);
  gridGarantias.ReadOnly := True;
  gridGarantias.Options := gridGarantias.Options + [dgRowSelect];

  gridReparacion := TDBGrid.Create(Self);
  gridReparacion.Parent := pnlReparacion;
  gridReparacion.DataSource := dsReparacion;
  gridReparacion.SetBounds(12, 36, 1112, 136);
  gridReparacion.ReadOnly := True;
  gridReparacion.Options := gridReparacion.Options + [dgRowSelect];
end;

procedure TFormResumen.RefrescarResumen;
begin
  qryStockBajo.Close;
  qryStockBajo.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) AS Nombre, ' +
    'CAST(Referencia AS VARCHAR(50)) AS Referencia, ' +
    'Cantidad, ' +
    'StockMinimo, ' +
    'CAST(Ubicacion AS VARCHAR(100)) AS Ubicacion ' +
    'FROM Piezas ' +
    'WHERE Cantidad <= StockMinimo ' +
    'ORDER BY Cantidad ASC, Nombre ASC';
  qryStockBajo.Open;
  lblStockContador.Caption := 'Total: ' + IntToStr(qryStockBajo.RecordCount);

  qryGarantias.Close;
  qryGarantias.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) AS Nombre, ' +
    'CAST(Referencia AS VARCHAR(50)) AS Referencia, ' +
    'FechaCompra, ' +
    'CAST(date(FechaCompra, ''+1 year'') AS VARCHAR(20)) AS FechaVencimiento ' +
    'FROM Piezas ' +
    'WHERE FechaCompra IS NOT NULL ' +
    '  AND date(FechaCompra, ''+1 year'') >= date(''now'') ' +
    '  AND date(FechaCompra, ''+1 year'') <= date(''now'', ''+30 day'') ' +
    'ORDER BY date(FechaCompra, ''+1 year'') ASC, Nombre ASC';
  qryGarantias.Open;
  lblGarantiaContador.Caption := 'Total: ' + IntToStr(qryGarantias.RecordCount);

  qryReparacion.Close;
  qryReparacion.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) AS Nombre, ' +
    'CAST(Referencia AS VARCHAR(50)) AS Referencia, ' +
    'CAST(Estado AS VARCHAR(80)) AS Estado, ' +
    'CAST(Proveedor AS VARCHAR(100)) AS Proveedor, ' +
    'FechaCompra ' +
    'FROM Piezas ' +
    'WHERE UPPER(Estado) LIKE ''%REPARAR%'' ' +
    'ORDER BY Nombre ASC';
  qryReparacion.Open;
  lblReparacionContador.Caption := 'Total: ' + IntToStr(qryReparacion.RecordCount);
end;

procedure TFormResumen.FormShow(Sender: TObject);
begin
  RefrescarResumen;
end;

procedure TFormResumen.btnCerrarClick(Sender: TObject);
begin
  Close;
end;

end.
