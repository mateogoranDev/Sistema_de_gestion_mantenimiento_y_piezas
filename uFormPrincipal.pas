unit uFormPrincipal;

interface

uses
  Winapi.Windows, Winapi.ShellAPI, Winapi.Messages, Vcl.DBGrids, Vcl.Grids, System.SysUtils, System.Variants,
  System.Classes,Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls,Vcl.Imaging.jpeg, Vcl.Imaging.pngimage,
  Data.DB,System.UITypes,
  FireDAC.Comp.Client, FireDAC.Stan.Param, FireDAC.VCLUI.Wait,
  FireDAC.Phys.SQLiteDef,FireDAC.Comp.UI, FireDAC.DApt, uSeguridad, uDM,
  uFormProveedores, uFormLogin, uFormResumen, System.IOUtils,Vcl.ComCtrls, System.DateUtils;

type
  TFormPiezas = class(TForm)
    procedure FormShow(Sender: TObject);
  private
    FIDSeleccionado: Integer;

    { Componentes }
    lblNombre, lblMedidas, lblEstado, lblProveedor, lblReferencia,
    lblContadorTotal, lblContadorReparar, lblContadorNuevas,
    lblFechaCompra, lblAvisoGarantia, lblUbicacion, lblCantidad,
    lblStockMinimo, lblAvisoStock:                                       TLabel;
    edtNombre, edtMedidas, edtBuscar, edtReferencia, edtUbicacion,
    edtCantidad, edtStockMinimo:                                         TEdit;
    memoObservaciones:                                                   TMemo;
    cmbEstado, cmbProveedor:                                             TComboBox;
    btnGuardar, btnCargarFoto, btnCargarFoto2, btnCargarFoto3,
    btnHistorial,btnBorrar, btnLimpiar,btnAbrirProveedores,
    btnCerrarSesion, btnExportar,btnImprimirFicha,btnAyuda:              TButton;
    btnResumen:                                                           TButton;
    imgFoto1, imgFoto2, imgFoto3:                                        TImage;
    gridPiezas:                                                          TDBGrid;
    pnlEstadisticas:                                                     TPanel;
    dsPiezas:                                                            TDataSource;
    qryConsulta:                                                         TFDQuery;
    dtpFechaCompra:                                                      TDateTimePicker;

    { Métodos Internos }
    procedure CargarProveedores;
    procedure RefrescarTabla;
    procedure CrearComponentes;
    procedure AplicarPermisos;
    procedure ConfigurarColumnasGrid;
    procedure ActualizarContadores;
    procedure CalcularGarantia;
    procedure ActualizarAvisoStock;
    procedure imgFotoDblClick(Sender: TObject);
    procedure dtpFechaCompraChange(Sender: TObject);
    procedure edtStockChange(Sender: TObject);
    procedure LimpiarFormulario;
    function ValidarDatosPieza: Boolean;
    function FormularioTieneCambios: Boolean;
    function ConfirmarLimpiarFormulario: Boolean;
    procedure RegistrarHistorialPieza(const ATipo, ADetalles: string);
    function ConstruirResumenPieza: string;

    { Eventos }
    procedure btnCargarFotoClick(Sender: TObject);
    procedure btnAyudaClick(Sender: TObject);
    procedure btnGuardarClick(Sender: TObject);
    procedure gridPiezasDblClick(Sender: TObject);
    procedure btnVerHistorialClick(Sender: TObject);
    procedure edtBuscarChange(Sender: TObject);
    procedure btnAbrirProveedoresClick(Sender: TObject);
    procedure btnBorrarClick(Sender: TObject);
    procedure btnLimpiarClick(Sender: TObject);
    procedure btnCerrarSesionClick(Sender: TObject);
    procedure btnExportarClick(Sender: TObject);
    procedure btnImprimirFichaClick(Sender: TObject);
    procedure btnResumenClick(Sender: TObject);



  public
    constructor Create(AOwner: TComponent); override;
    procedure CargarFotoDesdeDB(AID: Integer; Numero: Integer; Destino: TImage);
    procedure VerHistorial(IDPieza: Integer);
  end;

var
  FormPiezas: TFormPiezas;


implementation

function TextoNormalizado(const Valor: string): string;
begin
  Result := Trim(Valor);
end;

function EscapeHTML(const Valor: string): string;
begin
  Result := StringReplace(Valor, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function ValorCSVSeguro(const Valor: string): string;
var
  Texto: string;
begin
  Texto := StringReplace(Valor, '"', '""', [rfReplaceAll]);
  Texto := StringReplace(Texto, sLineBreak, ' ', [rfReplaceAll]);

  if (Pos(';', Texto) > 0) or (Pos('"', Texto) > 0) then
    Result := '"' + Texto + '"'
  else
    Result := Texto;
end;

function TextoIgual(const A, B: string): Boolean;
begin
  Result := SameText(TextoNormalizado(A), TextoNormalizado(B));
end;

procedure CargarBlobDesdeImagen(const Imagen: TImage; const Parametro: TFDParam);
var
  Stream: TMemoryStream;
begin
  Stream := TMemoryStream.Create;
  try
    if Assigned(Imagen.Picture.Graphic) and (not Imagen.Picture.Graphic.Empty) then
    begin
      Imagen.Picture.Graphic.SaveToStream(Stream);
      Stream.Position := 0;
      Parametro.LoadFromStream(Stream, ftBlob);
    end
    else
      Parametro.Clear;
  finally
    Stream.Free;
  end;
end;

{$R *.dfm}

constructor TFormPiezas.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  CrearComponentes;
  AplicarPermisos;
end;


 procedure TFormPiezas.ConfigurarColumnasGrid;
begin
  // Forzamos al Grid a reconocer los campos nuevos antes de ajustar
  gridPiezas.Columns.RebuildColumns;

  if gridPiezas.Columns.Count >= 11 then
  begin
    gridPiezas.Columns[0].Width := 30;  // ID
    gridPiezas.Columns[1].Width := 150; // Nombre
    gridPiezas.Columns[2].Width := 100; // Referencia
    gridPiezas.Columns[3].Width := 80;  // Medidas
    gridPiezas.Columns[4].Width := 90;  // Ubicacion
    gridPiezas.Columns[5].Width := 55;  // Cantidad
    gridPiezas.Columns[6].Width := 70;  // Stock minimo
    gridPiezas.Columns[7].Width := 90;  // Estado
    gridPiezas.Columns[8].Width := 110; // Proveedor
    gridPiezas.Columns[10].Visible := False; // Ocultamos Observaciones
  end;
end;

procedure TFormPiezas.CrearComponentes;
var
  lblBuscar, lblObservaciones, lblTitulo, lblSubtitulo: TLabel;
  pnlCabecera, pnlFormulario, pnlFotos, pnlBusqueda: TPanel;
begin
  { 1. Configuración básica del Form }
  Self.Caption := 'Gestión de Almacén - Mantenimiento';
  Self.Position := poScreenCenter;
  Self.Width := 1200;
  Self.Height := 1080;
  Self.Color := $00F5F7FA;
  Self.Font.Name := 'Segoe UI';
  Self.Font.Size := 10;
  Self.DoubleBuffered := True;

  pnlCabecera := TPanel.Create(Self);
  pnlCabecera.Parent := Self;
  pnlCabecera.Align := alTop;
  pnlCabecera.Height := 86;
  pnlCabecera.BevelOuter := bvNone;
  pnlCabecera.Color := $00E7EEF7;
  pnlCabecera.ParentBackground := False;
  pnlCabecera.BorderWidth := 1;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := pnlCabecera;
  lblTitulo.Caption := 'Centro de control de piezas';
  lblTitulo.Font.Name := 'Segoe UI Semibold';
  lblTitulo.Font.Size := 18;
  lblTitulo.Font.Color := $00303B52;
  lblTitulo.SetBounds(20, 10, 420, 34);

  lblSubtitulo := TLabel.Create(Self);
  lblSubtitulo.Parent := pnlCabecera;
  lblSubtitulo.Caption := 'Inventario, garantias, stock y documentacion tecnica';
  lblSubtitulo.Font.Name := 'Segoe UI';
  lblSubtitulo.Font.Size := 10;
  lblSubtitulo.Font.Color := $00657589;
  lblSubtitulo.SetBounds(22, 46, 430, 22);

  pnlFormulario := TPanel.Create(Self);
  pnlFormulario.Parent := Self;
  pnlFormulario.SetBounds(20, 102, 360, 590);
  pnlFormulario.BevelOuter := bvNone;
  pnlFormulario.Color := clWhite;
  pnlFormulario.ParentBackground := False;
  pnlFormulario.BorderWidth := 1;

  pnlFotos := TPanel.Create(Self);
  pnlFotos.Parent := Self;
  pnlFotos.SetBounds(400, 102, 760, 470);
  pnlFotos.BevelOuter := bvNone;
  pnlFotos.Color := clWhite;
  pnlFotos.ParentBackground := False;
  pnlFotos.BorderWidth := 1;

  pnlBusqueda := TPanel.Create(Self);
  pnlBusqueda.Parent := Self;
  pnlBusqueda.SetBounds(20, 808, 1140, 72);
  pnlBusqueda.BevelOuter := bvNone;
  pnlBusqueda.Color := $00EDF3F8;
  pnlBusqueda.ParentBackground := False;
  pnlBusqueda.BorderWidth := 1;

  { 2. OBJETOS DE BASE DE DATOS }
  qryConsulta := TFDQuery.Create(Self);
  qryConsulta.Connection := dmDatos.Conexion;
  dsPiezas := TDataSource.Create(Self);
  dsPiezas.DataSet := qryConsulta;

  { 3. CREACIÓN DE COMPONENTES (DATOS) }
  lblNombre := TLabel.Create(Self); lblNombre.Parent := pnlFormulario;
  lblNombre.Caption := 'Nombre de la pieza:';
  lblNombre.Font.Style := [fsBold];
  lblNombre.Font.Color := $00404B5A;
  lblNombre.SetBounds(20, 18, 180, 20);
  edtNombre := TEdit.Create(Self); edtNombre.Parent := pnlFormulario;
  edtNombre.SetBounds(20, 40, 320, 28);
  edtNombre.MaxLength := 100;
  edtNombre.Ctl3D := False;

  lblReferencia := TLabel.Create(Self); lblReferencia.Parent := pnlFormulario;
  lblReferencia.Caption := 'Ref. Única:';
  lblReferencia.Font.Style := [fsBold];
  lblReferencia.Font.Color := $00404B5A;
  lblReferencia.SetBounds(20, 76, 180, 20);
  edtReferencia := TEdit.Create(Self); edtReferencia.Parent := pnlFormulario;
  edtReferencia.SetBounds(20, 98, 320, 28);
  edtReferencia.MaxLength := 50;
  edtReferencia.Ctl3D := False;

  lblMedidas := TLabel.Create(Self); lblMedidas.Parent := pnlFormulario;
  lblMedidas.Caption := 'Medidas:';
  lblMedidas.Font.Style := [fsBold];
  lblMedidas.Font.Color := $00404B5A;
  lblMedidas.SetBounds(20, 134, 150, 20);
  edtMedidas := TEdit.Create(Self); edtMedidas.Parent := pnlFormulario;
  edtMedidas.SetBounds(20, 156, 320, 28);
  edtMedidas.MaxLength := 50;
  edtMedidas.Ctl3D := False;

  lblUbicacion := TLabel.Create(Self); lblUbicacion.Parent := pnlFormulario;
  lblUbicacion.Caption := 'Ubicación:';
  lblUbicacion.Font.Style := [fsBold];
  lblUbicacion.Font.Color := $00404B5A;
  lblUbicacion.SetBounds(20, 192, 150, 20);
  edtUbicacion := TEdit.Create(Self); edtUbicacion.Parent := pnlFormulario;
  edtUbicacion.SetBounds(20, 214, 320, 28);
  edtUbicacion.MaxLength := 100;
  edtUbicacion.Ctl3D := False;

  lblCantidad := TLabel.Create(Self); lblCantidad.Parent := pnlFormulario;
  lblCantidad.Caption := 'Cantidad:';
  lblCantidad.Font.Style := [fsBold];
  lblCantidad.Font.Color := $00404B5A;
  lblCantidad.SetBounds(20, 250, 90, 20);
  edtCantidad := TEdit.Create(Self); edtCantidad.Parent := pnlFormulario;
  edtCantidad.SetBounds(20, 272, 95, 28);
  edtCantidad.Text := '1';
  edtCantidad.OnChange := edtStockChange;
  edtCantidad.Ctl3D := False;

  lblStockMinimo := TLabel.Create(Self); lblStockMinimo.Parent := pnlFormulario;
  lblStockMinimo.Caption := 'Stock mínimo:';
  lblStockMinimo.Font.Style := [fsBold];
  lblStockMinimo.Font.Color := $00404B5A;
  lblStockMinimo.SetBounds(135, 250, 100, 20);
  edtStockMinimo := TEdit.Create(Self); edtStockMinimo.Parent := pnlFormulario;
  edtStockMinimo.SetBounds(135, 272, 95, 28);
  edtStockMinimo.Text := '0';
  edtStockMinimo.OnChange := edtStockChange;
  edtStockMinimo.Ctl3D := False;

  lblAvisoStock := TLabel.Create(Self);
  lblAvisoStock.Parent := pnlFormulario;
  lblAvisoStock.SetBounds(20, 306, 260, 20);
  lblAvisoStock.Font.Style := [fsBold];
  lblAvisoStock.Caption := '';

// --- 1. Primero colocamos la Fecha y el Aviso (ZONA NUEVA) ---
  lblFechaCompra := TLabel.Create(Self);
  lblFechaCompra.Parent := pnlFormulario;
  lblFechaCompra.Caption := 'Fecha Compra/Reparación:';
  lblFechaCompra.Font.Style := [fsBold];
  lblFechaCompra.Font.Color := $00404B5A;
  lblFechaCompra.SetBounds(20, 334, 180, 20);

  dtpFechaCompra := TDateTimePicker.Create(Self);
  dtpFechaCompra.Parent := pnlFormulario;
  dtpFechaCompra.SetBounds(20, 356, 150, 28);
  dtpFechaCompra.Date := Now;
  dtpFechaCompra.OnChange := dtpFechaCompraChange;

  lblAvisoGarantia := TLabel.Create(Self);
  lblAvisoGarantia.Parent := pnlFormulario;
  lblAvisoGarantia.SetBounds(182, 360, 155, 20);
  lblAvisoGarantia.Font.Style := [fsBold];
  lblAvisoGarantia.Caption := '';

  lblEstado := TLabel.Create(Self); lblEstado.Parent := pnlFormulario;
  lblEstado.Caption := 'Estado de la pieza:';
  lblEstado.Font.Style := [fsBold];
  lblEstado.Font.Color := $00404B5A;
  lblEstado.SetBounds(20, 394, 150, 20);
  cmbEstado := TComboBox.Create(Self); cmbEstado.Parent := pnlFormulario;
  cmbEstado.Style := csDropDownList;
  cmbEstado.Items.Add('Nueva');
  cmbEstado.Items.Add('Reparar (Enviada al proveedor)');
  cmbEstado.SetBounds(20, 416, 320, 28);
  cmbEstado.Ctl3D := False;

  lblProveedor := TLabel.Create(Self); lblProveedor.Parent := pnlFormulario;
  lblProveedor.Caption := 'Proveedor Asignado:';
  lblProveedor.Font.Style := [fsBold];
  lblProveedor.Font.Color := $00404B5A;
  lblProveedor.SetBounds(20, 452, 150, 20);
  cmbProveedor := TComboBox.Create(Self); cmbProveedor.Parent := pnlFormulario;
  cmbProveedor.Style := csDropDownList;
  cmbProveedor.SetBounds(20, 474, 320, 28);
  cmbProveedor.Ctl3D := False;

  lblObservaciones := TLabel.Create(Self);
  lblObservaciones.Parent := pnlFormulario;
  lblObservaciones.Caption := 'Observaciones:';
  lblObservaciones.Font.Style := [fsBold];
  lblObservaciones.Font.Color := $00404B5A;
  lblObservaciones.SetBounds(20, 476, 120, 20);

  memoObservaciones := TMemo.Create(Self); memoObservaciones.Parent := pnlFormulario;
  memoObservaciones.SetBounds(20, 498, 320, 58);
  memoObservaciones.Ctl3D := False;
  memoObservaciones.Color := $00FCFCFC;

  { 4. BOTONES Y PANEL ESTADÍSTICAS }
  btnGuardar := TButton.Create(Self); btnGuardar.Parent := Self;
  btnGuardar.Caption := 'GUARDAR';
  btnGuardar.SetBounds(20, 692, 110, 38);
  btnGuardar.Font.Style := [fsBold];
  btnGuardar.Default := True;
  btnGuardar.Caption := 'Guardar';

  btnBorrar := TButton.Create(Self); btnBorrar.Parent := Self;
  btnBorrar.Caption := 'Borrar';
  btnBorrar.SetBounds(140, 692, 110, 38);
  btnBorrar.Font.Style := [fsBold];

  btnLimpiar := TButton.Create(Self); btnLimpiar.Parent := Self;
  btnLimpiar.Caption := 'Nuevo';
  btnLimpiar.SetBounds(260, 692, 110, 38);
  btnLimpiar.Font.Style := [fsBold];

  btnHistorial := TButton.Create(Self); btnHistorial.Parent := Self;
  btnHistorial.Caption := 'Historial';
  btnHistorial.SetBounds(20, 740, 110, 36);
  btnHistorial.Font.Style := [fsBold];

  btnAbrirProveedores := TButton.Create(Self); btnAbrirProveedores.Parent := Self;
  btnAbrirProveedores.Caption := 'Proveedor';
  btnAbrirProveedores.SetBounds(140, 740, 110, 36);
  btnAbrirProveedores.Font.Style := [fsBold];

  btnImprimirFicha := TButton.Create(Self); btnImprimirFicha.Parent := Self;
  btnImprimirFicha.Caption := 'Imprimir';
  btnImprimirFicha.SetBounds(260, 740, 110, 36);
  btnImprimirFicha.Font.Style := [fsBold];

  pnlEstadisticas := TPanel.Create(Self);
  pnlEstadisticas.Parent := pnlBusqueda;
  pnlEstadisticas.SetBounds(760, 10, 360, 40);
  pnlEstadisticas.BevelOuter := bvNone;
  pnlEstadisticas.Color := $00EDF3F8;
  pnlEstadisticas.ParentBackground := False;

  lblContadorTotal := TLabel.Create(pnlEstadisticas);
  lblContadorTotal.Parent := pnlEstadisticas;
  lblContadorTotal.SetBounds(10, 10, 100, 20);
  lblContadorTotal.Font.Style := [fsBold];
  lblContadorTotal.Font.Color := $00303B52;
  lblContadorTotal.Caption := 'Total: 0';

  lblContadorReparar := TLabel.Create(pnlEstadisticas);
  lblContadorReparar.Parent := pnlEstadisticas;
  lblContadorReparar.SetBounds(120, 10, 100, 20);
  lblContadorReparar.Font.Color := clRed;
  lblContadorReparar.Caption := 'Reparar: 0';

  lblContadorNuevas := TLabel.Create(pnlEstadisticas);
  lblContadorNuevas.Parent := pnlEstadisticas;
  lblContadorNuevas.SetBounds(245, 10, 90, 20);
  lblContadorNuevas.Font.Color := $00804000;
  lblContadorNuevas.Caption := 'Nuevas: 0';

  { 5. BUSCADOR Y EXPORTAR }
  lblBuscar := TLabel.Create(Self); lblBuscar.Parent := pnlBusqueda;
  lblBuscar.Caption := 'Filtrar por nombre o referencia';
  lblBuscar.Font.Style := [fsBold];
  lblBuscar.Font.Color := $00404B5A;
  lblBuscar.SetBounds(16, 8, 260, 22);

  edtBuscar := TEdit.Create(Self); edtBuscar.Parent := pnlBusqueda;
  edtBuscar.SetBounds(16, 30, 360, 30);
  edtBuscar.Ctl3D := False;

  btnExportar := TButton.Create(Self); btnExportar.Parent := pnlBusqueda;
  btnExportar.Caption := 'Exportar a Excel';
  btnExportar.SetBounds(392, 29, 160, 32);
  btnExportar.Font.Style := [fsBold];

  { 6. GRID Y FOTOS }
  gridPiezas := TDBGrid.Create(Self);
  gridPiezas.Parent := Self;
  gridPiezas.DataSource := dsPiezas;
  gridPiezas.SetBounds(20, 896, 1140, 132);
  gridPiezas.Options := gridPiezas.Options + [dgRowSelect];
  gridPiezas.ReadOnly := True;
  gridPiezas.TitleFont.Style := [fsBold];
  gridPiezas.Font.Name := 'Segoe UI';
  gridPiezas.Font.Size := 9;
  gridPiezas.Ctl3D := False;
  gridPiezas.Color := $00FCFCFC;
  gridPiezas.FixedColor := $00E7EEF7;
  gridPiezas.DrawingStyle := gdsGradient;

  imgFoto1 := TImage.Create(Self); imgFoto1.Parent := pnlFotos;
  imgFoto1.SetBounds(20, 20, 720, 240);
  imgFoto1.Proportional := True; imgFoto1.Stretch := True; imgFoto1.Center := True;

  btnCargarFoto := TButton.Create(Self); btnCargarFoto.Parent := pnlFotos;
  btnCargarFoto.Caption := 'Cargar Foto 1';
  btnCargarFoto.SetBounds(20, 272, 720, 34);
  btnCargarFoto.Tag := 1;
  btnCargarFoto.Font.Style := [fsBold];

  imgFoto2 := TImage.Create(Self); imgFoto2.Parent := pnlFotos;
  imgFoto2.SetBounds(20, 326, 350, 104);
  imgFoto2.Proportional := True; imgFoto2.Stretch := True;

  btnCargarFoto2 := TButton.Create(Self); btnCargarFoto2.Parent := pnlFotos;
  btnCargarFoto2.Caption := 'Foto 2';
  btnCargarFoto2.SetBounds(20, 436, 350, 32);
  btnCargarFoto2.Tag := 2;
  btnCargarFoto2.Font.Style := [fsBold];

  btnAyuda := TButton.Create(Self);
  btnAyuda.Parent := pnlCabecera;
  btnAyuda.Caption := 'AYUDA / GUÍA';
  btnAyuda.SetBounds(1000, 24, 160, 38);
  btnAyuda.OnClick := btnAyudaClick;
  btnAyuda.Font.Style := [fsBold];

  btnResumen := TButton.Create(Self);
  btnResumen.Parent := pnlCabecera;
  btnResumen.Caption := 'RESUMEN';
  btnResumen.SetBounds(838, 24, 150, 38);
  btnResumen.Font.Style := [fsBold];

  imgFoto3 := TImage.Create(Self); imgFoto3.Parent := pnlFotos;
  imgFoto3.SetBounds(390, 326, 350, 104);
  imgFoto3.Proportional := True; imgFoto3.Stretch := True;

  // --- Configuramos la Foto 1 ---
  imgFoto1.Enabled := True;
  imgFoto1.OnDblClick := imgFotoDblClick;

  // --- Configuramos la Foto 2 ---
  imgFoto2.Enabled := True;
  imgFoto2.OnDblClick := imgFotoDblClick;

  // --- Configuramos la Foto 3 ---
  imgFoto3.Enabled := True;
  imgFoto3.OnDblClick := imgFotoDblClick;

  btnCargarFoto3 := TButton.Create(Self); btnCargarFoto3.Parent := pnlFotos;
  btnCargarFoto3.Caption := 'Foto 3';
  btnCargarFoto3.SetBounds(390, 436, 350, 32);
  btnCargarFoto3.Tag := 3;
  btnCargarFoto3.Font.Style := [fsBold];

  btnCerrarSesion := TButton.Create(Self); btnCerrarSesion.Parent := Self;
  btnCerrarSesion.Caption := 'Cambiar Usuario';
  btnCerrarSesion.SetBounds(970, 1032, 190, 36);
  btnCerrarSesion.Cursor := crHandPoint;
  btnCerrarSesion.Font.Style := [fsBold];

  { 7. ASIGNACIÓN DE EVENTOS }
  btnGuardar.OnClick := btnGuardarClick;
  btnBorrar.OnClick := btnBorrarClick;
  btnLimpiar.OnClick := btnLimpiarClick;
  btnHistorial.OnClick := btnVerHistorialClick;
  btnAbrirProveedores.OnClick := btnAbrirProveedoresClick;
  btnCargarFoto.OnClick := btnCargarFotoClick;
  btnCargarFoto2.OnClick := btnCargarFotoClick;
  btnCargarFoto3.OnClick := btnCargarFotoClick;
  btnExportar.OnClick := btnExportarClick;
  btnImprimirFicha.OnClick := btnImprimirFichaClick;
  btnCerrarSesion.OnClick := btnCerrarSesionClick;
  btnResumen.OnClick := btnResumenClick;
  edtBuscar.OnChange := edtBuscarChange;
  gridPiezas.OnDblClick := gridPiezasDblClick;

  imgFoto1.OnDblClick := imgFotoDblClick;
  imgFoto2.OnDblClick := imgFotoDblClick;
  imgFoto3.OnDblClick := imgFotoDblClick;

  CalcularGarantia;
  ActualizarAvisoStock;
end;



procedure TFormPiezas.RefrescarTabla;
begin
  if (edtBuscar = nil) or (qryConsulta = nil) or (gridPiezas = nil) then Exit;

qryConsulta.SQL.Text :=
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) as Nombre, ' +
    'CAST(Referencia AS VARCHAR(50)) as Referencia, ' +
    'CAST(Medidas AS VARCHAR(50)) as Medidas, ' +
    'CAST(Ubicacion AS VARCHAR(100)) as Ubicacion, ' +
    'Cantidad, ' +
    'StockMinimo, ' +
    'CAST(Estado AS VARCHAR(50)) as Estado, ' +
    'CAST(Proveedor AS VARCHAR(100)) as Proveedor, ' +
    'FechaCompra, '  +
    'Observaciones ' +
    'FROM Piezas ' +
    'WHERE Nombre LIKE :busc OR Referencia LIKE :busc ' +
    'ORDER BY ID DESC';

  qryConsulta.ParamByName('busc').AsString := '%' + edtBuscar.Text + '%';
  qryConsulta.Open;

  // Llamamos a la configuración que acabamos de crear arriba
  ConfigurarColumnasGrid;
  ActualizarContadores;
end;

procedure TFormPiezas.btnGuardarClick(Sender: TObject);
var
  Query: TFDQuery;
  Nombre, Referencia, Medidas, Ubicacion, Estado, Proveedor, Observaciones: string;
  Cantidad, StockMinimo: Integer;
  EsAlta: Boolean;
  DetallesHistorial: string;
begin
  if not ValidarDatosPieza then Exit;

  Nombre := TextoNormalizado(edtNombre.Text);
  Referencia := TextoNormalizado(edtReferencia.Text);
  Medidas := TextoNormalizado(edtMedidas.Text);
  Ubicacion := TextoNormalizado(edtUbicacion.Text);
  Estado := TextoNormalizado(cmbEstado.Text);
  Proveedor := TextoNormalizado(cmbProveedor.Text);
  Observaciones := Trim(memoObservaciones.Text);
  Cantidad := StrToInt(TextoNormalizado(edtCantidad.Text));
  StockMinimo := StrToInt(TextoNormalizado(edtStockMinimo.Text));

  Query := TFDQuery.Create(nil);
  try
    Query.Connection := dmDatos.Conexion;
    EsAlta := FIDSeleccionado = 0;

    Query.SQL.Text :=
      'SELECT ' +
      '  COALESCE(SUM(CASE WHEN LOWER(TRIM(Nombre)) = LOWER(TRIM(:n)) THEN 1 ELSE 0 END), 0) AS DupNombre, ' +
      '  COALESCE(SUM(CASE WHEN LOWER(TRIM(Referencia)) = LOWER(TRIM(:ref)) THEN 1 ELSE 0 END), 0) AS DupReferencia ' +
      'FROM Piezas WHERE ID <> :id';
    Query.ParamByName('n').AsString := Nombre;
    Query.ParamByName('ref').AsString := Referencia;
    Query.ParamByName('id').AsInteger := FIDSeleccionado;
    Query.Open;

    if Query.FieldByName('DupNombre').AsInteger > 0 then
    begin
      ShowMessage('Ya existe otra pieza con ese nombre.');
      edtNombre.SetFocus;
      Exit;
    end;

    if Query.FieldByName('DupReferencia').AsInteger > 0 then
    begin
      ShowMessage('Ya existe otra pieza con esa referencia.');
      edtReferencia.SetFocus;
      Exit;
    end;

    Query.Close;

    if FIDSeleccionado = 0 then
      Query.SQL.Text := 'INSERT INTO Piezas (Nombre, Referencia, Medidas, Ubicacion, Cantidad, StockMinimo, Estado, Proveedor, Observaciones, Foto1, Foto2, Foto3, FechaCompra) ' +
                        'VALUES (:n, :ref, :m, :ubi, :cant, :stock, :e, :p, :o, :f1, :f2, :f3, :fec)'
    else
      Query.SQL.Text := 'UPDATE Piezas SET Nombre=:n, Referencia=:ref, Medidas=:m, Ubicacion=:ubi, Cantidad=:cant, StockMinimo=:stock, Estado=:e, Proveedor=:p, ' +
                        'Observaciones=:o, Foto1=:f1, Foto2=:f2, Foto3=:f3, FechaCompra=:fec WHERE ID=:id';

    Query.ParamByName('n').AsString := Nombre;
    Query.ParamByName('ref').AsString := Referencia;
    Query.ParamByName('m').AsString := Medidas;
    Query.ParamByName('ubi').AsString := Ubicacion;
    Query.ParamByName('cant').AsInteger := Cantidad;
    Query.ParamByName('stock').AsInteger := StockMinimo;
    Query.ParamByName('e').AsString := Estado;
    Query.ParamByName('p').AsString := Proveedor;
    Query.ParamByName('o').AsString := Observaciones;
    CargarBlobDesdeImagen(imgFoto1, Query.ParamByName('f1'));
    CargarBlobDesdeImagen(imgFoto2, Query.ParamByName('f2'));
    CargarBlobDesdeImagen(imgFoto3, Query.ParamByName('f3'));
    Query.ParamByName('fec').AsDateTime := dtpFechaCompra.Date;

    if FIDSeleccionado > 0 then
      Query.ParamByName('id').AsInteger := FIDSeleccionado;

    Query.ExecSQL;

    if EsAlta then
      FIDSeleccionado := dmDatos.Conexion.ExecSQLScalar('SELECT last_insert_rowid()');

    DetallesHistorial := ConstruirResumenPieza;
    if EsAlta then
      RegistrarHistorialPieza('ALTA', 'Pieza creada. ' + DetallesHistorial)
    else
      RegistrarHistorialPieza('MODIFICACION', 'Pieza actualizada. ' + DetallesHistorial);

    ActualizarContadores;
    ShowMessage('¡Cambios guardados con éxito!');
    LimpiarFormulario;
    RefrescarTabla;
  finally
    Query.Free;
  end;
end;


procedure TFormPiezas.gridPiezasDblClick(Sender: TObject);
begin
  if qryConsulta.IsEmpty then Exit;

  // --- 1. PASO VITAL: Recargar las listas para que los combos tengan datos ---
  CargarProveedores;

  // --- 2. Cargar el ID y los textos ---
  FIDSeleccionado := qryConsulta.FieldByName('ID').AsInteger;
  edtNombre.Text := qryConsulta.FieldByName('Nombre').AsString;
  edtReferencia.Text := qryConsulta.FieldByName('Referencia').AsString;
  edtMedidas.Text := qryConsulta.FieldByName('Medidas').AsString;
  edtUbicacion.Text := qryConsulta.FieldByName('Ubicacion').AsString;
  edtCantidad.Text := qryConsulta.FieldByName('Cantidad').AsString;
  edtStockMinimo.Text := qryConsulta.FieldByName('StockMinimo').AsString;

 // --- 3. Posicionar los Combos ---
  // Usamos IndexOf para forzar la selección si el texto existe en la lista
  cmbEstado.ItemIndex := cmbEstado.Items.IndexOf(qryConsulta.FieldByName('Estado').AsString);
  cmbProveedor.ItemIndex := cmbProveedor.Items.IndexOf(qryConsulta.FieldByName('Proveedor').AsString);

  // Si aun así el IndexOf devuelve -1 (no lo encuentra), intentamos por texto
  if cmbEstado.ItemIndex = -1 then
    cmbEstado.Text := qryConsulta.FieldByName('Estado').AsString;

  if cmbProveedor.ItemIndex = -1 then
    cmbProveedor.Text := qryConsulta.FieldByName('Proveedor').AsString;

  // --- 4. Observaciones ---
  if qryConsulta.FindField('Observaciones') <> nil then
    memoObservaciones.Text := qryConsulta.FieldByName('Observaciones').AsString;

  // --- 5. Cambiar modo de botón ---
  btnGuardar.Caption := 'ACTUALIZAR';

  // --- 6. Fotos ---
  CargarFotoDesdeDB(FIDSeleccionado, 1, imgFoto1);
  CargarFotoDesdeDB(FIDSeleccionado, 2, imgFoto2);
  CargarFotoDesdeDB(FIDSeleccionado, 3, imgFoto3);

  // --- 7. Cargar Fecha y Garantía ---
  if not qryConsulta.FieldByName('FechaCompra').IsNull then
    dtpFechaCompra.Date := qryConsulta.FieldByName('FechaCompra').AsDateTime;

  CalcularGarantia; // Esto hace que el aviso de colorines salga al momento
  ActualizarAvisoStock;
end;


procedure TFormPiezas.CargarFotoDesdeDB(AID: Integer; Numero: Integer; Destino: TImage);
var Q: TFDQuery; MS: TMemoryStream;
begin
  Q := TFDQuery.Create(nil); MS := TMemoryStream.Create;
  try
    Q.Connection := dmDatos.Conexion;
    Q.SQL.Text := 'SELECT Foto' + IntToStr(Numero) + ' FROM Piezas WHERE ID = :id';
    Q.ParamByName('id').AsInteger := AID;
    Q.Open;
    if not Q.Fields[0].IsNull then begin
      TBlobField(Q.Fields[0]).SaveToStream(MS);
      MS.Position := 0;
      Destino.Picture.LoadFromStream(MS);
    end else Destino.Picture := nil;
  finally MS.Free; Q.Free; end;
end;

procedure TFormPiezas.btnCargarFotoClick(Sender: TObject);
var OD: TOpenDialog; Img: TImage;
begin
  case TButton(Sender).Tag of
    1: Img := imgFoto1; 2: Img := imgFoto2; 3: Img := imgFoto3;
    else Exit;
  end;
  OD := TOpenDialog.Create(Self);
  try
    OD.Filter := 'Imágenes|*.bmp;*.jpg;*.jpeg;*.png';
    if OD.Execute then
      Img.Picture.LoadFromFile(OD.FileName);
  finally
    OD.Free;
  end;
end;

procedure TFormPiezas.btnAbrirProveedoresClick(Sender: TObject);
var F: TFormProveedores;
begin
  F := TFormProveedores.Create(Self);
  try
    F.ShowModal;
  finally
    F.Free;
    CargarProveedores;
  end;
end;

procedure TFormPiezas.FormShow(Sender: TObject);
begin
  // 1. Cargamos los datos de la base de datos
  RefrescarTabla;
  CargarProveedores;

  // 2. Aplicamos la seguridad según el usuario que hizo login
  AplicarPermisos;

  // 3. Actualizamos los contadores para que no salgan a cero
  ActualizarContadores;
end;

procedure TFormPiezas.btnVerHistorialClick(Sender: TObject);
begin
  if qryConsulta.IsEmpty then
  begin
    ShowMessage('Selecciona una pieza primero.');
    Exit;
  end;

  VerHistorial(qryConsulta.FieldByName('ID').AsInteger);
end;

procedure TFormPiezas.VerHistorial(IDPieza: Integer);
var
  QryHistorial: TFDQuery;
  FormHistorial: TForm;
  MemoHistorial: TMemo;
begin
  QryHistorial := TFDQuery.Create(nil);
  FormHistorial := TForm.Create(nil);
  try
    QryHistorial.Connection := dmDatos.Conexion;
    QryHistorial.SQL.Text :=
      'SELECT Fecha, Tipo, Detalles ' +
      'FROM Historial ' +
      'WHERE ID_Pieza = :id ' +
      'ORDER BY Fecha DESC, ID DESC';
    QryHistorial.ParamByName('id').AsInteger := IDPieza;
    QryHistorial.Open;

    FormHistorial.Caption := 'Historial de la pieza';
    FormHistorial.Width := 700;
    FormHistorial.Height := 450;
    FormHistorial.Position := poScreenCenter;

    MemoHistorial := TMemo.Create(FormHistorial);
    MemoHistorial.Parent := FormHistorial;
    MemoHistorial.Align := alClient;
    MemoHistorial.ReadOnly := True;
    MemoHistorial.ScrollBars := ssVertical;

    if QryHistorial.IsEmpty then
      MemoHistorial.Lines.Add('No hay movimientos registrados para esta pieza.')
    else
      while not QryHistorial.Eof do
      begin
        MemoHistorial.Lines.Add(
          FormatDateTime('dd/mm/yyyy hh:nn', QryHistorial.FieldByName('Fecha').AsDateTime) +
          ' | ' + QryHistorial.FieldByName('Tipo').AsString);
        MemoHistorial.Lines.Add(QryHistorial.FieldByName('Detalles').AsString);
        MemoHistorial.Lines.Add(StringOfChar('-', 70));
        QryHistorial.Next;
      end;

    FormHistorial.ShowModal;
  finally
    QryHistorial.Free;
    FormHistorial.Free;
  end;
end;

procedure TFormPiezas.btnBorrarClick(Sender: TObject);
var
  Query: TFDQuery;
begin
  // 1. Verificamos si hay algo seleccionado
  if FIDSeleccionado = 0 then
  begin
    ShowMessage('Primero selecciona una pieza haciendo doble clic en la tabla.');
    Exit;
  end;

  // 2. Pedimos confirmación al usuario
  if MessageDlg('¿Estás seguro de que deseas eliminar la pieza "' + edtNombre.Text + '"?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Query := TFDQuery.Create(nil);
    try
      Query.Connection := dmDatos.Conexion;
      Query.SQL.Text := 'DELETE FROM Piezas WHERE ID = :id';
      Query.ParamByName('id').AsInteger := FIDSeleccionado;
      Query.ExecSQL;
      RegistrarHistorialPieza('BAJA', 'Pieza eliminada. ' + ConstruirResumenPieza);

      ShowMessage('Pieza eliminada correctamente.');
      ActualizarContadores;

      LimpiarFormulario;
      RefrescarTabla; // Actualizamos el Grid
    finally
      Query.Free;
    end;
  end;
end;

procedure TFormPiezas.btnLimpiarClick(Sender: TObject);
begin
  if not ConfirmarLimpiarFormulario then Exit;
  LimpiarFormulario;
end;


procedure TFormPiezas.CargarProveedores;
var
  qryProv: TFDQuery;
begin
  qryProv := TFDQuery.Create(nil);
  try
    qryProv.Connection := dmDatos.Conexion;
    // Asegúrate de que la tabla se llame 'Proveedores' en tu DB
    qryProv.SQL.Text := 'SELECT Nombre FROM Proveedores ORDER BY Nombre ASC';
    qryProv.Open;

    cmbProveedor.Items.Clear;
    while not qryProv.Eof do
    begin
      cmbProveedor.Items.Add(qryProv.FieldByName('Nombre').AsString);
      qryProv.Next;
    end;
  finally
    qryProv.Free;
  end;
end;

procedure TFormPiezas.edtBuscarChange(Sender: TObject);
begin
  RefrescarTabla;
end;

procedure TFormPiezas.AplicarPermisos;
begin
  // Verificamos que los componentes existan antes de actuar
  if not Assigned(btnGuardar) then Exit;

  // --- VISIBILIDAD DE BOTONES ---
  btnGuardar.Visible := EsAdmin;
  btnBorrar.Visible  := EsAdmin;
  btnLimpiar.Visible := EsAdmin;
  // El botón de cerrar sesión SIEMPRE debe ser visible
  btnCerrarSesion.Visible := True;

  // --- BLOQUEO DE EDICIÓN ---
  edtNombre.ReadOnly         := not EsAdmin;
  edtReferencia.ReadOnly     := not EsAdmin;
  edtMedidas.ReadOnly       := not EsAdmin;
  memoObservaciones.ReadOnly := not EsAdmin;

  // --- BLOQUEO DE SELECTORES ---
  cmbEstado.Enabled    := EsAdmin;
  cmbProveedor.Enabled := EsAdmin;

  // --- BOTONES DE FOTOS ---
  btnCargarFoto.Enabled  := EsAdmin;
  btnCargarFoto2.Enabled := EsAdmin;
  btnCargarFoto3.Enabled := EsAdmin;

  // --- TÍTULO ---
  if EsAdmin then
    Self.Caption := 'Almacén - [ADMINISTRADOR]'
  else
    Self.Caption := 'Almacén - [MODO LECTURA]';
end;


procedure TFormPiezas.btnCerrarSesionClick(Sender: TObject);
var
  LoginForm: TFormLogin;
begin
  if FormularioTieneCambios then
    if MessageDlg('Hay datos sin guardar en la ficha actual. ¿Deseas descartarlos y cerrar sesión?',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;

  if MessageDlg('¿Desea cerrar la sesión actual?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Self.Hide;
    LoginForm := TFormLogin.Create(nil);
    try
      if LoginForm.ShowModal = mrOk then
      begin
        AplicarPermisos;
        RefrescarTabla;
        Self.Show;
      end
      else
        Application.Terminate;
    finally
      LoginForm.Free;
    end;
  end;
end;

procedure TFormPiezas.ActualizarContadores;
var
  qry: TFDQuery;
begin
  // Verificación de seguridad: si no hay etiquetas o no hay conexión, salimos
  if (lblContadorTotal = nil) or (dmDatos.Conexion = nil) then Exit;

  qry := TFDQuery.Create(nil);
  try
    qry.Connection := dmDatos.Conexion;


    // para contar por estados en una sola pasada.
    // Usamos COALESCE para que si no hay nada, devuelva 0 en vez de "vacío".
    qry.SQL.Text :=
      'SELECT ' +
      '  COUNT(*) as Total, ' +
      '  SUM(CASE WHEN UPPER(Estado) LIKE ''%REPARAR%'' THEN 1 ELSE 0 END) as CantReparar, ' +
      '  SUM(CASE WHEN UPPER(Estado) LIKE ''%NUEVA%'' THEN 1 ELSE 0 END) as CantNuevas ' +
      'FROM Piezas';

    qry.Open;

    // Asignamos usando FieldByName pero asegurando que si es NULL ponga 0
    lblContadorTotal.Caption   := 'Total: ' + IntToStr(qry.FieldByName('Total').AsInteger);
    lblContadorReparar.Caption := 'Reparar: ' + IntToStr(qry.FieldByName('CantReparar').AsInteger);
    lblContadorNuevas.Caption  := 'Nuevas: ' + IntToStr(qry.FieldByName('CantNuevas').AsInteger);

    // DEBUG: Si después de esto sigue en 0, este mensaje nos dirá si la tabla está vacía
    if qry.FieldByName('Total').AsInteger = 0 then
       OutputDebugString('Aviso: La base de datos dice que hay 0 registros.');

  finally
    qry.Free;
  end;
end;

procedure TFormPiezas.btnExportarClick(Sender: TObject);
var
  Lista: TStringList;
  Linea: string;
  SaveDialog: TSaveDialog;
begin
  if qryConsulta.IsEmpty then
  begin
    ShowMessage('No hay datos para exportar.');
    Exit;
  end;

  SaveDialog := TSaveDialog.Create(Self);
  Lista := TStringList.Create;
  try
    SaveDialog.Filter := 'Archivo CSV (*.csv)|*.csv';
    SaveDialog.FileName := 'Inventario_Piezas.csv';

    if SaveDialog.Execute then
    begin
      // 1. Crear la cabecera (los títulos de las columnas)
      Lista.Add('ID;Nombre;Referencia;Medidas;Ubicacion;Cantidad;StockMinimo;Estado;Proveedor');

      // 2. Recorrer los datos
      qryConsulta.First;
      while not qryConsulta.Eof do
      begin
        Linea := qryConsulta.FieldByName('ID').AsString + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Nombre').AsString) + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Referencia').AsString) + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Medidas').AsString) + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Ubicacion').AsString) + ';' +
                 qryConsulta.FieldByName('Cantidad').AsString + ';' +
                 qryConsulta.FieldByName('StockMinimo').AsString + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Estado').AsString) + ';' +
                 ValorCSVSeguro(qryConsulta.FieldByName('Proveedor').AsString);
        Lista.Add(Linea);
        qryConsulta.Next;
      end;

      // 3. Guardar el archivo
      Lista.SaveToFile(SaveDialog.FileName, TEncoding.UTF8);

      // --- NUEVO: Abrir automáticamente con el programa predeterminado (Excel) ---
      if MessageDlg('¡Datos exportados! ¿Deseas abrir el archivo ahora?',
                    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      begin
        // ShellExecute busca la aplicación asociada (Excel suele ser la dueña de .csv)
        ShellExecute(Handle, 'open', PChar(SaveDialog.FileName), nil, nil, SW_SHOWNORMAL);
      end;
    end;
  finally
    Lista.Free;
    SaveDialog.Free;
    // Volvemos al principio de la tabla para no dejar al usuario en la última fila
    qryConsulta.First;
  end;
end;

procedure TFormPiezas.btnImprimirFichaClick(Sender: TObject);
var
  HTML: TStringList;
  RutaArchivo, RutaF1, RutaF2, RutaF3: string;
  BaseRuta: string;
begin
  if FIDSeleccionado = 0 then
  begin
    ShowMessage('Por favor, selecciona una pieza con doble clic primero.');
    Exit;
  end;

  HTML := TStringList.Create;
  try
    BaseRuta := ExtractFilePath(ParamStr(0));
    RutaF1 := ''; RutaF2 := ''; RutaF3 := '';

    // 1. Guardamos las fotos que NO estén vacías
    if (imgFoto1.Picture.Graphic <> nil) and (not imgFoto1.Picture.Graphic.Empty) then
    begin
      RutaF1 := BaseRuta + 'temp_f1.jpg';
      imgFoto1.Picture.SaveToFile(RutaF1);
    end;

    if (imgFoto2.Picture.Graphic <> nil) and (not imgFoto2.Picture.Graphic.Empty) then
    begin
      RutaF2 := BaseRuta + 'temp_f2.jpg';
      imgFoto2.Picture.SaveToFile(RutaF2);
    end;

    if (imgFoto3.Picture.Graphic <> nil) and (not imgFoto3.Picture.Graphic.Empty) then
    begin
      RutaF3 := BaseRuta + 'temp_f3.jpg';
      imgFoto3.Picture.SaveToFile(RutaF3);
    end;

    // 2. Construcción del HTML
    HTML.Add('<html><body style="font-family: Segoe UI, Arial; padding: 30px; color: #2C3E50;">');

    // Título e ID
    HTML.Add('<div style="border-bottom: 3px solid #2C3E50; margin-bottom: 20px; display: flex; justify-content: space-between;">');
    HTML.Add('  <h1>INFORME TÉCNICO DE PIEZA</h1>');
    HTML.Add('  <h2 style="color: #7F8C8D;">ID: ' + IntToStr(FIDSeleccionado) + '</h2>');
    HTML.Add('</div>');

    // Tabla de Datos
    HTML.Add('<div style="background: #F4F7F6; padding: 20px; border-radius: 8px; margin-bottom: 20px;">');
    HTML.Add('  <table style="width: 100%; font-size: 16px;">');
    HTML.Add('    <tr><td><strong>Nombre:</strong> ' + EscapeHTML(edtNombre.Text) + '</td><td><strong>Referencia:</strong> ' + EscapeHTML(edtReferencia.Text) + '</td></tr>');
    HTML.Add('    <tr><td><strong>Estado:</strong> ' + EscapeHTML(cmbEstado.Text) + '</td><td><strong>Proveedor:</strong> ' + EscapeHTML(cmbProveedor.Text) + '</td></tr>');
    HTML.Add('    <tr><td><strong>Medidas:</strong> ' + EscapeHTML(edtMedidas.Text) + '</td><td><strong>Ubicación:</strong> ' + EscapeHTML(edtUbicacion.Text) + '</td></tr>');
    HTML.Add('    <tr><td><strong>Cantidad:</strong> ' + EscapeHTML(edtCantidad.Text) + '</td><td><strong>Stock mínimo:</strong> ' + EscapeHTML(edtStockMinimo.Text) + '</td></tr>');
    HTML.Add('  </table>');
    HTML.Add('</div>');

    // Observaciones
    HTML.Add('<div style="margin-bottom: 20px;">');
    HTML.Add('  <strong>Observaciones:</strong><br>');
    HTML.Add('  <p style="background: #FFF; border: 1px solid #DDD; padding: 10px; min-height: 60px;">' +
             StringReplace(
               StringReplace(EscapeHTML(memoObservaciones.Text), #13#10, '<br>', [rfReplaceAll]),
               #10, '<br>', [rfReplaceAll]) + '</p>');
    HTML.Add('</div>');

    // --- SECCIÓN DE GALERÍA DE FOTOS ---
    HTML.Add('<div style="margin-top: 30px;">');
    HTML.Add('  <h3 style="border-bottom: 1px solid #CCC; padding-bottom: 5px;">Galería de Imágenes</h3>');
    HTML.Add('  <div style="display: flex; flex-wrap: wrap; gap: 15px; justify-content: center; margin-top: 15px;">');

    if RutaF1 <> '' then
      HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF1 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Principal</b></div>');

    if RutaF2 <> '' then
      HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF2 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Detalle 2</b></div>');

    if RutaF3 <> '' then
      HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF3 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Detalle 3</b></div>');

    HTML.Add('  </div>');
    HTML.Add('</div>');

    // Botón Imprimir
    HTML.Add('<br><br><button onclick="window.print()" style="padding: 10px 20px; cursor: pointer;">Imprimir Documento</button>');
    HTML.Add('</body></html>');

    // 3. Guardar y abrir
    RutaArchivo := BaseRuta + 'Ficha_Completa.html';
    HTML.SaveToFile(RutaArchivo, TEncoding.UTF8);
    ShellExecute(Handle, 'open', PChar(RutaArchivo), nil, nil, SW_SHOWNORMAL);

  finally
    HTML.Free;
  end;
end;

procedure TFormPiezas.dtpFechaCompraChange(Sender: TObject);
begin
  CalcularGarantia;
end;

procedure TFormPiezas.edtStockChange(Sender: TObject);
begin
  ActualizarAvisoStock;
end;

procedure TFormPiezas.LimpiarFormulario;
begin
  FIDSeleccionado := 0;
  btnGuardar.Caption := 'GUARDAR';
  edtNombre.Clear;
  edtReferencia.Clear;
  edtMedidas.Clear;
  edtUbicacion.Clear;
  edtCantidad.Text := '1';
  edtStockMinimo.Text := '0';
  memoObservaciones.Clear;
  imgFoto1.Picture := nil;
  imgFoto2.Picture := nil;
  imgFoto3.Picture := nil;
  cmbEstado.ItemIndex := -1;
  CargarProveedores;
  cmbProveedor.ItemIndex := -1;
  dtpFechaCompra.Date := Date;
  CalcularGarantia;
  ActualizarAvisoStock;
  edtNombre.SetFocus;
end;

function TFormPiezas.ValidarDatosPieza: Boolean;
var
  Cantidad, StockMinimo: Integer;
begin
  Result := False;

  if TextoNormalizado(edtNombre.Text) = '' then
  begin
    ShowMessage('El nombre de la pieza es obligatorio.');
    edtNombre.SetFocus;
    Exit;
  end;

  if TextoNormalizado(edtReferencia.Text) = '' then
  begin
    ShowMessage('La referencia es obligatoria.');
    edtReferencia.SetFocus;
    Exit;
  end;

  if TextoNormalizado(cmbEstado.Text) = '' then
  begin
    ShowMessage('Selecciona el estado de la pieza.');
    cmbEstado.SetFocus;
    Exit;
  end;

  if (Pos('REPARAR', UpperCase(TextoNormalizado(cmbEstado.Text))) > 0) and
     (TextoNormalizado(cmbProveedor.Text) = '') then
  begin
    ShowMessage('Las piezas en reparación deben tener un proveedor asignado.');
    cmbProveedor.SetFocus;
    Exit;
  end;

  if dtpFechaCompra.Date > Date then
  begin
    ShowMessage('La fecha de compra o reparación no puede ser futura.');
    dtpFechaCompra.SetFocus;
    Exit;
  end;

  if not TryStrToInt(TextoNormalizado(edtCantidad.Text), Cantidad) then
  begin
    ShowMessage('La cantidad debe ser un número entero.');
    edtCantidad.SetFocus;
    Exit;
  end;

  if Cantidad < 0 then
  begin
    ShowMessage('La cantidad no puede ser negativa.');
    edtCantidad.SetFocus;
    Exit;
  end;

  if not TryStrToInt(TextoNormalizado(edtStockMinimo.Text), StockMinimo) then
  begin
    ShowMessage('El stock mínimo debe ser un número entero.');
    edtStockMinimo.SetFocus;
    Exit;
  end;

  if StockMinimo < 0 then
  begin
    ShowMessage('El stock mínimo no puede ser negativo.');
    edtStockMinimo.SetFocus;
    Exit;
  end;

  Result := True;
end;

function TFormPiezas.FormularioTieneCambios: Boolean;
begin
  Result :=
    (FIDSeleccionado <> 0) or
    (TextoNormalizado(edtNombre.Text) <> '') or
    (TextoNormalizado(edtReferencia.Text) <> '') or
    (TextoNormalizado(edtMedidas.Text) <> '') or
    (TextoNormalizado(edtUbicacion.Text) <> '') or
    (TextoNormalizado(edtCantidad.Text) <> '1') or
    (TextoNormalizado(edtStockMinimo.Text) <> '0') or
    (TextoNormalizado(cmbEstado.Text) <> '') or
    (TextoNormalizado(cmbProveedor.Text) <> '') or
    (Trim(memoObservaciones.Text) <> '') or
    Assigned(imgFoto1.Picture.Graphic) or
    Assigned(imgFoto2.Picture.Graphic) or
    Assigned(imgFoto3.Picture.Graphic) or
    (Trunc(dtpFechaCompra.Date) <> Trunc(Date));
end;

function TFormPiezas.ConfirmarLimpiarFormulario: Boolean;
begin
  if not FormularioTieneCambios then
    Exit(True);

  Result := MessageDlg('Se perderán los datos no guardados. ¿Quieres limpiar la ficha?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure TFormPiezas.RegistrarHistorialPieza(const ATipo, ADetalles: string);
var
  Query: TFDQuery;
begin
  if FIDSeleccionado = 0 then Exit;

  Query := TFDQuery.Create(nil);
  try
    Query.Connection := dmDatos.Conexion;
    Query.SQL.Text :=
      'INSERT INTO Historial (ID_Pieza, Tipo, Fecha, Detalles) ' +
      'VALUES (:id, :tipo, :fecha, :detalles)';
    Query.ParamByName('id').AsInteger := FIDSeleccionado;
    Query.ParamByName('tipo').AsString := ATipo;
    Query.ParamByName('fecha').AsDateTime := Now;
    Query.ParamByName('detalles').AsString := ADetalles;
    Query.ExecSQL;
  finally
    Query.Free;
  end;
end;

function TFormPiezas.ConstruirResumenPieza: string;
begin
  Result :=
    'Nombre: ' + TextoNormalizado(edtNombre.Text) + '; ' +
    'Referencia: ' + TextoNormalizado(edtReferencia.Text) + '; ' +
    'Ubicación: ' + TextoNormalizado(edtUbicacion.Text) + '; ' +
    'Cantidad: ' + TextoNormalizado(edtCantidad.Text) + '; ' +
    'Stock mínimo: ' + TextoNormalizado(edtStockMinimo.Text) + '; ' +
    'Estado: ' + TextoNormalizado(cmbEstado.Text) + '; ' +
    'Proveedor: ' + TextoNormalizado(cmbProveedor.Text) + '; ' +
    'Fecha: ' + DateToStr(dtpFechaCompra.Date);
end;

procedure TFormPiezas.ActualizarAvisoStock;
var
  Cantidad, StockMinimo: Integer;
begin
  if not TryStrToInt(TextoNormalizado(edtCantidad.Text), Cantidad) then
    Cantidad := 0;

  if not TryStrToInt(TextoNormalizado(edtStockMinimo.Text), StockMinimo) then
    StockMinimo := 0;

  if Cantidad <= StockMinimo then
  begin
    lblAvisoStock.Caption := 'Stock bajo o al límite';
    lblAvisoStock.Font.Color := clRed;
  end
  else
  begin
    lblAvisoStock.Caption := 'Stock correcto';
    lblAvisoStock.Font.Color := clGreen;
  end;
end;

procedure TFormPiezas.CalcularGarantia;
var
  FechaFin: TDateTime;
  DiasRestantes: Integer;
begin
  // Sumamos 1 año (365 días) a la fecha de compra
  FechaFin := IncYear(dtpFechaCompra.Date, 1);
  DiasRestantes := DaysBetween(Now, FechaFin);

  if Now > FechaFin then
  begin
    lblAvisoGarantia.Caption := '⚠️ GARANTÍA CADUCADA';
    lblAvisoGarantia.Font.Color := clRed;
  end
  else if DiasRestantes < 30 then
  begin
    lblAvisoGarantia.Caption := '⏳ EXPIRA EN ' + IntToStr(DiasRestantes) + ' DÍAS';
    lblAvisoGarantia.Font.Color := $0000A5FF; // Naranja
  end
  else
  begin
    lblAvisoGarantia.Caption := '✅ EN GARANTÍA';
    lblAvisoGarantia.Font.Color := clGreen;
  end;
end;

procedure TFormPiezas.imgFotoDblClick(Sender: TObject);
var
  FormZoom: TForm;
  ImgZoom: TImage;
begin
  // Verificamos que hemos hecho clic en una imagen y que no esté vacía
  if (Sender is TImage) and (TImage(Sender).Picture.Graphic <> nil) and (not TImage(Sender).Picture.Graphic.Empty) then
  begin
    // 1. Creamos una ventana nueva desde cero
    FormZoom := TForm.Create(nil);
    try
      FormZoom.Caption := 'Vista Ampliada de la Pieza';
      FormZoom.Position := poScreenCenter;
      FormZoom.Width := 800;  // Tamaño grande para la foto
      FormZoom.Height := 600;
      FormZoom.Color := clBlack; // Fondo negro para que resalte la imagen

      // 2. Creamos el componente de imagen dentro de esa ventana
      ImgZoom := TImage.Create(FormZoom);
      ImgZoom.Parent := FormZoom;
      ImgZoom.Align := alClient;      // Que ocupe toda la ventana nueva
      ImgZoom.Proportional := True;   // Que no se deforme
      ImgZoom.Center := True;         // Centrada

      // 3. Copiamos la foto que hemos pulsado
      ImgZoom.Picture.Assign(TImage(Sender).Picture);

      // 4. Mostramos la ventana y esperamos a que el usuario la cierre (ShowModal)
      FormZoom.ShowModal;
    finally
      // 5. Al cerrar, liberamos la memoria de esa ventana
      FormZoom.Free;
    end;
  end;
end;
procedure TFormPiezas.btnAyudaClick(Sender: TObject);
var
  FormHelp: TForm;
  MemoHelp: TRichEdit;
begin
  FormHelp := TForm.Create(nil);
  try
    FormHelp.Caption := 'Guía de Usuario - Sistema de Almacén';
    FormHelp.Width := 760;
    FormHelp.Height := 680;
    FormHelp.Position := poScreenCenter;
    FormHelp.Font.Name := 'Segoe UI';

    MemoHelp := TRichEdit.Create(FormHelp);
    MemoHelp.Parent := FormHelp;
    MemoHelp.Align := alClient;
    MemoHelp.ReadOnly := True;
    MemoHelp.ScrollBars := ssVertical;
    MemoHelp.Font.Size := 11;
    MemoHelp.WantReturns := False;
    MemoHelp.WordWrap := True;

    // Contenido del manual
    MemoHelp.Lines.Add('MANUAL DE USO COMPLETO - GESTIÓN DE ALMACÉN');
    MemoHelp.Lines.Add('==============================================================');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('1) OBJETIVO DE LA APLICACIÓN');
    MemoHelp.Lines.Add('   Esta aplicación permite registrar piezas, controlar stock,');
    MemoHelp.Lines.Add('   vigilar garantías, gestionar proveedores y consultar historial.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('2) ACCESO Y PERMISOS');
    MemoHelp.Lines.Add('   - ADMIN: puede crear, editar y borrar piezas/proveedores.');
    MemoHelp.Lines.Add('   - USER: modo lectura (consulta y navegación).');
    MemoHelp.Lines.Add('   - "Cambiar Usuario": cierra sesión y vuelve al login.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('3) FICHA DE PIEZA (PANEL IZQUIERDO)');
    MemoHelp.Lines.Add('   Campos principales: Nombre, Referencia, Medidas, Ubicación,');
    MemoHelp.Lines.Add('   Cantidad, Stock mínimo, Fecha compra/reparación, Estado,');
    MemoHelp.Lines.Add('   Proveedor y Observaciones.');
    MemoHelp.Lines.Add('   Reglas importantes:');
    MemoHelp.Lines.Add('   - Nombre y Referencia son obligatorios y no duplicados.');
    MemoHelp.Lines.Add('   - Cantidad y Stock mínimo deben ser enteros >= 0.');
    MemoHelp.Lines.Add('   - La fecha no puede ser futura.');
    MemoHelp.Lines.Add('   - Si el estado es "Reparar", debe tener proveedor asignado.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('4) GUARDA / ACTUALIZA / BORRA');
    MemoHelp.Lines.Add('   - Guardar: crea una pieza nueva o actualiza la seleccionada.');
    MemoHelp.Lines.Add('   - Doble clic en la tabla inferior para cargar una pieza.');
    MemoHelp.Lines.Add('   - Borrar: elimina la pieza seleccionada (con confirmación).');
    MemoHelp.Lines.Add('   - Nuevo: limpia la ficha para empezar otra carga.');
    MemoHelp.Lines.Add('   - Si hay datos sin guardar, la app pide confirmación.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('5) STOCK Y GARANTÍA (AVISOS EN LA FICHA)');
    MemoHelp.Lines.Add('   Stock:');
    MemoHelp.Lines.Add('   - "Stock bajo o al límite" cuando Cantidad <= Stock mínimo.');
    MemoHelp.Lines.Add('   - "Stock correcto" cuando Cantidad > Stock mínimo.');
    MemoHelp.Lines.Add('   Garantía (fecha + 1 año):');
    MemoHelp.Lines.Add('   - EN GARANTÍA (verde).');
    MemoHelp.Lines.Add('   - EXPIRA EN X DÍAS cuando quedan menos de 30 días.');
    MemoHelp.Lines.Add('   - GARANTÍA CADUCADA cuando ya venció.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('6) FOTOS Y DOCUMENTACIÓN VISUAL');
    MemoHelp.Lines.Add('   - Cargar Foto 1/2/3 para adjuntar imágenes de la pieza.');
    MemoHelp.Lines.Add('   - Doble clic sobre una foto para verla ampliada.');
    MemoHelp.Lines.Add('   - Las fotos quedan guardadas en la base de datos.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('7) TABLA INFERIOR, FILTRO Y CONTADORES');
    MemoHelp.Lines.Add('   - "Filtrar por nombre o referencia" busca en tiempo real.');
    MemoHelp.Lines.Add('   - Contadores muestran: Total, Reparar y Nuevas.');
    MemoHelp.Lines.Add('   - Doble clic en una fila para editar la pieza.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('8) HISTORIAL DE MOVIMIENTOS');
    MemoHelp.Lines.Add('   - Botón "Historial": muestra eventos de ALTA, MODIFICACIÓN y BAJA.');
    MemoHelp.Lines.Add('   - Guarda fecha/hora y detalle resumido de cambios.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('9) PROVEEDORES');
    MemoHelp.Lines.Add('   - Botón "Proveedor": abre la gestión de proveedores.');
    MemoHelp.Lines.Add('   - Permite alta, edición, búsqueda y borrado (si no está en uso).');
    MemoHelp.Lines.Add('   - Validaciones: nombre obligatorio, email y teléfono válidos.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('10) EXPORTAR E IMPRIMIR');
    MemoHelp.Lines.Add('   - "Exportar a Excel": genera un CSV del inventario filtrado.');
    MemoHelp.Lines.Add('   - "Imprimir": crea una ficha HTML con datos y galería de fotos.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('11) RESUMEN OPERATIVO');
    MemoHelp.Lines.Add('   - Botón "RESUMEN" (cabecera): abre panel de alertas con:');
    MemoHelp.Lines.Add('     a) Stock bajo o al límite.');
    MemoHelp.Lines.Add('     b) Garantías próximas a vencer (30 días).');
    MemoHelp.Lines.Add('     c) Piezas en reparación.');
    MemoHelp.Lines.Add('   - Cada bloque indica su total y se actualiza al abrir.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('12) RESPALDO Y ESTABILIDAD');
    MemoHelp.Lines.Add('   - Se crea backup automático diario de la base de datos.');
    MemoHelp.Lines.Add('   - La base usa configuración para reducir bloqueos (database locked).');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('SUGERENCIA DE USO DIARIO');
    MemoHelp.Lines.Add('   1. Buscar o cargar pieza.');
    MemoHelp.Lines.Add('   2. Actualizar cantidad/estado/proveedor.');
    MemoHelp.Lines.Add('   3. Guardar cambios.');
    MemoHelp.Lines.Add('   4. Revisar RESUMEN para priorizar acciones.');
    MemoHelp.Lines.Add('   5. Consultar Historial y exportar cuando haga falta.');

    FormHelp.ShowModal;
  finally
    FormHelp.Free;
  end;
end;

procedure TFormPiezas.btnResumenClick(Sender: TObject);
var
  FormResumen: TFormResumen;
begin
  FormResumen := TFormResumen.Create(Self);
  try
    FormResumen.ShowModal;
  finally
    FormResumen.Free;
  end;
end;
end.
