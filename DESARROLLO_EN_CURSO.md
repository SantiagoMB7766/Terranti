# Rama de desarrollo — posterior a Alfa 0.20

Base: Alfa 0.20, sin publicar nueva versión. El usuario ha delegado las decisiones de diseño y mantenimiento; agrupar cambios en entregas amplias, no enviar ZIP por cada avance. Mantener el código fuente como referencia, no sustituirlo por resúmenes.

## Cambios acumulados (2 diciembre 2026)

- Recuperación de partidas: seleccionar guardado manual/autoguardado por fecha, incluyendo temporales válidos y copias si falta el archivo principal. La vista previa y la carga comparten la misma selección. Las copias recuperadas se abren en pausa. La recuperación manual de una copia explícita no cambia silenciosamente a otra.
- Atlas: caché de la red de rutas por simulación, invalidada por origen, fronteras conocidas y nivel de navegación. No se guarda ni modifica el formato de partidas.
- Interacción: el atajo de conversación ignora aldeanos ausentes y no intenta hablar con los del poblado desde una comarca exterior.
- 12 comprobaciones nuevas en tests/test_alpha21.gd; añadidas al verificador de Windows (el de Python descubre los tests automáticamente).

## Verificación

Integridad JSON, referencias preload y git diff --check: correctas. Godot y Ollama no están instalados en este entorno; pruebas de ejecución y mediciones pendientes. No se ha modificado la versión publicada ni se ha borrado ningún guardado.

## Siguiente trabajo

Continuar auditoría, perfilar búsqueda de caminos y bucles de simulación. Integrar poblados extranjeros persistentes por etapas: identidad regional, conservación de población/recursos y viajes físicos; después ganadería, guerras y contenido histórico. No declarar esos sistemas implementados hasta comprobarlos. Mantener el contrato de diseño de AGENTS.md.

## Segunda tanda de desarrollo (2 diciembre 2026)

- Acompañantes: planificación de rutas exteriores reutilizando `path`, con intervalo de 0,5 s en lugar de buscar una ruta por fotograma. Sin ruta accesible, esperan y reintentan; no avanzan directamente hacia el objetivo. Al restaurar una partida se usa el terreno de la comarca para todos los viajeros presentes, no solo el protagonista.
- Separación entre viajeros y residentes: los ausentes no entrenan ni se movilizan en campañas locales, no cuentan para el poder militar local ni los asedios, no participan en encuentros sociales del poblado ni se consideran disponibles para reasignaciones automáticas. Los nacimientos simulados requieren a ambos progenitores presentes; no se gana apoyo político ni se recupera el trono desde coordenadas coincidentes de otra comarca.
- 12 comprobaciones de regresión en `tests/test_alpha22.gd`, incorporadas a los verificadores. Se conserva el formato de guardado y no se cambia la versión publicada.
- Validación estática: referencias preload, JSON y `git diff --check`. No se ha ejecutado Godot; rendimiento y regresiones de ejecución pendientes. Próxima prioridad: visitas a asentamientos extranjeros con identidad persistente y recursos reconciliados con el atlas.

## Tercera tanda de desarrollo (2 diciembre 2026)

- Identidades extranjeras: `foreign_settlement.gd` materializa un censo compacto al consultar explícitamente un clan conocido del atlas. Cada registro conserva un número individual, nombre y día de nacimiento; la identidad completa combina territorio, clan y número. No se crean agentes en el poblado local ni se duplican recursos. El censo utiliza un RNG independiente. Se mantiene la población estratégica como fuente única; cuando cambia, se retiran registros o se asignan números nuevos que no reutilizan los anteriores. Los clanes no consultados siguen siendo resúmenes; los censos sin cambios no se recorren diariamente.
- Atlas: acceso a habitantes de clanes extranjeros conocidos (también bajo control del jugador), listado paginado y traducción ES/EN. No se permite inspeccionar territorios desconocidos ni crear un duplicado de los vecinos locales. Las reservas se muestran directamente desde el atlas, sin almacenes paralelos. La apertura del censo marca la partida como modificada.
- Guardados: campo opcional por clan, validación de cantidad, unicidad, secuencia de IDs y fechas. Los guardados antiguos sin censos se mantienen válidos. Es una primera capa de identidades, no una simulación demográfica completa: las bajas netas del atlas no distinguen causas, las edades aún no determinan mortalidad y faltan familias, edificios, viaje físico y conversación con esos habitantes.
- Corrección: terminar una muralla del poblado no cambia las coordenadas ni la ruta de personas que están físicamente en otra comarca.
- 19 comprobaciones en `tests/test_alpha23.gd`, añadidas al verificador de Windows; verificador Python las descubre automáticamente. JSON y rutas preload comprobados; `git diff --check` correcto. Godot y Ollama no disponibles, por lo que las pruebas no se han ejecutado. Siguiente trabajo: viaje personal con trayecto de ida y vuelta, representación del asentamiento y reconciliación de personajes, sin presentar el censo como un poblado físico.

## Cuarta tanda de desarrollo (2 diciembre 2026)

- Plano extranjero: `settlement_layout.gd` genera una disposición espacial de 64 × 44 casillas por semilla, territorio e índice de clan, con terreno, viviendas y puntos individuales del censo. La época y el nivel de fortificación determinan la presencia visual de cultivos y una torre. Las viviendas son una representación de la población, no un nuevo inventario ni una simulación de familias. No se guarda una copia del plano: se reconstruye de forma determinista. Hasta 250 residentes tienen posiciones distintas; los nacimientos no recolocan los registros anteriores, aunque una baja puede modificar la resolución de una colisión de posiciones.
- Interfaz: al consultar habitantes desde el atlas aparece un plano de lectura, con los mismos recursos gráficos de edificios, selección de habitantes y sus identidades, y listado paginado. Se conservan las traducciones ES/EN. No hay todavía desplazamiento físico del protagonista ni conversaciones con extranjeros. El plano no altera el estado de la partida, el RNG principal, las reservas ni los agentes del poblado local.
- Pruebas: `tests/test_alpha24.gd` incorpora 13 comprobaciones de determinismo, aislamiento del estado, reconstrucción tras carga, población máxima, edificios, crecimiento, asentamientos vacíos y selección en un Control. Se ha añadido al verificador de Windows; el de Python lo descubre automáticamente. Se han verificado JSON, rutas preload, 300 permutaciones de posiciones mediante Python y `git diff --check`. No se ha ejecutado Godot; falta verificar tanto las pruebas GDScript como la presentación visual.
- Próxima fase: incorporar la llegada del personaje al asentamiento y el tránsito de ida y vuelta con provisiones; mantener este plano como una proyección de la población estratégica hasta que los agentes extranjeros tengan un ciclo de vida detallado.

## Quinta tanda de desarrollo (2 diciembre 2026) — viaje personal y asentamientos visitables

- Implementación de `foreign_visit.gd`, integrada con calendario, atlas, movimiento, grupo y mochila. Se puede seleccionar un clan extranjero descubierto y viajar personalmente. La ida y el regreso usan la duración real calculada por el atlas; se cargan provisiones una sola vez (ambos trayectos y cuatro días de margen). El tiempo sigue avanzando en el poblado de origen. Se impiden movimientos y extracción durante el tránsito; el usuario puede acelerar el tiempo con los multiplicadores habituales. Los clanes en guerra no admiten nuevas visitas.
- Llegada a una vista física de 64 × 44 con terreno, caminos, edificios de la época y retratos deterministas de los residentes del censo. El protagonista se mueve mediante los controles habituales y los acompañantes le siguen. Los residentes extranjeros son representaciones de identidades persistentes, no agentes del poblado principal; su selección utiliza una señal independiente. Todavía no tienen oficios autónomos, movimiento propio, relaciones familiares ni conversaciones lingüísticas. No se puede fundar un asentamiento ni combatir en esta vista. La extracción de sus recursos está bloqueada para no crear una economía paralela.
- Comercio físico con adultos cercanos: tres alimentos por tres maderas o a la inversa, con validación de distancia, reservas, guerra y capacidad. Se usan las reservas estratégicas del clan. Descansar cerca de su hoguera consume una ración por turno. La mochila advierte de las provisiones recomendadas para volver. El retorno entrega el contenido restante una sola vez y restaura la ubicación original del grupo.
- Guardados: campo opcional `districts.visit` para destino, fase y duración, sin duplicar el plano ni el censo. Las partidas anteriores sin el campo siguen admitidas; las nuevas partidas durante viajes no son compatibles con versiones anteriores del juego. La sucesión termina el viaje y limpia la mochila. Corregido también el regreso de acompañantes en comarcas normales y el atajo E para que use el mismo filtro de proximidad que el mando. El desplazamiento exterior ya no toma el bono de caminos del poblado de origen. La textura del terreno reutiliza el array en vez de pedirlo por cada casilla.
- Interfaz y guía ampliadas en ES/EN. Nuevo test `test_alpha25.gd` para rutas, consumo, estados de viaje, comercio, retorno y sucesión, registrado en ambos verificadores. Verificación estática: JSON, rutas de scripts, fórmulas de viaje y `git diff --check`; falta ejecutar Godot, las pruebas GDScript y evaluar la presentación y el rendimiento en juego. No se publica ZIP ni cambia la versión entregada.
- Próxima prioridad: autonomía cotidiana de los residentes extranjeros, conversaciones con el modelo real y economía más variada, antes de permitir combate en asentamientos visitados.

## Sexta tanda y publicación Alfa 0.21

- Perfiles extranjeros deterministas con rasgo de personalidad y oficio de contexto; paseo acotado por las calles, sincronizado con el calendario. Renderizado, selección, proximidad y comercio comparten posición. Se evita consultar el terreno por cada casilla durante el dibujo. No hay todavía producción individual ni familias extranjeras.
- Diálogo libre con Ollama por separado de las acciones locales, con contexto de clan, época, edad, personalidad y reservas, cancelación, límite de espera y respuestas breves. Memoria acotada a 24 residentes por clan y ocho mensajes por residente, separada por protagonista. No ejecuta acciones de juego ni inventa transacciones. Se elimina el historial al retirar al residente del censo. Campo opcional validado en los guardados.
- Test `test_alpha26.gd` y ambos verificadores. Versión visible 0.21. Empaquetar el código fuente sin Git, cachés ni registros de revisiones históricas; conservar la documentación y pruebas. Godot y Ollama no están disponibles para ejecutar la nueva versión.
