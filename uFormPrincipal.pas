 unit uFormPrincipal;

interface

uses
  Winapi.Windows,
  Winapi.ShellAPI,
  Winapi.Messages,
  Vcl.DBGrids,
  System.SysUtils,
  System.Variants,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Dialogs,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.Imaging.jpeg,
  Vcl.Imaging.pngimage,
  Data.DB,
  System.UITypes,
  FireDAC.Comp.Client,
  FireDAC.Stan.Param,
  FireDAC.VCLUI.Wait,
  FireDAC.Phys.SQLiteDef,
  FireDAC.Comp.UI,
  FireDAC.DApt,
  Vcl.ComCtrls,
  System.DateUtils,
  uSeguridad,
  uDM,
  uFormProveedores,
  uFormLogin,
  uFormUsuarios,
  System.IOUtils;

type
  TFormPiezas = class(TForm)
    procedure FormShow(Sender: TObject);
  private
    FIDSeleccionado: Integer;

    { Componentes }
    lblNombre, lblMedidas, lblEstado, lblProveedor, lblReferencia,
    lblContadorTotal, lblContadorReparar, lblContadorNuevas,
    lblFechaCompra, lblAvisoGarantia: TLabel;
    edtNombre, edtMedidas, edtBuscar, edtReferencia: TEdit;
    memoObservaciones: TMemo;
    cmbEstado, cmbProveedor: TComboBox;
    btnGuardar, btnCargarFoto, btnCargarFoto2, btnCargarFoto3,
    btnHistorial, btnBorrar, btnLimpiar, btnAbrirProveedores,
    btnCerrarSesion, btnExportar, btnImprimirFicha, btnAyuda, btnGestionUsuarios: TButton;
    imgFoto1, imgFoto2, imgFoto3: TImage;
    gridPiezas: TDBGrid;
    pnlEstadisticas: TPanel;
    dsPiezas: TDataSource;
    qryConsulta: TFDQuery;
    dtpFechaCompra: TDateTimePicker;

    { Métodos Internos }
    procedure CargarProveedores;
    procedure RefrescarTabla;
    procedure CrearComponentes;
    procedure AplicarPermisos;
    procedure ConfigurarColumnasGrid;
    procedure ActualizarContadores;
    procedure CalcularGarantia;
    procedure imgFotoDblClick(Sender: TObject);

    { Eventos }
    procedure btnCargarFotoClick(Sender: TObject);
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
    procedure btnGestionUsuariosClick(Sender: TObject);
    procedure btnAyudaClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure CargarFotoDesdeDB(AID: Integer; Numero: Integer; Destino: TImage);
    procedure VerHistorial(IDPieza: Integer);
  end;

var
  FormPiezas: TFormPiezas;

implementation

{$R *.dfm}

constructor TFormPiezas.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  CrearComponentes;
  AplicarPermisos;
end;

procedure TFormPiezas.FormShow(Sender: TObject);
begin
  RefrescarTabla;
  CargarProveedores;
  AplicarPermisos;
  ActualizarContadores;
end;

procedure TFormPiezas.ConfigurarColumnasGrid;
begin
  gridPiezas.Columns.RebuildColumns;
  if gridPiezas.Columns.Count >= 7 then
  begin
    gridPiezas.Columns[0].Width := 30;  // ID
    gridPiezas.Columns[1].Width := 150; // Nombre
    gridPiezas.Columns[2].Width := 100; // Referencia
    gridPiezas.Columns[3].Width := 80;  // Medidas
    gridPiezas.Columns[4].Width := 100; // Estado
    gridPiezas.Columns[5].Width := 120; // Proveedor
    gridPiezas.Columns[6].Visible := False; // Ocultamos Observaciones
  end;
end;

procedure TFormPiezas.CrearComponentes;
var
  lblBuscar: TLabel;
begin
  { 1. Configuración básica del Form }
  Self.Caption := 'Gestión de Almacén - Mantenimiento';
  Self.Position := poScreenCenter;
  Self.Width := 650;
  Self.Height := 900;

  { 2. OBJETOS DE BASE DE DATOS }
  qryConsulta := TFDQuery.Create(Self);
  qryConsulta.Connection := dmDatos.Conexion;
  dsPiezas := TDataSource.Create(Self);
  dsPiezas.DataSet := qryConsulta;

  { 3. CREACIÓN DE COMPONENTES }
  lblNombre := TLabel.Create(Self); lblNombre.Parent := Self;
  lblNombre.Caption := 'Nombre de la pieza:';
  lblNombre.SetBounds(20, 20, 150, 20);
  edtNombre := TEdit.Create(Self); edtNombre.Parent := Self;
  edtNombre.SetBounds(20, 40, 250, 25);

  lblReferencia := TLabel.Create(Self); lblReferencia.Parent := Self;
  lblReferencia.Caption := 'Referencia única:';
  lblReferencia.SetBounds(20, 75, 180, 20);
  edtReferencia := TEdit.Create(Self); edtReferencia.Parent := Self;
  edtReferencia.SetBounds(20, 95, 250, 25);

  lblMedidas := TLabel.Create(Self); lblMedidas.Parent := Self;
  lblMedidas.Caption := 'Medidas:';
  lblMedidas.SetBounds(20, 130, 150, 20);
  edtMedidas := TEdit.Create(Self); edtMedidas.Parent := Self;
  edtMedidas.SetBounds(20, 150, 250, 25);

  lblFechaCompra := TLabel.Create(Self); lblFechaCompra.Parent := Self;
  lblFechaCompra.Caption := 'Fecha compra/reparación:';
  lblFechaCompra.SetBounds(20, 550, 180, 20);

  dtpFechaCompra := TDateTimePicker.Create(Self); dtpFechaCompra.Parent := Self;
  dtpFechaCompra.SetBounds(20, 570, 150, 25);
  dtpFechaCompra.Date := Now;

  lblAvisoGarantia := TLabel.Create(Self); lblAvisoGarantia.Parent := Self;
  lblAvisoGarantia.SetBounds(180, 573, 250, 20);
  lblAvisoGarantia.Font.Style := [fsBold];
  lblAvisoGarantia.Caption := '';

  lblEstado := TLabel.Create(Self); lblEstado.Parent := Self;
  lblEstado.Caption := 'Estado de la pieza:';
  lblEstado.SetBounds(20, 185, 150, 20);
  cmbEstado := TComboBox.Create(Self); cmbEstado.Parent := Self;
  cmbEstado.Style := csDropDownList;
  cmbEstado.Items.Add('Nueva');
  cmbEstado.Items.Add('Reparar (Enviada al proveedor)');
  cmbEstado.SetBounds(20, 205, 250, 25);

  lblProveedor := TLabel.Create(Self); lblProveedor.Parent := Self;
  lblProveedor.Caption := 'Proveedor asignado:';
  lblProveedor.SetBounds(20, 240, 150, 20);
  cmbProveedor := TComboBox.Create(Self); cmbProveedor.Parent := Self;
  cmbProveedor.Style := csDropDownList;
  cmbProveedor.SetBounds(20, 260, 250, 25);

  memoObservaciones := TMemo.Create(Self); memoObservaciones.Parent := Self;
  memoObservaciones.SetBounds(20, 295, 250, 80);

  { 4. BOTONES Y PANEL ESTADÍSTICAS }
  btnGuardar := TButton.Create(Self); btnGuardar.Parent := Self;
  btnGuardar.Caption := 'GUARDAR';
  btnGuardar.SetBounds(20, 385, 85, 35);

  btnBorrar := TButton.Create(Self); btnBorrar.Parent := Self;
  btnBorrar.Caption := 'BORRAR';
  btnBorrar.SetBounds(110, 385, 85, 35);

  btnLimpiar := TButton.Create(Self); btnLimpiar.Parent := Self;
  btnLimpiar.Caption := 'NUEVO';
  btnLimpiar.SetBounds(200, 385, 85, 35);

  btnHistorial := TButton.Create(Self); btnHistorial.Parent := Self;
  btnHistorial.Caption := 'HISTORIAL';
  btnHistorial.SetBounds(20, 430, 85, 30);

  btnAbrirProveedores := TButton.Create(Self); btnAbrirProveedores.Parent := Self;
  btnAbrirProveedores.Caption := 'PROVEEDORES';
  btnAbrirProveedores.SetBounds(110, 430, 95, 30);

  btnImprimirFicha := TButton.Create(Self); btnImprimirFicha.Parent := Self;
  btnImprimirFicha.Caption := 'IMPRIMIR FICHA';
  btnImprimirFicha.SetBounds(210, 430, 105, 30);

  btnGestionUsuarios := TButton.Create(Self); btnGestionUsuarios.Parent := Self;
  btnGestionUsuarios.Caption := '👥 USUARIOS';
  btnGestionUsuarios.SetBounds(20, 470, 140, 30);

  pnlEstadisticas := TPanel.Create(Self); pnlEstadisticas.Parent := Self;
  pnlEstadisticas.SetBounds(330, 410, 280, 50);
  pnlEstadisticas.BevelOuter := bvNone;
  pnlEstadisticas.Color := $00F3F3F3;
  pnlEstadisticas.ParentBackground := False;

  lblContadorTotal := TLabel.Create(pnlEstadisticas); lblContadorTotal.Parent := pnlEstadisticas;
  lblContadorTotal.SetBounds(10, 15, 80, 20); lblContadorTotal.Font.Style := [fsBold];
  lblContadorTotal.Caption := 'Total: 0';

  lblContadorReparar := TLabel.Create(pnlEstadisticas); lblContadorReparar.Parent := pnlEstadisticas;
  lblContadorReparar.SetBounds(100, 15, 90, 20); lblContadorReparar.Font.Color := clRed;
  lblContadorReparar.Caption := 'Reparar: 0';

  lblContadorNuevas := TLabel.Create(pnlEstadisticas); lblContadorNuevas.Parent := pnlEstadisticas;
  lblContadorNuevas.SetBounds(200, 15, 80, 20); lblContadorNuevas.Font.Color := $00804000;
  lblContadorNuevas.Caption := 'Nuevas: 0';

  { 5. BUSCADOR Y EXPORTAR }
  lblBuscar := TLabel.Create(Self); lblBuscar.Parent := Self;
  lblBuscar.Caption := 'Filtrar nombre o Ref:';
  lblBuscar.SetBounds(20, 610, 140, 20);

  edtBuscar := TEdit.Create(Self); edtBuscar.Parent := Self;
  edtBuscar.SetBounds(160, 608, 180, 25);

  btnExportar := TButton.Create(Self); btnExportar.Parent := Self;
  btnExportar.Caption := 'Exportar a Excel';
  btnExportar.SetBounds(350, 608, 150, 25);

  { 6. GRID Y FOTOS }
  gridPiezas := TDBGrid.Create(Self); gridPiezas.Parent := Self;
  gridPiezas.DataSource := dsPiezas;
  gridPiezas.SetBounds(20, 645, 600, 180);
  gridPiezas.Options := gridPiezas.Options + [dgRowSelect];
  gridPiezas.ReadOnly := True;

  imgFoto1 := TImage.Create(Self); imgFoto1.Parent := Self;
  imgFoto1.SetBounds(320, 40, 280, 180);
  imgFoto1.Proportional := True; imgFoto1.Stretch := True; imgFoto1.Center := True;

  btnCargarFoto := TButton.Create(Self); btnCargarFoto.Parent := Self;
  btnCargarFoto.Caption := 'Cargar imagen 1';
  btnCargarFoto.SetBounds(320, 225, 280, 25); btnCargarFoto.Tag := 1;

  imgFoto2 := TImage.Create(Self); imgFoto2.Parent := Self;
  imgFoto2.SetBounds(320, 265, 135, 100); imgFoto2.Proportional := True; imgFoto2.Stretch := True;

  btnCargarFoto2 := TButton.Create(Self); btnCargarFoto2.Parent := Self;
  btnCargarFoto2.Caption := 'Imagen 2';
  btnCargarFoto2.SetBounds(320, 370, 135, 25); btnCargarFoto2.Tag := 2;

  btnAyuda := TButton.Create(Self); btnAyuda.Parent := Self;
  btnAyuda.Caption := '❓ AYUDA / GUÍA';
  btnAyuda.SetBounds(500, 10, 120, 30);

  imgFoto3 := TImage.Create(Self); imgFoto3.Parent := Self;
  imgFoto3.SetBounds(465, 265, 135, 100); imgFoto3.Proportional := True; imgFoto3.Stretch := True;

  btnCargarFoto3 := TButton.Create(Self); btnCargarFoto3.Parent := Self;
  btnCargarFoto3.Caption := 'Imagen 3';
  btnCargarFoto3.SetBounds(465, 370, 135, 25); btnCargarFoto3.Tag := 3;

  btnCerrarSesion := TButton.Create(Self); btnCerrarSesion.Parent := Self;
  btnCerrarSesion.Caption := 'Cambiar usuario';
  btnCerrarSesion.SetBounds(450, 815, 170, 30); btnCerrarSesion.Cursor := crHandPoint;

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
  btnGestionUsuarios.OnClick := btnGestionUsuariosClick;
  btnAyuda.OnClick := btnAyudaClick;
  edtBuscar.OnChange := edtBuscarChange;
  gridPiezas.OnDblClick := gridPiezasDblClick;
  imgFoto1.OnDblClick := imgFotoDblClick;
  imgFoto2.OnDblClick := imgFotoDblClick;
  imgFoto3.OnDblClick := imgFotoDblClick;
end;

procedure TFormPiezas.RefrescarTabla;
begin
  if (edtBuscar = nil) or (qryConsulta = nil) or (gridPiezas = nil) then Exit;

  qryConsulta.SQL.Text :=
    'SELECT ID, CAST(Nombre AS VARCHAR(100)) as Nombre, CAST(Referencia AS VARCHAR(50)) as Referencia, ' +
    'CAST(Medidas AS VARCHAR(50)) as Medidas, CAST(Estado AS VARCHAR(50)) as Estado, ' +
    'CAST(Proveedor AS VARCHAR(100)) as Proveedor, FechaCompra, Observaciones FROM Piezas ' +
    'WHERE Nombre LIKE :busc OR Referencia LIKE :busc ORDER BY ID DESC';

  qryConsulta.ParamByName('busc').AsString := '%' + edtBuscar.Text + '%';
  qryConsulta.Open;

  ConfigurarColumnasGrid;
  ActualizarContadores;
end;

procedure TFormPiezas.btnGuardarClick(Sender: TObject);
var
  Query: TFDQuery;
  MS1, MS2, MS3: TMemoryStream;
begin
  if (Trim(edtNombre.Text) = '') or (Trim(edtReferencia.Text) = '') then
  begin
    ShowMessage('El nombre y la referencia son obligatorios');
    Exit;
  end;

  // Usamos el optimizador global para la verificación rápida de duplicados
  Query := dmDatos.EjecutarConsulta(
    'SELECT COUNT(*) FROM Piezas WHERE (Nombre = :n OR Referencia = :ref) AND ID <> :id',
    [Trim(edtNombre.Text), Trim(edtReferencia.Text), FIDSeleccionado]
  );
  try
    if Query.Fields[0].AsInteger > 0 then
    begin
      ShowMessage('Error: Ya existe otra pieza con ese nombre o referencia.');
      Exit;
    end;
  finally
    Query.Free;
  end;

  MS1 := TMemoryStream.Create; MS2 := TMemoryStream.Create; MS3 := TMemoryStream.Create;
  Query := TFDQuery.Create(nil);
  try
    Query.Connection := dmDatos.Conexion;
    if (imgFoto1.Picture.Graphic <> nil) then imgFoto1.Picture.Graphic.SaveToStream(MS1);
    if (imgFoto2.Picture.Graphic <> nil) then imgFoto2.Picture.Graphic.SaveToStream(MS2);
    if (imgFoto3.Picture.Graphic <> nil) then imgFoto3.Picture.Graphic.SaveToStream(MS3);
    MS1.Position := 0; MS2.Position := 0; MS3.Position := 0;

    if FIDSeleccionado = 0 then
      Query.SQL.Text := 'INSERT INTO Piezas (Nombre, Referencia, Medidas, Estado, Proveedor, Observaciones, Foto1, Foto2, Foto3, FechaCompra) VALUES (:n, :ref, :m, :e, :p, :o, :f1, :f2, :f3, :fec)'
    else
      Query.SQL.Text := 'UPDATE Piezas SET Nombre=:n, Referencia=:ref, Medidas=:m, Estado=:e, Proveedor=:p, Observaciones=:o, Foto1=:f1, Foto2=:f2, Foto3=:f3, FechaCompra=:fec WHERE ID=:id';

    Query.ParamByName('n').AsString := edtNombre.Text;
    Query.ParamByName('ref').AsString := edtReferencia.Text;
    Query.ParamByName('m').AsString := edtMedidas.Text;
    Query.ParamByName('e').AsString := cmbEstado.Text;
    Query.ParamByName('p').AsString := cmbProveedor.Text;
    Query.ParamByName('o').AsString := memoObservaciones.Text;
    Query.ParamByName('f1').LoadFromStream(MS1, ftBlob);
    Query.ParamByName('f2').LoadFromStream(MS2, ftBlob);
    Query.ParamByName('f3').LoadFromStream(MS3, ftBlob);
    Query.ParamByName('fec').AsDateTime := dtpFechaCompra.Date;

    if FIDSeleccionado > 0 then Query.ParamByName('id').AsInteger := FIDSeleccionado;
    Query.ExecSQL;

    // Guardamos un movimiento sencillo cada vez que se crea o modifica una pieza.
    Query.Close;
    Query.SQL.Text :=
      'INSERT INTO Historial (ID_Pieza, Tipo, Fecha, Detalles) ' +
      'VALUES (:id, :tipo, CURRENT_TIMESTAMP, :detalles)';
    if FIDSeleccionado = 0 then
    begin
      Query.Close;
      Query.SQL.Text := 'SELECT last_insert_rowid() AS ID';
      Query.Open;
      FIDSeleccionado := Query.FieldByName('ID').AsInteger;
      Query.Close;
      Query.SQL.Text :=
        'INSERT INTO Historial (ID_Pieza, Tipo, Fecha, Detalles) ' +
        'VALUES (:id, ''ALTA'', CURRENT_TIMESTAMP, :detalles)';
      Query.ParamByName('id').AsInteger := FIDSeleccionado;
      Query.ParamByName('detalles').AsString := 'Pieza creada';
    end
    else
    begin
      Query.ParamByName('id').AsInteger := FIDSeleccionado;
      Query.ParamByName('tipo').AsString := 'MODIFICACION';
      Query.ParamByName('detalles').AsString := 'Datos de la pieza actualizados';
    end;
    Query.ExecSQL;

    ActualizarContadores;
    ShowMessage('¡Cambios guardados con éxito!');
    btnLimpiarClick(nil);
    RefrescarTabla;
  finally
    MS1.Free; MS2.Free; MS3.Free; Query.Free;
  end;
end;

procedure TFormPiezas.gridPiezasDblClick(Sender: TObject);
begin
  if qryConsulta.IsEmpty then Exit;
  CargarProveedores;

  FIDSeleccionado := qryConsulta.FieldByName('ID').AsInteger;
  edtNombre.Text := qryConsulta.FieldByName('Nombre').AsString;
  edtReferencia.Text := qryConsulta.FieldByName('Referencia').AsString;
  edtMedidas.Text := qryConsulta.FieldByName('Medidas').AsString;
  cmbEstado.ItemIndex := cmbEstado.Items.IndexOf(qryConsulta.FieldByName('Estado').AsString);
  cmbProveedor.ItemIndex := cmbProveedor.Items.IndexOf(qryConsulta.FieldByName('Proveedor').AsString);

  if cmbEstado.ItemIndex = -1 then cmbEstado.Text := qryConsulta.FieldByName('Estado').AsString;
  if cmbProveedor.ItemIndex = -1 then cmbProveedor.Text := qryConsulta.FieldByName('Proveedor').AsString;
  if qryConsulta.FindField('Observaciones') <> nil then memoObservaciones.Text := qryConsulta.FieldByName('Observaciones').AsString;

  btnGuardar.Caption := 'ACTUALIZAR';
  CargarFotoDesdeDB(FIDSeleccionado, 1, imgFoto1);
  CargarFotoDesdeDB(FIDSeleccionado, 2, imgFoto2);
  CargarFotoDesdeDB(FIDSeleccionado, 3, imgFoto3);

  if not qryConsulta.FieldByName('FechaCompra').IsNull then dtpFechaCompra.Date := qryConsulta.FieldByName('FechaCompra').AsDateTime;
  CalcularGarantia;
end;

procedure TFormPiezas.CargarFotoDesdeDB(AID: Integer; Numero: Integer; Destino: TImage);
var Q: TFDQuery; MS: TMemoryStream;
begin
  MS := TMemoryStream.Create;
  Q := dmDatos.EjecutarConsulta('SELECT Foto' + IntToStr(Numero) + ' FROM Piezas WHERE ID = :id', [AID]);
  try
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
  try if OD.Execute then Img.Picture.LoadFromFile(OD.FileName); finally OD.Free; end;
end;

procedure TFormPiezas.btnAbrirProveedoresClick(Sender: TObject);
var F: TFormProveedores;
begin
  F := TFormProveedores.Create(Self);
  try F.ShowModal; finally F.Free; CargarProveedores; end;
end;

procedure TFormPiezas.btnVerHistorialClick(Sender: TObject);
begin
  if not qryConsulta.IsEmpty then VerHistorial(qryConsulta.FieldByName('ID').AsInteger);
end;

procedure TFormPiezas.VerHistorial(IDPieza: Integer);
var
  FrmHistorial: TForm;
  GridHistorial: TDBGrid;
  DSHistorial: TDataSource;
  QHistorial: TFDQuery;
begin
  // Esta ventana es sencilla a propósito. La idea es poder consultar
  // los cambios de una pieza sin abrir otra pantalla del programa.
  FrmHistorial := TForm.Create(Self);
  QHistorial := TFDQuery.Create(FrmHistorial);
  DSHistorial := TDataSource.Create(FrmHistorial);
  GridHistorial := TDBGrid.Create(FrmHistorial);
  try
    FrmHistorial.Caption := 'Historial de la pieza ' + IntToStr(IDPieza);
    FrmHistorial.Position := poScreenCenter;
    FrmHistorial.Width := 700;
    FrmHistorial.Height := 400;

    QHistorial.Connection := dmDatos.Conexion;
    QHistorial.SQL.Text :=
      'SELECT Fecha, Tipo, Detalles FROM Historial ' +
      'WHERE ID_Pieza = :ID ORDER BY Fecha DESC, ID DESC';
    QHistorial.ParamByName('ID').AsInteger := IDPieza;
    QHistorial.Open;

    DSHistorial.DataSet := QHistorial;
    GridHistorial.Parent := FrmHistorial;
    GridHistorial.Align := alClient;
    GridHistorial.DataSource := DSHistorial;
    GridHistorial.ReadOnly := True;
    GridHistorial.Options := GridHistorial.Options + [dgRowSelect];

    if QHistorial.IsEmpty then
      ShowMessage('Todavía no hay movimientos registrados para esta pieza.')
    else
      FrmHistorial.ShowModal;
  finally
    FrmHistorial.Free;
  end;
end;

procedure TFormPiezas.btnBorrarClick(Sender: TObject);
begin
  if FIDSeleccionado = 0 then
  begin
    ShowMessage('Primero selecciona una pieza haciendo doble clic en la tabla.');
    Exit;
  end;

  if MessageDlg('¿Estás seguro de que deseas eliminar la pieza "' + edtNombre.Text + '"?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    // Primero quitamos el historial asociado porque la relación está protegida
    // por la clave foránea de SQLite.
    dmDatos.EjecutarSQL('DELETE FROM Historial WHERE ID_Pieza = :id', [FIDSeleccionado]);
    dmDatos.EjecutarSQL('DELETE FROM Piezas WHERE ID = :id', [FIDSeleccionado]);
    ShowMessage('Pieza eliminada correctamente.');
    ActualizarContadores;
    btnLimpiarClick(nil);
    RefrescarTabla;
  end;
end;

procedure TFormPiezas.btnLimpiarClick(Sender: TObject);
begin
  FIDSeleccionado := 0;
  btnGuardar.Caption := 'GUARDAR';
  edtNombre.Clear; edtReferencia.Clear; edtMedidas.Clear; memoObservaciones.Clear;
  imgFoto1.Picture := nil; imgFoto2.Picture := nil; imgFoto3.Picture := nil;
  cmbEstado.ItemIndex := -1; CargarProveedores; cmbProveedor.ItemIndex := -1;
  edtNombre.SetFocus;
end;

procedure TFormPiezas.CargarProveedores;
var qryProv: TFDQuery;
begin
  qryProv := dmDatos.EjecutarConsulta('SELECT Nombre FROM Proveedores ORDER BY Nombre ASC');
  try
    cmbProveedor.Items.Clear;
    while not qryProv.Eof do
    begin
      cmbProveedor.Items.Add(qryProv.FieldByName('Nombre').AsString);
      qryProv.Next;
    end;
  finally qryProv.Free; end;
end;

procedure TFormPiezas.edtBuscarChange(Sender: TObject);
begin
  RefrescarTabla;
end;

procedure TFormPiezas.AplicarPermisos;
var EsAdministrador: Boolean;
begin
  if not Assigned(btnGuardar) then Exit;
  EsAdministrador := (UsuarioActual_Rol = rolAdmin);

  btnGuardar.Visible := EsAdministrador;
  btnBorrar.Visible := EsAdministrador;
  btnLimpiar.Visible := EsAdministrador;
  btnGestionUsuarios.Visible := EsAdministrador; // El botón de usuarios solo lo ve el Admin

  edtNombre.ReadOnly := not EsAdministrador;
  edtReferencia.ReadOnly := not EsAdministrador;
  edtMedidas.ReadOnly := not EsAdministrador;
  memoObservaciones.ReadOnly := not EsAdministrador;
  cmbEstado.Enabled := EsAdministrador;
  cmbProveedor.Enabled := EsAdministrador;
  btnCargarFoto.Enabled := EsAdministrador;
  btnCargarFoto2.Enabled := EsAdministrador;
  btnCargarFoto3.Enabled := EsAdministrador;

 if EsAdministrador then
  Self.Caption := 'Almacén - [ADMINISTRADOR]'
else
  Self.Caption := 'Almacén - [MODO LECTURA]';
end;

procedure TFormPiezas.btnCerrarSesionClick(Sender: TObject);
var FrmLogin: TFormLogin;
begin
  if MessageDlg('¿Desea cerrar la sesión actual?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Self.Hide; FrmLogin := TFormLogin.Create(nil);
    try
      if FrmLogin.ShowModal = mrOk then begin AplicarPermisos; RefrescarTabla; Self.Show; end
      else Application.Terminate;
    finally FrmLogin.Free; end;
  end;
end;

procedure TFormPiezas.ActualizarContadores;
var qry: TFDQuery;
begin
  if (lblContadorTotal = nil) or (dmDatos.Conexion = nil) then Exit;

  qry := dmDatos.EjecutarConsulta(
    'SELECT COUNT(*) as Total, ' +
    'IFNULL(SUM(CASE WHEN UPPER(Estado) LIKE ''%REPARAR%'' THEN 1 ELSE 0 END),0) as CantReparar, ' +
    'IFNULL(SUM(CASE WHEN UPPER(Estado) LIKE ''%NUEVA%'' THEN 1 ELSE 0 END),0) as CantNuevas FROM Piezas'
  );
  try
    lblContadorTotal.Caption   := 'Total: ' + IntToStr(qry.FieldByName('Total').AsInteger);
    lblContadorReparar.Caption := 'Reparar: ' + IntToStr(qry.FieldByName('CantReparar').AsInteger);
    lblContadorNuevas.Caption  := 'Nuevas: ' + IntToStr(qry.FieldByName('CantNuevas').AsInteger);
  finally qry.Free; end;
end;

procedure TFormPiezas.btnExportarClick(Sender: TObject);
var Lista: TStringList; Linea: string; SaveDialog: TSaveDialog;
begin
  if qryConsulta.IsEmpty then begin ShowMessage('No hay datos para exportar.'); Exit; end;
  SaveDialog := TSaveDialog.Create(Self); Lista := TStringList.Create;
  try
    SaveDialog.Filter := 'Archivo CSV (*.csv)|*.csv'; SaveDialog.FileName := 'Inventario_Piezas.csv';
    if SaveDialog.Execute then begin
      Lista.Add('ID;Nombre;Referencia;Medidas;Estado;Proveedor'); qryConsulta.First;
      while not qryConsulta.Eof do begin
        Linea := qryConsulta.FieldByName('ID').AsString + ';' + qryConsulta.FieldByName('Nombre').AsString + ';' +
                 qryConsulta.FieldByName('Referencia').AsString + ';' + qryConsulta.FieldByName('Medidas').AsString + ';' +
                 qryConsulta.FieldByName('Estado').AsString + ';' + qryConsulta.FieldByName('Proveedor').AsString;
        Lista.Add(Linea); qryConsulta.Next;
      end;
      Lista.SaveToFile(SaveDialog.FileName, TEncoding.UTF8);
      if MessageDlg('¡Datos exportados! ¿Deseas abrir el archivo ahora?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
        ShellExecute(Handle, 'open', PChar(SaveDialog.FileName), nil, nil, SW_SHOWNORMAL);
    end;
  finally Lista.Free; SaveDialog.Free; qryConsulta.First; end;
end;

procedure TFormPiezas.btnImprimirFichaClick(Sender: TObject);
var HTML: TStringList; RutaArchivo, RutaF1, RutaF2, RutaF3, BaseRuta: string;
begin
  if FIDSeleccionado = 0 then begin ShowMessage('Por favor, selecciona una pieza con doble click primero.'); Exit; end;
  HTML := TStringList.Create;
  try
    BaseRuta := ExtractFilePath(ParamStr(0)); RutaF1 := ''; RutaF2 := ''; RutaF3 := '';
    if (imgFoto1.Picture.Graphic <> nil) and (not imgFoto1.Picture.Graphic.Empty) then begin RutaF1 := BaseRuta + 'temp_f1.jpg'; imgFoto1.Picture.SaveToFile(RutaF1); end;
    if (imgFoto2.Picture.Graphic <> nil) and (not imgFoto2.Picture.Graphic.Empty) then begin RutaF2 := BaseRuta + 'temp_f2.jpg'; imgFoto2.Picture.SaveToFile(RutaF2); end;
    if (imgFoto3.Picture.Graphic <> nil) and (not imgFoto3.Picture.Graphic.Empty) then begin RutaF3 := BaseRuta + 'temp_f3.jpg'; imgFoto3.Picture.SaveToFile(RutaF3); end;

    HTML.Add('<html><body style="font-family: Segoe UI, Arial; padding: 30px; color: #2C3E50;">');
    HTML.Add('<div style="border-bottom: 3px solid #2C3E50; margin-bottom: 20px; display: flex; justify-content: space-between;">');
    HTML.Add('  <h1>INFORME TÉCNICO DE PIEZA</h1><h2 style="color: #7F8C8D;">ID: ' + IntToStr(FIDSeleccionado) + '</h2></div>');
    HTML.Add('<div style="background: #F4F7F6; padding: 20px; border-radius: 8px; margin-bottom: 20px;">');
    HTML.Add('  <table style="width: 100%; font-size: 16px;">');
    HTML.Add('    <tr><td><strong>Nombre:</strong> ' + edtNombre.Text + '</td><td><strong>Referencia:</strong> ' + edtReferencia.Text + '</td></tr>');
    HTML.Add('    <tr><td><strong>Estado:</strong> ' + cmbEstado.Text + '</td><td><strong>Proveedor:</strong> ' + cmbProveedor.Text + '</td></tr>');
    HTML.Add('    <tr><td><strong>Medidas:</strong> ' + edtMedidas.Text + '</td><td></td></tr></table></div>');
    HTML.Add('<div style="margin-bottom: 20px;"><strong>Observaciones:</strong><br>');
    HTML.Add('  <p style="background: #FFF; border: 1px solid #DDD; padding: 10px; min-height: 60px;">' + StringReplace(memoObservaciones.Text, #13#10, '<br>', [rfReplaceAll]) + '</p></div>');
    HTML.Add('<div style="margin-top: 30px;"><h3 style="border-bottom: 1px solid #CCC; padding-bottom: 5px;">Galería de Imágenes</h3>');
    HTML.Add('  <div style="display: flex; flex-wrap: wrap; gap: 15px; justify-content: center; margin-top: 15px;">');
    if RutaF1 <> '' then HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF1 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Principal</b></div>');
    if RutaF2 <> '' then HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF2 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Detalle 2</b></div>');
    if RutaF3 <> '' then HTML.Add('    <div style="text-align:center;"><img src="file:///' + RutaF3 + '" style="width: 250px; height: 180px; object-fit: cover; border: 2px solid #333; border-radius: 5px;"><br><b>Detalle 3</b></div>');
    HTML.Add('  </div></div><br><br><button onclick="window.print()" style="padding: 10px 20px; cursor: pointer;">Imprimir Documento</button></body></html>');

    RutaArchivo := BaseRuta + 'Ficha_Completa.html'; HTML.SaveToFile(RutaArchivo, TEncoding.UTF8);
    ShellExecute(Handle, 'open', PChar(RutaArchivo), nil, nil, SW_SHOWNORMAL);
  finally HTML.Free; end;
end;

procedure TFormPiezas.CalcularGarantia;
var FechaFin: TDateTime; DiasRestantes: Integer;
begin
  FechaFin := IncYear(dtpFechaCompra.Date, 1);
  DiasRestantes := Trunc(FechaFin) - Trunc(Now);
  if DiasRestantes < 0 then begin lblAvisoGarantia.Caption := '⚠️ GARANTÍA CADUCADA'; lblAvisoGarantia.Font.Color := clRed; end
  else if DiasRestantes < 30 then begin lblAvisoGarantia.Caption := '⏳ EXPIRA EN ' + IntToStr(DiasRestantes) + ' DÍAS'; lblAvisoGarantia.Font.Color := $0000A5FF; end
  else begin lblAvisoGarantia.Caption := '✅ EN GARANTÍA'; lblAvisoGarantia.Font.Color := clGreen; end;
end;

procedure TFormPiezas.imgFotoDblClick(Sender: TObject);
var FormZoom: TForm; ImgZoom: TImage;
begin
  if (Sender is TImage) and (TImage(Sender).Picture.Graphic <> nil) and (not TImage(Sender).Picture.Graphic.Empty) then
  begin
    FormZoom := TForm.Create(nil);
    try
      FormZoom.Caption := 'Vista ampliada de la pieza'; FormZoom.Position := poScreenCenter;
      FormZoom.Width := 800; FormZoom.Height := 600;
      ImgZoom := TImage.Create(FormZoom); ImgZoom.Parent := FormZoom; ImgZoom.Align := alClient;
      ImgZoom.Proportional := True; ImgZoom.Stretch := True; ImgZoom.Center := True;
      ImgZoom.Picture.Assign(TImage(Sender).Picture); FormZoom.ShowModal;
    finally FormZoom.Free; end;
  end;
end;

procedure TFormPiezas.btnGestionUsuariosClick(Sender: TObject);
var
  Frm: TFormUsuarios;
begin
  // Creamos la ventana de gestión de usuarios pasándole este formulario como dueño
  Frm := TFormUsuarios.Create(Self);
  try
    Frm.ShowModal; // Esto la muestra como una ventana flotante obligatoria
  finally
    Frm.Free;      // Al cerrarla, liberamos la memoria de forma limpia
  end;
end;

procedure TFormPiezas.btnAyudaClick(Sender: TObject);
begin
  ShowMessage(
    'GUÍA RÁPIDA' + sLineBreak + sLineBreak +
    '• Nuevo: limpia el formulario para introducir una pieza.' + sLineBreak +
    '• Guardar: crea o actualiza la pieza seleccionada.' + sLineBreak +
    '• Doble clic en la tabla: carga los datos y las fotografías.' + sLineBreak +
    '• Historial: muestra los cambios registrados.' + sLineBreak +
    '• Proveedores: permite mantener la lista de proveedores.' + sLineBreak +
    '• Exportar: genera un CSV para trabajar los datos fuera del programa.' + sLineBreak +
    '• Imprimir ficha: prepara una ficha HTML imprimible.' + sLineBreak + sLineBreak +
    'Las funciones de stock avanzado e informes se dejan para una siguiente fase.');
end;

end.
