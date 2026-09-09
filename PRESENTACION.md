# Proyecto Mantenimiento - versión Free

## Objetivo

Aplicación de escritorio desarrollada en Delphi para llevar un control sencillo de piezas y proveedores de mantenimiento.

## Funciones que están listas en esta versión

- Inicio de sesión.
- Roles de administrador y operario.
- Alta y modificación de piezas.
- Búsqueda por nombre o referencia.
- Tres fotografías por pieza.
- Gestión de proveedores.
- Control básico de garantía.
- Historial de cambios preparado en la base de datos.
- Exportación a CSV.
- Ficha HTML imprimible.
- Base de datos SQLite local.

## Qué queda para una siguiente fase

Para no hacer una aplicación demasiado grande de golpe, estas mejoras se pueden desarrollar posteriormente:

1. Control completo de entradas y salidas de stock.
2. Avisos de stock mínimo.
3. Informes por proveedor, estado y fechas.
4. Copias de seguridad desde el programa.
5. Recuperación de contraseña.
6. Más opciones de configuración.
7. Mejoras en los permisos por operación.

## Demostración rápida

1. Ejecutar `Proyecto_Mantenimiento.exe`.
2. Entrar con `admin / admin`.
3. Mostrar las tres piezas de ejemplo.
4. Hacer doble clic sobre una pieza.
5. Mostrar proveedores.
6. Mostrar la exportación CSV.
7. Mostrar la ficha imprimible.
8. Cerrar sesión y entrar con `user / user` para enseñar el modo de consulta.

## Estructura

- Código fuente: archivos `.pas`, `.dfm`, `.dpr` y `.dproj`.
- Ejecutable: `Proyecto_Mantenimiento.exe`.
- Datos de demostración: `Almacen.db`.
- Base limpia de reserva: `Almacen_LIMPIA.db`.

## Comentarios de desarrollo

La idea de esta versión es mantener una estructura sencilla y fácil de mantener. Se han ido añadiendo funcionalidades poco a poco y se deja una segunda fase para las mejoras de stock, informes y configuración.
