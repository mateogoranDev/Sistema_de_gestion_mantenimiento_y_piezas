unit uFormPrincipal;

interface

uses
  Winapi.Windows, Winapi.ShellAPI, Winapi.Messages, Vcl.DBGrids, System.SysUtils, System.Variants,
  System.Classes,Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls,Vcl.Imaging.jpeg, Vcl.Imaging.pngimage,
  Data.DB,System.UITypes,
  FireDAC.Comp.Client, FireDAC.Stan.Param, FireDAC.VCLUI.Wait,
  FireDAC.Phys.SQLiteDef,FireDAC.Comp.UI, FireDAC.DApt, uSeguridad, uDM,
  uFormProveedores, uFormLogin, System.IOUtils,Vcl.ComCtrls, System.DateUtils;

type
  TFormPiezas = class(TForm)
    procedure FormShow(Sender: TObject);
  private
    FIDSeleccionado: Integer;

    { Componentes }
    lblNombre, lblMedidas, lblEstado, lblProveedor, lblReferencia,
    lblContadorTotal, lblContadorReparar, lblContadorNuevas,
    lblFechaCompra, lblAvisoGarantia:                                    TLabel;
    edtNombre, edtMedidas, edtBuscar, edtReferencia:                     TEdit;
    memoObservaciones:                                                   TMemo;
    cmbEstado, cmbProveedor:                                             TComboBox;
    btnGuardar, btnCargarFoto, btnCargarFoto2, btnCargarFoto3,
    btnHistorial,btnBorrar, btnLimpiar,btnAbrirProveedores,
    btnCerrarSesion, btnExportar,btnImprimirFicha,btnAyuda:              TButton;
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
    procedure imgFotoDblClick(Sender: TObject);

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
  inherited CreateNew(AOwner);
  CrearComponentes;
  AplicarPermisos;
end;


 procedure TFormPiezas.ConfigurarColumnasGrid;
begin
  // Forzamos al Grid a reconocer los campos nuevos antes de ajustar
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

  { 3. CREACIÓN DE COMPONENTES (DATOS) }
  lblNombre := TLabel.Create(Self); lblNombre.Parent := Self;
  lblNombre.Caption := 'Nombre de la pieza:';
  lblNombre.SetBounds(20, 20, 150, 20);
  edtNombre := TEdit.Create(Self); edtNombre.Parent := Self;
  edtNombre.SetBounds(20, 40, 250, 25);

  lblReferencia := TLabel.Create(Self); lblReferencia.Parent := Self;
  lblReferencia.Caption := 'Referencia Única:';
  lblReferencia.SetBounds(20, 75, 180, 20);
  edtReferencia := TEdit.Create(Self); edtReferencia.Parent := Self;
  edtReferencia.SetBounds(20, 95, 250, 25);

  lblMedidas := TLabel.Create(Self); lblMedidas.Parent := Self;
  lblMedidas.Caption := 'Medidas:';
  lblMedidas.SetBounds(20, 130, 150, 20);
  edtMedidas := TEdit.Create(Self); edtMedidas.Parent := Self;
  edtMedidas.SetBounds(20, 150, 250, 25);

// --- 1. Primero colocamos la Fecha y el Aviso (ZONA NUEVA) ---
  lblFechaCompra := TLabel.Create(Self);
  lblFechaCompra.Parent := Self;
  lblFechaCompra.Caption := 'Fecha Compra/Reparación:';
  lblFechaCompra.SetBounds(20, 550, 180, 20);

  dtpFechaCompra := TDateTimePicker.Create(Self);
  dtpFechaCompra.Parent := Self;
  dtpFechaCompra.SetBounds(20, 570, 150, 25);
  dtpFechaCompra.Date := Now;

  lblAvisoGarantia := TLabel.Create(Self);
  lblAvisoGarantia.Parent := Self;
  lblAvisoGarantia.SetBounds(180, 573, 250, 20); // Al lado del calendario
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
  lblProveedor.Caption := 'Proveedor Asignado:';
  lblProveedor.SetBounds(20, 240, 150, 20);
  cmbProveedor := TComboBox.Create(Self); cmbProveedor.Parent := Self;
  cmbProveedor.Style := csDropDownList;
  cmbProveedor.SetBounds(20, 260, 250, 25);

  memoObservaciones := TMemo.Create(Self); memoObservaciones.Parent := Self;
  // Lo hacemos más alto como querías
  memoObservaciones.SetBounds(20, 295, 250, 80);

  { 4. BOTONES Y PANEL ESTADÍSTICAS }
  // Fila 1 de botones
  btnGuardar := TButton.Create(Self); btnGuardar.Parent := Self;
  btnGuardar.Caption := 'GUARDAR';
  btnGuardar.SetBounds(20, 385, 85, 35);

  btnBorrar := TButton.Create(Self); btnBorrar.Parent := Self;
  btnBorrar.Caption := 'BORRAR';
  btnBorrar.SetBounds(110, 385, 85, 35);

  btnLimpiar := TButton.Create(Self); btnLimpiar.Parent := Self;
  btnLimpiar.Caption := 'NUEVO';
  btnLimpiar.SetBounds(200, 385, 85, 35);

  // Fila 2 de botones
  btnHistorial := TButton.Create(Self); btnHistorial.Parent := Self;
  btnHistorial.Caption := 'HISTORIAL';
  btnHistorial.SetBounds(20, 430, 85, 30);

  btnAbrirProveedores := TButton.Create(Self); btnAbrirProveedores.Parent := Self;
  btnAbrirProveedores.Caption := 'PROVEEDORES';
  btnAbrirProveedores.SetBounds(110, 430, 95, 30);

  btnImprimirFicha := TButton.Create(Self); btnImprimirFicha.Parent := Self;
  btnImprimirFicha.Caption := 'IMPRIMIR FICHA';
  btnImprimirFicha.SetBounds(210, 430, 105, 30);

  // Panel de estadísticas (a la derecha de los botones)
  pnlEstadisticas := TPanel.Create(Self);
  pnlEstadisticas.Parent := Self;
  pnlEstadisticas.SetBounds(330, 410, 280, 50);
  pnlEstadisticas.BevelOuter := bvNone;
  pnlEstadisticas.Color := $00F3F3F3;
  pnlEstadisticas.ParentBackground := False;

  lblContadorTotal := TLabel.Create(pnlEstadisticas);
  lblContadorTotal.Parent := pnlEstadisticas;
  lblContadorTotal.SetBounds(10, 15, 80, 20);
  lblContadorTotal.Font.Style := [fsBold];
  lblContadorTotal.Caption := 'Total: 0';

  lblContadorReparar := TLabel.Create(pnlEstadisticas);
  lblContadorReparar.Parent := pnlEstadisticas;
  lblContadorReparar.SetBounds(100, 15, 90, 20);
  lblContadorReparar.Font.Color := clRed;
  lblContadorReparar.Caption := 'Reparar: 0';

  lblContadorNuevas := TLabel.Create(pnlEstadisticas);
  lblContadorNuevas.Parent := pnlEstadisticas;
  lblContadorNuevas.SetBounds(200, 15, 80, 20);
  lblContadorNuevas.Font.Color := $00804000;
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
  gridPiezas := TDBGrid.Create(Self);
  gridPiezas.Parent := Self;
  gridPiezas.DataSource := dsPiezas;
  gridPiezas.SetBounds(20, 645, 600, 180);
  gridPiezas.Options := gridPiezas.Options + [dgRowSelect];
  gridPiezas.ReadOnly := True;

  imgFoto1 := TImage.Create(Self); imgFoto1.Parent := Self;
  imgFoto1.SetBounds(320, 40, 280, 180);
  imgFoto1.Proportional := True; imgFoto1.Stretch := True; imgFoto1.Center := True;

  btnCargarFoto := TButton.Create(Self); btnCargarFoto.Parent := Self;
  btnCargarFoto.Caption := 'Cargar Foto 1';
  btnCargarFoto.SetBounds(320, 225, 280, 25);
  btnCargarFoto.Tag := 1;

  imgFoto2 := TImage.Create(Self); imgFoto2.Parent := Self;
  imgFoto2.SetBounds(320, 265, 135, 100);
  imgFoto2.Proportional := True; imgFoto2.Stretch := True;

  btnCargarFoto2 := TButton.Create(Self); btnCargarFoto2.Parent := Self;
  btnCargarFoto2.Caption := 'Foto 2';
  btnCargarFoto2.SetBounds(320, 370, 135, 25);
  btnCargarFoto2.Tag := 2;

  btnAyuda := TButton.Create(Self);
  btnAyuda.Parent := Self;
  btnAyuda.Caption := '❓ AYUDA / GUÍA';
  btnAyuda.SetBounds(500, 10, 120, 30);
  btnAyuda.OnClick := btnAyudaClick;

  imgFoto3 := TImage.Create(Self); imgFoto3.Parent := Self;
  imgFoto3.SetBounds(465, 265, 135, 100);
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

  btnCargarFoto3 := TButton.Create(Self); btnCargarFoto3.Parent := Self;
  btnCargarFoto3.Caption := 'Foto 3';
  btnCargarFoto3.SetBounds(465, 370, 135, 25);
  btnCargarFoto3.Tag := 3;

  btnCerrarSesion := TButton.Create(Self); btnCerrarSesion.Parent := Self;
  btnCerrarSesion.Caption := 'Cambiar Usuario';
  btnCerrarSesion.SetBounds(450, 815, 170, 30);
  btnCerrarSesion.Cursor := crHandPoint;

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
    'SELECT ID, ' +
    'CAST(Nombre AS VARCHAR(100)) as Nombre, ' +
    'CAST(Referencia AS VARCHAR(50)) as Referencia, ' +
    'CAST(Medidas AS VARCHAR(50)) as Medidas, ' +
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
  MS1, MS2, MS3: TMemoryStream;
begin
  // 1. Validación rápida
  if (Trim(edtNombre.Text) = '') or (Trim(edtReferencia.Text) = '') then
  begin
    ShowMessage('El nombre y la referencia son obligatorios');
    Exit;
  end;

  Query := TFDQuery.Create(nil);
  try
    Query.Connection := dmDatos.Conexion;

    // 2. COMPROBACIÓN DE DUPLICADOS (Antes de crear Streams para ahorrar memoria)
    Query.SQL.Text := 'SELECT COUNT(*) FROM Piezas WHERE (Nombre = :n OR Referencia = :ref) AND ID <> :id';
    Query.ParamByName('n').AsString := Trim(edtNombre.Text);
    Query.ParamByName('ref').AsString := Trim(edtReferencia.Text);
    Query.ParamByName('id').AsInteger := FIDSeleccionado;
    Query.Open;

    if Query.Fields[0].AsInteger > 0 then
    begin
      ShowMessage('Error: Ya existe otra pieza con ese Nombre o Referencia.');
      Exit; // Aquí el 'finally' sí se ejecutará porque estamos dentro del bloque try
    end;

    // 3. PROCESAR IMÁGENES (Ahora sí creamos los streams)
    MS1 := TMemoryStream.Create;
    MS2 := TMemoryStream.Create;
    MS3 := TMemoryStream.Create;
    try
       if (imgFoto1.Picture.Graphic <> nil) then imgFoto1.Picture.Graphic.SaveToStream(MS1);
       if (imgFoto2.Picture.Graphic <> nil) then imgFoto2.Picture.Graphic.SaveToStream(MS2);
       if (imgFoto3.Picture.Graphic <> nil) then imgFoto3.Picture.Graphic.SaveToStream(MS3);
       MS1.Position := 0; MS2.Position := 0; MS3.Position := 0;

      // 4. PREPARAR SQL (Unificado a FechaCompra)
       if FIDSeleccionado = 0 then
         Query.SQL.Text := 'INSERT INTO Piezas (Nombre, Referencia, Medidas, Estado, Proveedor, Observaciones, Foto1, Foto2, Foto3, FechaCompra) ' +
                           'VALUES (:n, :ref, :m, :e, :p, :o, :f1, :f2, :f3, :fec)'
       else
         Query.SQL.Text := 'UPDATE Piezas SET Nombre=:n, Referencia=:ref, Medidas=:m, Estado=:e, Proveedor=:p, ' +
                           'Observaciones=:o, Foto1=:f1, Foto2=:f2, Foto3=:f3, FechaCompra=:fec WHERE ID=:id';

       // 5. PARÁMETROS
       Query.ParamByName('n').AsString := edtNombre.Text;
       Query.ParamByName('ref').AsString := edtReferencia.Text;
       Query.ParamByName('m').AsString := edtMedidas.Text;
       Query.ParamByName('e').AsString := cmbEstado.Text;
       Query.ParamByName('p').AsString := cmbProveedor.Text;
       Query.ParamByName('o').AsString := memoObservaciones.Text;
       Query.ParamByName('f1').LoadFromStream(MS1, ftBlob);
       Query.ParamByName('f2').LoadFromStream(MS2, ftBlob);
       Query.ParamByName('f3').LoadFromStream(MS3, ftBlob);

       // Pasamos la fecha que el usuario haya elegido en el calendario
       Query.ParamByName('fec').AsDateTime := dtpFechaCompra.Date;

       if FIDSeleccionado > 0 then
         Query.ParamByName('id').AsInteger := FIDSeleccionado;

       Query.ExecSQL;

       ActualizarContadores;
       ShowMessage('¡Cambios guardados con éxito!');
       btnLimpiarClick(nil);
       RefrescarTabla;
    finally
       MS1.Free;
       MS2.Free;
       MS3.Free;
    end;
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
  try if OD.Execute then Img.Picture.LoadFromFile(OD.FileName); finally OD.Free; end;
end;

procedure TFormPiezas.btnAbrirProveedoresClick(Sender: TObject);
var F: TFormProveedores;
begin
  F := TFormProveedores.Create(Self);
  try
    F.ShowModal;
  finally
    F.Free;
    CargarProveedores; // Usamos este que es el que tienes implementado abajo
  end;
end;

procedure TFormPiezas.FormShow(Sender: TObject);
begin
  // 1. Cargamos los datos de la base de datos
  RefrescarTabla;
  CargarProveedores;

  // 2. Aplicamos la seguridad según el usuario que hizo login
  AplicarPermisos;

  // 3. ¡NUEVO! Actualizamos los contadores para que no salgan a cero
  ActualizarContadores;
end;

procedure TFormPiezas.btnVerHistorialClick(Sender: TObject); begin VerHistorial(qryConsulta.FieldByName('ID').AsInteger); end;

procedure TFormPiezas.VerHistorial(IDPieza: Integer);
begin
  ShowMessage('Abriendo historial de la pieza ID: ' + IntToStr(IDPieza));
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

      ShowMessage('Pieza eliminada correctamente.');
      ActualizarContadores;

      // 3. Limpiamos todo como si fuera una pieza nueva
      FIDSeleccionado := 0;
      btnGuardar.Caption := 'GUARDAR';
      edtNombre.Clear;
      edtMedidas.Clear;
      memoObservaciones.Clear;
      imgFoto1.Picture := nil;
      imgFoto2.Picture := nil;
      imgFoto3.Picture := nil;

      RefrescarTabla; // Actualizamos el Grid
    finally
      Query.Free;
    end;
  end;
end;

procedure TFormPiezas.btnLimpiarClick(Sender: TObject);
begin
  // 1. Resetear el ID de control (Vuelve a modo "INSERTAR")
  FIDSeleccionado := 0;

  // 2. Cambiar el texto del botón
  btnGuardar.Caption := 'GUARDAR';

  // 3. Limpiar todos los cuadros de texto
  edtNombre.Clear;
  edtReferencia.Clear;
  edtMedidas.Clear;
  memoObservaciones.Clear;

  // 4. Limpiar las imágenes
  imgFoto1.Picture := nil;
  imgFoto2.Picture := nil;
  imgFoto3.Picture := nil;

  // 5. Resetear los desplegables (Combos)
  cmbEstado.ItemIndex := -1;

  // 6. RECARGAR PROVEEDORES
  // Esto asegura que si diste de alta un proveedor en la otra ventana,
  // aparezca aquí inmediatamente al darle a "Nuevo".
  CargarProveedores;
  cmbProveedor.ItemIndex := -1;

  // Opcional: Poner el cursor en el nombre para empezar a escribir rápido
  edtNombre.SetFocus;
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

// --- ESTE ES EL PROCEDIMIENTO QUE ESTABA FUERA DE SITIO ---
procedure TFormPiezas.btnCerrarSesionClick(Sender: TObject);
begin
  if MessageDlg('¿Desea cerrar la sesión actual?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    Self.Hide;
    // Creamos el login. Si el login devuelve mrOk (usuario correcto), volvemos.
    if TFormLogin.Create(nil).ShowModal = mrOk then
    begin
      AplicarPermisos;
      RefrescarTabla;
      Self.Show;
    end
    else
      Application.Terminate;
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

    // Esta consulta es mucho más robusta:
    // Cuenta el total y usa SUM(CASE...) para contar por estados en una sola pasada.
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
      Lista.Add('ID;Nombre;Referencia;Medidas;Estado;Proveedor');

      // 2. Recorrer los datos
      qryConsulta.First;
      while not qryConsulta.Eof do
      begin
        Linea := qryConsulta.FieldByName('ID').AsString + ';' +
                 qryConsulta.FieldByName('Nombre').AsString + ';' +
                 qryConsulta.FieldByName('Referencia').AsString + ';' +
                 qryConsulta.FieldByName('Medidas').AsString + ';' +
                 qryConsulta.FieldByName('Estado').AsString + ';' +
                 qryConsulta.FieldByName('Proveedor').AsString;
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
    HTML.Add('    <tr><td><strong>Nombre:</strong> ' + edtNombre.Text + '</td><td><strong>Referencia:</strong> ' + edtReferencia.Text + '</td></tr>');
    HTML.Add('    <tr><td><strong>Estado:</strong> ' + cmbEstado.Text + '</td><td><strong>Proveedor:</strong> ' + cmbProveedor.Text + '</td></tr>');
    HTML.Add('    <tr><td><strong>Medidas:</strong> ' + edtMedidas.Text + '</td><td></td></tr>');
    HTML.Add('  </table>');
    HTML.Add('</div>');

    // Observaciones
    HTML.Add('<div style="margin-bottom: 20px;">');
    HTML.Add('  <strong>Observaciones:</strong><br>');
    HTML.Add('  <p style="background: #FFF; border: 1px solid #DDD; padding: 10px; min-height: 60px;">' +
             StringReplace(memoObservaciones.Text, #13#10, '<br>', [rfReplaceAll]) + '</p>');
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
    FormHelp.Width := 550;
    FormHelp.Height := 500;
    FormHelp.Position := poScreenCenter;
    FormHelp.Font.Name := 'Segoe UI';

    MemoHelp := TRichEdit.Create(FormHelp);
    MemoHelp.Parent := FormHelp;
    MemoHelp.Align := alClient;
    MemoHelp.ReadOnly := True;
    MemoHelp.ScrollBars := ssVertical;
    MemoHelp.Font.Size := 11;

    // Contenido del manual
    MemoHelp.Lines.Add(' MANUAL DE USUARIO RÁPIDO');
    MemoHelp.Lines.Add('=================================');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('1. BÚSQUEDA: Use el cuadro "Filtrar" para buscar en tiempo real.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('2. FOTOS:');
    MemoHelp.Lines.Add('   - DOBLE CLIC sobre una foto para verla en GRANDE.');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('3. GARANTÍAS (Semáforo):');
    MemoHelp.Lines.Add('   - VERDE: En garantía.');
    MemoHelp.Lines.Add('   - NARANJA: Quedan menos de 30 días.');
    MemoHelp.Lines.Add('   - ROJO: Garantía caducada(En base a un año de duración, revisar factura del artículo de forma individual).');
    MemoHelp.Lines.Add('');
    MemoHelp.Lines.Add('4. DOCUMENTACIÓN:');
    MemoHelp.Lines.Add('   - EXCEL: Exporta todo el inventario.');
    MemoHelp.Lines.Add('   - IMPRIMIR: Genera informe técnico con fotos.');

    FormHelp.ShowModal;
  finally
    FormHelp.Free;
  end;
end;
end.
