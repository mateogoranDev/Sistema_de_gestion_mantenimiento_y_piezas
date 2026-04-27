# Sistema de Gestión de Almacén y Mantenimiento

Aplicación de escritorio desarrollada en **Delphi VCL** para controlar piezas de mantenimiento, proveedores, stock mínimo, garantías y documentación técnica.

Está orientada a un uso operativo diario en talleres o departamentos técnicos, con interfaz visual construida por código, base de datos SQLite y trazabilidad de cambios.

## Funcionalidades principales

- **Inventario de piezas**
  - Alta, edición, consulta y baja de piezas.
  - Campos técnicos: nombre, referencia, medidas, ubicación, cantidad, stock mínimo, estado, proveedor, observaciones y fecha de compra/reparación.
  - Validaciones para evitar datos inválidos y duplicados.

- **Control de stock**
  - Aviso automático en ficha cuando `Cantidad <= StockMinimo`.
  - Indicadores visuales para detectar faltantes rápidamente.

- **Control de garantía**
  - Cálculo automático de fin de garantía (fecha + 1 año).
  - Estado visual tipo semáforo:
    - Verde: en garantía.
    - Naranja: menos de 30 días para vencer.
    - Rojo: caducada.

- **Gestión de imágenes**
  - Hasta 3 fotos por pieza almacenadas en base de datos (BLOB).
  - Vista ampliada con doble clic.

- **Historial de movimientos**
  - Registro de operaciones clave por pieza:
    - `ALTA`
    - `MODIFICACION`
    - `BAJA`
  - Consulta cronológica con fecha/hora y detalle.

- **Gestión de proveedores**
  - Alta, edición, búsqueda y eliminación de proveedores.
  - Validaciones de nombre, email y teléfono.
  - Protección para no eliminar proveedores asociados a piezas.

- **Reportes y exportación**
  - Exportación a **CSV** (compatible con Excel).
  - Generación de ficha técnica en **HTML** con datos y fotos lista para imprimir.

- **Pantalla de resumen operativo**
  - Vista rápida en 3 bloques:
    - Stock bajo o al límite.
    - Garantías próximas a vencer (30 días).
    - Piezas en reparación.
  - Cada bloque muestra su total y el detalle en grilla.

- **Seguridad por roles**
  - Login de usuario.
  - Modo administrador (edición completa) y modo lectura.
  - Restricción de botones y campos según permisos.

## Arquitectura y módulos

- `uDM.pas`
  - Inicializa y gestiona la conexión SQLite vía FireDAC.
  - Crea tablas si no existen.
  - Asegura columnas requeridas.
  - Define validaciones con triggers en base de datos.
  - Ejecuta backup automático diario.
  - Configura SQLite para mejorar concurrencia:
    - `busy_timeout`
    - `journal_mode = WAL`
    - `synchronous = NORMAL`

- `uFormLogin.pas`
  - Pantalla de autenticación y asignación de rol.

- `uFormPrincipal.pas`
  - Módulo principal de piezas: formulario, filtros, fotos, historial, exportación, impresión y ayuda.

- `uFormProveedores.pas`
  - Mantenimiento de proveedores.

- `uFormResumen.pas`
  - Dashboard operativo de alertas.

## Esquema de base de datos

La aplicación crea automáticamente las tablas necesarias:

- `Usuarios`
- `Proveedores`
- `Piezas`
- `Historial`

Además, aplica reglas de integridad y validaciones para evitar:

- nombres/referencias duplicadas en piezas,
- piezas sin datos obligatorios,
- proveedores sin nombre o con email inválido,
- inconsistencias de actualización.

## Requisitos

- Windows
- Embarcadero Delphi (recomendado Delphi 11/12 o compatible VCL)
- FireDAC (incluido en Delphi) con soporte SQLite

## Instalación y ejecución

1. Clona este repositorio.
2. Abre `Proyecto_Mantenimiento.dproj` en Delphi.
3. Compila en `Win32` (Debug o Release).
4. Ejecuta la aplicación.

En el primer inicio se generará automáticamente la base de datos `Almacen.db` y la carpeta `Backups` (si no existen).

## Flujo de uso recomendado

1. Iniciar sesión.
2. Registrar o localizar pieza por filtro.
3. Actualizar estado/cantidad/proveedor.
4. Guardar cambios.
5. Revisar **RESUMEN** para priorizar acciones.
6. Consultar historial cuando sea necesario.
7. Exportar CSV o imprimir ficha técnica según necesidad operativa.

## Buenas prácticas de operación

- Mantener siempre actualizado el campo `Estado`.
- Definir correctamente `StockMinimo` por cada pieza.
- Completar `FechaCompra` para seguimiento real de garantía.
- Asignar proveedor cuando la pieza entre en reparación.
- Revisar la pantalla de resumen al inicio de cada jornada.

## Estado del proyecto

Proyecto funcional y en evolución.  
Se recomienda mantener esta documentación sincronizada con cambios de interfaz, validaciones y reglas de negocio.