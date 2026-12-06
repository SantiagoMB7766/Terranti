# Alfa 0.12 · Las primeras huellas

25 de noviembre de 2026

## Progresión histórica

Se reemplazan las trece etapas anteriores por diez fases: Paleolítico, Mesolítico, Neolítico, Cobre, Bronce, Hierro, Antigua, Media, Moderna y Contemporánea. Los tres metales se agrupan dentro de la Edad de los Metales. Industria, electricidad, medicina, informática y exploración espacial pasan a tecnologías de la Contemporánea. Se añaden dependencias, costes y conocimiento invertido acumulado.

El avance exige años y conocimiento; las transiciones prehistóricas añaden granja, cerámica, metales y escritura. El panel muestra lo que falta, los iconos de fases y tecnologías y sus metas. Agricultura y edificios militares dejan de estar disponibles al comienzo. El primer campamento tiene banco de talla.

## Trabajo y materiales

Siete construcciones nuevas: banco de talla, puesto de pesca, granero, horno de cerámica, cercado de ganado, horno de fundición y forja. Catorce materiales con símbolos propios y catorce recetas. Oficios de pescador, pastor y minero; el artesano temprano se llama tallador.

La fabricación reserva entradas, necesita trabajo junto al edificio y solo entrega productos al acabar. Un encargo se guarda con su progreso; cancelar reintegra parte de los insumos una sola vez. Las herramientas se desgastan y ayudan a la producción; armar tropas consume equipo fabricado y piedra. Los campamentos rivales reciben acceso local a agua y mineral.

Los artesanos escogen recetas según reservas y necesidades y buscan insumos básicos si faltan. Los mineros seleccionan mineral disponible por fase y dejan de extraer cuando hay reservas suficientes. La pesca limita capturas y recupera peces con el tiempo. Los consejos vecinos construyen infraestructura, asignan oficios y pagan sus investigaciones con sus reservas.

## Interfaz y gráficos

Nuevo panel Taller con reservas, encargos y recetas. Iconos de materiales, fases, tecnologías y oficios. Gráficos propios para los siete edificios y ajuste de la arquitectura, vestuario y títulos a los nuevos grupos históricos. Se conserva la adaptación de paneles, navegación táctil, tamaño de texto y pausa de menús.

## Guardados y correcciones

Migración de las trece etapas de la 0.11, tecnologías y proyectos. Una granja antigua eleva la fase mínima al Neolítico para conservar su funcionamiento. Se conserva un guardado generado realmente por la 0.11 como prueba de compatibilidad.

Validación de materiales, recetas, progreso, prioridades y referencias a personas. Transferir el gobierno mueve inventarios sin duplicarlos; cambiar de oficio o morir cancela encargos. El ciudadano no puede ordenar fabricación del poblado. Se evitan búsquedas de rutas desde posiciones inválidas y extracciones de un recurso vacío cuando ya hay mineral suficiente.

La comprobación del ZIP extraído detectó un cierre del motor en la primera importación paralela de recursos. Se configura la importación en serie; tres importaciones sin caché y sus tres arranques posteriores pasan sin errores. El cambio afecta a la importación del editor. El registro anterior al ajuste se conserva para documentar el fallo observado.

## Comprobado y pendiente

460 comprobaciones de escenarios, 12 mundos de diez años y renderizado de interfaz en cinco resoluciones. Se conserva la prueba de continuidad de 36 años, tercera generación y cambios de gobierno.

Esta entrega profundiza sobre todo en la Prehistoria y los metales. No completa todas las edades, una campaña natural entera ni el arte de cada período. Es un proyecto fuente de Godot; no incorpora un ejecutable independiente.
