# Sistema de Gestión de Almacén y Mantenimiento

Aplicación profesional desarrollada en **Delphi** para el control de inventario técnico, piezas de repuesto y seguimiento de garantías.

##  Características Principales

* **Gestión de Inventario:** Control total de piezas con campos de Referencia Única, Medidas y Estado.
* ** Visor de Imágenes Avanzado:** * Soporte para hasta 3 fotografías por pieza (almacenadas en base de datos).
    * Visor emergente (Popup) con zoom al hacer doble clic.
* ** Sistema de Garantías Inteligente:** * Cálculo automático de cobertura técnica.
    * Alertas visuales por colores (Semáforo): Verde (En garantía), Naranja (Próximo a expirar), Rojo (Caducado).
* ** Documentación y Reportes:**
    * Exportación completa de datos a formato **CSV/Excel**.
    * Generación de **Fichas Técnicas en HTML** con fotos integradas, listas para imprimir.
* ** Seguridad:** Sistema de login con roles (Administrador/Operario) y restricción de funciones.
* ** Base de Datos:** Motor ligero **SQLite** integrado.

##  Instalación y Uso

1. Clona el repositorio.
2. Abre el proyecto `.dproj` en Delphi (versión 11 o superior recomendada).
3. Asegúrate de tener instalados los componentes de **FireDAC** para SQLite.
4. Compila y ejecuta.

##  Notas de Desarrollo
Este proyecto utiliza un DataModule (`uDM`) para la persistencia de datos y una interfaz dinámica construida por código para mayor flexibilidad.