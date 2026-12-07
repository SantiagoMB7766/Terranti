# Terranti

**Alfa 0.21 · Desarrollo activo**

Videojuego individual de estrategia, supervivencia y simulación de civilizaciones. Empiezas como fundador de un clan; puedes gobernar, formar una familia, recorrer el mundo y continuar con tus descendientes o vivir como ciudadano. El objetivo es una campaña desde la Prehistoria hasta la Edad Contemporánea, con decisiones y consecuencias persistentes.

Objetivo comercial: 0,99 € en Steam y gratuito en App Store y Google Play. La publicidad móvil queda por decidir; no se integra ningún SDK publicitario ni se contratan servicios de pago. No se ha publicado todavía.

## Empezar

Revisión de interfaz posterior a las capturas del PR #32: traducción completa de la ficha agrícola, limpieza de avisos al cambiar de historia, presupuestos de expedición sin repetir la estimación de cuatro días y descanso desactivado cuando no hay alimento. Regresiones gráficas superadas en CI 47809087621; PR #35 integrado.

Abre `project.godot` con Godot 4.7.2 Standard y pulsa F5. El repositorio contiene el proyecto fuente, no instaladores ni ejecutables verificados. La rama `main` es la versión alfa de prueba para el jugador; `develop` conserva el desarrollo activo. No es una publicación comercial.

**Estado al 7 de diciembre de 2026:** desarrollo integrado hasta PR #68, con CI correcto tras corregir una prueba. La última revisión de diálogo histórico se describe abajo y aún requiere validación. Las mejoras de `develop` no están necesariamente presentes en `main`. Las mediciones antiguas son referencias de su ejecución, no certificaciones del rendimiento actual.

### Ejecutar y actualizar desde Ubuntu/WSL

**Godot instalado en Ubuntu:** necesitas Godot 4 compatible (CI usa 4.7.2), Git y una sesión gráfica WSLg. Primera vez, desde tu carpeta personal:

```bash
cd ~
git clone --branch main https://github.com/SantiagoMB7766/Terranti.git
cd Terranti
godot --headless --path . --editor --import &&
godot --path .
```

Actualizaciones posteriores, con el juego cerrado:

```bash
cd ~/Terranti
git switch main &&
git pull --ff-only origin main &&
godot --headless --path . --editor --import &&
godot --path .
```

Sustituye `godot` por `godot4` o la ruta del ejecutable si corresponde. No se instala Godot ni se descargan modelos automáticamente.

**Godot instalado solo en Windows (recomendado si Ollama también está en Windows):** utiliza desde Ubuntu la carpeta de tu clon de GitHub Desktop, situada bajo `/mnt/c/`. Ajusta ambas rutas una sola vez; son ejemplos, no rutas detectadas en tu equipo.

```bash
cd "/mnt/c/Users/TU_USUARIO/Documents/GitHub/Terranti"
GODOT="/mnt/c/ruta/a/Godot_v4.7.2-stable_win64.exe"
git switch main &&
git pull --ff-only origin main &&
"$GODOT" --path "$(wslpath -w "$PWD")" --editor
```

Pulsa F5 cuando termine de importar recursos. Para jugar sin abrir el editor, después de haber importado:

```bash
"$GODOT" --path "$(wslpath -w "$PWD")"
```

Si ya clonaste el proyecto con GitHub Desktop, no hace falta volver a clonarlo. No uses `git reset --hard`, ni borres archivos locales para actualizar: si Git detecta cambios incompatibles, detente. Godot nativo de Windows usa la carpeta de partidas de Windows y accede al Ollama de Windows en localhost; Godot Linux utiliza datos de usuario distintos y no necesariamente comparte el localhost del anfitrión. No expongas Ollama en la red. Más información: [CLI de Godot](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) e [interoperabilidad WSL](https://learn.microsoft.com/es-es/windows/dev-environment/wsl-interop).

- WASD, flechas, mando o clic para caminar; selecciona habitantes para hablar.
- Vida permite recolectar, talar, picar, pescar, cazar, descansar y cambiar la apariencia.
- Construir permite colocar obras que los trabajadores deben terminar con recursos reales.
- P pausa; M abre el mundo; C abre comarcas o mochila según el contexto. Espacio golpea a un adulto al alcance. La guía y los perfiles explican las acciones. La flecha vuelve al panel anterior.
- La interfaz empieza con cuatro accesos y desbloquea las opciones progresivamente; Ajustes permite mostrarlas todas. Idioma español/inglés, zoom, controles táctiles y de PC.

## Simulación

| Sistema | Implementación actual |
| --- | --- |
| Tiempo | Año de 360 días por hora real a 1×. Velocidades 0,5×, 1×, 2×, 4× y 8× (2 h, 1 h, 30 min, 15 min y 7 min 30 s por año). Los menús de lectura pausan. Las acciones físicas tienen tiempos manejables. |
| Personas | Necesidades, objetivos de utilidad, oficios, afinidades, recuerdos, descontento, confianza, familias, nacimientos y sucesión. Regencia para menores; sin hijos vivos termina el linaje. Abdicación con hijo adulto; ciudadanía tras dejar el poder. |
| Desarrollo | Diez etapas: Paleolítico, Mesolítico, Neolítico, Cobre, Bronce, Hierro, Antigua, Media, Moderna y Contemporánea. Árbol de 23 nodos, proyectos con costes, requisitos y cancelación parcial. Diecinueve materiales y recetas; herramientas con desgaste. |
| Economía | Producción, almacenes, vivienda, obras, comercio y tributos con existencias reales. Los clanes extranjeros consumen alimentos diariamente; las estaciones según hemisferio, etapa tecnológica, escasez y guerra afectan a la producción agregada. Cultivos de 3 × 2, agua cercana +20 %, granero propio +15 % sin acumular varios. El agricultor debe trabajar cerca del cultivo terminado. |
| Conflictos | Clanes vecinos autónomos, treguas, agravios, reclutamiento, moral, mantenimiento, campañas y bajas. Empalizadas bloquean rutas; lanceros y arqueros con requisitos y alcance. Agredir a otro clan como gobernante puede iniciar una guerra. Previsión de campaña extranjera con participantes, coste, fuerza y probabilidad bajo el multiplicador uniforme actual; se revalida el grupo y el coste antes de partir. La estimación no anticipa cambios de población, tecnología o salud durante el trayecto. Servicios de cuidado, incendios, ronda y justicia. |
| Mundo | Atlas de Natural Earth con 177 áreas y 528 clanes en 176 áreas pobladas. Niebla, fronteras, rutas estratégicas de ida y vuelta, diplomacia, delegaciones, comercio y conquista. Los nombres actuales son orientación geográfica, no estados históricos prehistóricos. |
| Exploración física | Poblado de 64 × 44 casillas y hasta 63 comarcas exteriores persistentes. Mochila de 80 unidades, campamentos, hasta tres acompañantes, consumo diario y transporte de 120/160 unidades mediante carreta/bueyes. Ganadería con cabezas por clan, capacidad, consumo de grano y reproducción mensual; la carreta de bueyes reserva una cabeza excedente del rebaño (PR #38 integrado, CI 47815270603 correcto). Las carretas antiguas conservan su estado sin deducciones retroactivas. Los cercados muestran su población agregada mediante nueve texturas cacheadas, con reparto determinista y sin agentes adicionales; CI 47816014520 correcto, PR #39 integrado. Aún no hay animales domésticos individuales. |
| Asentamientos extranjeros | Censo persistente hasta 250 habitantes por clan, terreno y edificios derivados de semilla y época, perfiles, paseos por calles, visita con ida/estancia/regreso, comercio con reservas del atlas y conversación individual. Sin duplicar agentes ni existencias. Los oficios extranjeros todavía no producen individualmente. |
| Fauna | Doce tipos iniciales por región y época; caza y pesca con recursos, energía y equipo. La fauna visible no constituye una ecología completa. |

El calendario usa una periodización occidental simplificada: las transiciones tecnológicas no ocurrieron a la vez en todo el mundo. No asignar fechas universales a los avances ni inventar edades futuras; electricidad, informática y cohetes pertenecen a la Contemporánea.

La agricultura personal permite trabajar campos terminados desde la ficha del edificio o Vida. El trabajo requiere un adulto, agricultura desbloqueada, proximidad, energía y un turno de seis horas del mundo. La cosecha usa las bonificaciones de agua y granero y un ajuste estacional; el gobernante aporta comida y grano al almacén, el ciudadano obtiene provisiones propias. La azada se muestra durante la tarea. Las partidas anteriores se mantienen compatibles; la nueva acción temporal solo se puede abrir con versiones que la reconozcan. Regresiones de trabajo y guardado superadas en CI 47806149182; PR #30 integrado. La cobertura gráfica adicional detectó tres fallos en inglés (CI 47806931123): una plantilla genérica ocultaba la específica de provisiones. Se priorizan las plantillas con más caracteres literales, conservando el orden de inserción en empate, con regresiones de ambas formas. CI 47807691707 correcto: 325 comprobaciones de presentación y 84 capturas válidas; PR #32 integrado. Se han inspeccionado las 18 capturas nuevas: los paneles encajan, pero quedan el título y descripción del cultivo en español y un aviso antiguo visible al iniciar otra partida.

## IA y conversaciones locales

El modo predeterminado es la conversación nativa, sin servidor ni descarga: reconoce temas, peticiones explícitas en español e inglés, estado y personalidad, y registra acciones con las mismas validaciones que el modelo externo. No es un modelo de lenguaje general entrenado. También funciona en visitas extranjeras. Ollama requiere activar expresamente su opción en Ajustes; un fallo o una espera superior a seis segundos usa la conversación integrada sin duplicar efectos, salvo cancelación voluntaria. La prueba de preparación sigue disponible. CI 47826013574 correcto; PR #44 integrado.


La IA de utilidad da prioridad a la supervivencia también en menores con hambre o salud crítica; conserva el intervalo de estabilidad de objetivos tras recuperarse y las restricciones de trabajo por edad. Cinco regresiones de transición superadas en CI 47718622137; PR #26 integrado.

La conversación integrada funciona desde el primer inicio. Para probar el modelo externo opcional instala [Ollama](https://ollama.com/download) y ejecuta:

    ollama pull qwen3:1.7b

En Ajustes → Configurar conversaciones → Buscar modelos instalados, selecciona el modelo, activa Ollama y pulsa Preparar y probar modelo. Si hace falta comprueba `ollama list` y `ollama ps`; puedes probar un modelo mayor como `qwen3:4b` si tienes memoria suficiente. La latencia y la calidad dependen del equipo. No se incluyen pesos ni se descargan automáticamente; no requiere una API de pago. La opción Reducir retención del modelo local envía hasta tres mensajes recientes en vez de seis y solicita a Ollama conservar el modelo un minuto en vez de diez. No borra recuerdos ni reduce el contexto del motor de 2048 tokens; una carga posterior puede tardar más. No es detección automática de hardware.

Solo se consulta 127.0.0.1:11434; no se siguen redirecciones HTTP. Contexto 2048 tokens, 144 de salida, seis mensajes recientes, recuerdos acotados, retención de diez minutos, 6 s de conversación y 60 s de preparación, cancelación y diagnóstico. Qwen3 usa think=false. La salida estructurada se valida antes de ejecutar acciones. La IA no crea recursos ni salta reglas de edad, autoridad, distancia, disponibilidad, necesidades o guerra. El resultado efectivo queda en el historial; el modelo no sustituye a la simulación. Los residentes extranjeros tienen conversación sin acciones y memoria acotada a 24 hilos de ocho mensajes por clan, separada por protagonista.

## Partidas y compatibilidad

Se conserva la carpeta de usuario `GenesisLinajes` (normalmente AppData/Roaming en Windows), con cadenas separadas de guardado manual y automático, dos copias anteriores y recuperación de temporales válidos. El menú y la carga comparten la selección de la partida recuperable. Las migraciones mantienen personas, edificios, recursos, trabajos y progreso; las partidas nuevas no deben abrirse con versiones antiguas. Antes de actualizar, conservar una copia. Los arranques normales conservan las partidas. El reinicio temporal de la alfa queda restringido al ejecutable del editor con el argumento explícito `-- --reset-playtest`: elimina las tres ranuras manuales y automáticas y sus copias/temporales conocidos, sin borrar preferencias ni otros archivos. Es una acción destructiva: conservar una copia antes de usarla. `--keep-saves` tiene prioridad y el modo smoke y las exportaciones nunca ejecutan este reinicio. No hay partidas reales versionadas en Git. Las pruebas usan carpetas aisladas.

## Estructura técnica

- `project.godot`, `main.tscn`, `export_presets.cfg`: arranque y configuración de plataformas.
- `scripts/`: GDScript. `simulation.gd` coordina estado; `game_clock.gd` calendario; `history_catalog.gd`, `research.gd`, `crafting.gd`, `manual_work.gd` reglas y progreso; `citizen_mind.gd`, `clan_mind.gd`, `society.gd` agentes; `planet.gd`, `districts.gd`, `foreign_visit.gd`, `foreign_settlement.gd`, `settlement_layout.gd` mundo y visitas; `local_narrator.gd`, `social_dialogue.gd`, `foreign_dialogue.gd` conversación; `save_store.gd`, `state_checks.gd` persistencia y validación; `main.gd`, `world_view.gd`, `language.gd`, `journey.gd`, `player_guide.gd` presentación y navegación.
- `assets/`: arte, texturas, iconos y fuentes. Conservar los metadatos de importación y UID.
- `data/`: cartografía, regiones y traducciones.
- `tests/`: pruebas y fixtures de migración, interfaz, navegación, simulación y protocolo local simulado.
- `tools/`: utilidades de preparación de datos y verificador único `verify.py`.
- `licenses/`: atribuciones y licencias originales de terceros.

## Exportaciones por plataforma

Los perfiles de exportación son candidatos de desarrollo, no paquetes publicados. Instalar las plantillas correspondientes a la misma versión de Godot. Desde la raíz, crear primero el directorio `build` y ejecutar:

    godot --headless --path . --export-release "Windows Desktop" build/Terranti.exe
    godot --headless --path . --export-release "Linux Desktop" build/Terranti.x86_64
    godot --headless --path . --export-debug "Android" build/Terranti-Android.apk

Google Play utiliza el perfil independiente Android Google Play (AAB, ARM64, Gradle). Instalar las herramientas Java/Android y la plantilla Gradle desde el editor; configurar una clave de publicación local, nunca en Git. Después:

    godot --headless --path . --export-release "Android Google Play" build/Terranti-Android.aab

Antes de distribuir, verificar arranque, controles, pausa/reanudación, guardado, idioma y rendimiento en dispositivos reales. Steam necesita también su configuración de distribución; iOS requiere exportación en macOS con Xcode, identificador y firma del equipo de Apple. No se incluyen credenciales ni se han generado o validado paquetes en esta revisión. Ollama sigue siendo opcional en escritorio; no se presupone que esté disponible en un móvil. Referencias: [Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html), [Linux](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_linux.html), [iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html).

## Desarrollo y comprobaciones

El flujo de CI fija el SHA-256 del binario Linux de Godot 4.7.2 a partir de los metadatos de su publicación oficial, comprueba los bytes antes de extraerlos y verifica la versión ejecutada. Se elimina una consulta API por ejecución para reducir fallos HTTP 403. Al actualizar Godot, revisar y actualizar conjuntamente versión, nombre de archivo y digest. La descarga HTTPS sigue siendo necesaria. CI largo 47807364006 correcto; PR #33 integrado. 12 mundos, 1.440 meses, 115.200 pasos activos, cero fallos; media 655,54 µs, p95 1.056 µs, p99 1.299 µs. Medición del ejecutor de CI, no FPS del jugador.

`develop` es la rama de trabajo y `main` queda reservada para versiones revisadas. Conservar el código y los activos en Git, no cachés, compilaciones, registros, credenciales, modelos de lenguaje ni partidas. Mantener compatibilidad con los guardados, centralizar reglas, eliminar código realmente inalcanzable y no romper las rutas de recursos. Revisar rendimiento, interfaz y traducciones ES/EN. No utilizar servicios de pago sin autorización. Mantener este README como documentación principal, actualizar el historial resumido y usar commits para el detalle.

Para verificar con Python 3 y el motor instalado:

    python3 tools/verify.py --long --godot /ruta/a/godot

En Windows se puede usar `py -3 tools/verify.py --long --godot "C:\\ruta\\godot_console.exe"`. Omitir `--long` ejecuta la batería corta. Las pruebas de protocolo no requieren un modelo real. El verificador Python aísla los datos de usuario. Los registros históricos documentaban 893 comprobaciones satisfactorias en la 0.18; no se extrapolan a la versión actual. La batería corta de la 0.21, incluidas alpha21–alpha26, ya se ejecuta en CI; la batería larga se ha ejecutado en revisiones anteriores (última medición registrada: CI 47830220319); falta repetirla sobre la punta actual y probar Ollama real, rendimiento, dispositivos y exportaciones. Los presets de exportación no son instaladores certificados. La importación inicial de GitHub está en el commit 4f6c761; se comprobó una muestra de archivos, no una auditoría exhaustiva.

## Historial resumido

| Alfa | Cambios principales |
| --- | --- |
| 0.3 | Corrección de API, diálogo y acciones con costes y memoria. |
| 0.4 | Movimiento por intervalos, cachés e índices espaciales, renderizado selectivo, economía vecinal, guardados recuperables. |
| 0.5 | Vida personal, trabajo manual, afinidad, hogares, nacimientos y consecuencias de combate. |
| 0.6 | HUD, catálogo visual, selección, AStarGrid2D, cámara y terreno. |
| 0.7 | Guía de primeros pasos, alertas, perfiles, navegación y autoguardado silencioso. |
| 0.8 | IA de utilidad, objetivos, ayuda real, descontento, consejo y memoria. |
| 0.9 | Estrategia vecinal, movilización, treguas, comercio y obras autónomas. |
| 0.10 | Guardado manual/automático, sucesión, hogares, costes y nueva entrada al juego. |
| 0.11 | Civilización, descendencia, servicios, fronteras y modularización. |
| 0.12 | Progresión histórica, materiales, artesanía, interfaz y migraciones. |
| 0.13 | Atlas, calendario, fauna, diálogo local opcional y empalizadas. |
| 0.14 | Calendario acordado, árbol de 23 tecnologías, siete investigaciones elegidas, cuatro edificios, cinco materiales y recetas, lanceros/arqueros. |
| 0.15 | Comarcas persistentes, mochila, campamentos, navegación exterior y sucesión durante viajes. |
| 0.16 | Menú progresivo, perfiles compactos, animación, zoom, ES/EN, pesca y caza, acciones lingüísticas validadas. |
| 0.17 | Menú cartográfico, cultivos y bonos de ubicación, cantera/aserradero, validación de terreno. |
| 0.18 | Herramientas correctas, agresión y guerra, grupo, transporte, guía por capítulos y personalización. |
| 0.18.1 | Ollama más ligero, precarga, diagnóstico, cancelación y retirada del borrado automático. |
| 0.19 | Encargos, incorporación al grupo por diálogo, resultados reales, memoria por generación y seguimiento al regresar. |
| 0.20 | Rutas mundiales, delegaciones, reservas extranjeras, tributos, crónica y corrección de misiones duplicadas. |
| 0.21 | Recuperación de partidas, cachés de rutas, filtro de viajeros, censo y planos extranjeros, visita física, comercio presencial, movimiento y conversación individual. |
| Posterior a 0.21 | Importación en GitHub, bloqueo de redirecciones HTTP, aislamiento de pruebas, gitignore, documentación unificada e índice de habitantes extranjeros para consultas directas; búsqueda de proximidad sin raíces cuadradas; producción extranjera estacional con consumo, respuesta a escasez y penalización de guerra. Los parámetros económicos son iniciales y requieren equilibrio en ejecución. Se retiran lanzadores y verificadores duplicados y se conserva un único verificador multiplataforma en tools. Añadidas comprobación estática sin motor, captura visual explícita y protocolo autónomo de ramas y PR. CI operativo, correcciones de persistencia, comercio dinámico, familias extranjeras y optimización del atlas integrados. |

El detalle de las versiones y los documentos anteriores permanece en el historial de Git; no duplicarlo en nuevos archivos de cambios.

### Ciclo de trabajo autónomo

1. Leer README y comprobar la punta de develop, los PR abiertos y los resultados de las pruebas; nunca sobreescribir cambios ajenos ni usar force push.
2. Elegir un objetivo concreto del siguiente paso; crear una rama dev/*, revisar dependencias y añadir pruebas de regresión. Evitar procesos permanentes, duplicación de estado, trabajo por fotograma y asignaciones innecesarias.
3. Ejecutar `python3 tools/verify.py --static-only`; cuando exista un entorno con Godot, ejecutar la batería y capturar la interfaz en ES/EN, formatos de escritorio y vertical. Revisar visualmente las capturas, no equiparar su existencia con una revisión artística. Medir tiempos y memoria antes y después cuando se optimice rendimiento.
4. Revisar diferencias, secretos y archivos generados, abrir PR hacia develop, corregir fallos y fusionar cambios revisados sin alterar main. La promoción a main requiere pruebas de ejecución satisfactorias; no declarar pruebas no realizadas. No solicitar al propietario decisiones ordinarias ni contratar servicios de pago.
5. Actualizar este README con estado real, pruebas ejecutadas o pendientes y un siguiente paso concreto. Mantener el código y documentación sin duplicados. Git es el registro del detalle; no crear nuevos archivos de versiones.

Para comprobar sin motor: `python3 tools/verify.py --static-only`. Para capturas: `python3 tools/verify.py --visual --godot /ruta/a/godot` (en Linux sin pantalla, anteponer `xvfb-run -a`). Se esperan 126 imágenes en `build/diagnostico/visual/` (incluye agricultura personal, planificación y escasez de provisiones en ambos idiomas), fuera del repositorio. La comprobación de archivos PNG no sustituye una inspección visual real. El flujo de GitHub Actions propone un ejecutor Ubuntu estándar, Godot 4.7.2 de la publicación oficial con comprobación SHA-256, permisos de solo lectura y diagnósticos con retención de un día. Primera ejecución: importación y análisis de scripts correctos, 108 comprobaciones de presentación correctas y seis aserciones fallidas de persistencia (diálogo y censo). Se corrigen los tipos numéricos de JSON al restaurar, sin cambiar el formato del guardado. El error de ALSA del ejecutor gráfico se evita seleccionando el controlador de audio Dummy; el audio real sigue pendiente de prueba. Segunda ejecución (47681450011): 99/99 pasos correctos, incluidos guardados y comprobaciones de presentación con renderizado. La batería larga ya ha pasado en CI 47690440565; el audio real sigue pendiente.

## Registro de cambios y siguiente desarrollo

**Estado de revisión visual:** se inspeccionaron 16 vistas de la primera ejecución (escritorio y vertical). El menú principal tenía una tarjeta estrecha y desplazada a la izquierda en vertical; se ha añadido una adaptación centrada y más ancha, sin reconstruir el menú al redimensionar. La tercera ejecución (47681783611) superó CI; se inspeccionaron las seis capturas del menú, y el PR #1 se integró en develop. El panel lateral vertical y el contraste de la información siguen siendo áreas de mejora.

**Comercio:** trueque presencial con cotizaciones de 2 a 6 unidades por lote de 3, derivadas de reservas relativas y población, considerando las existencias que quedan tras vender el lote y redondeando a favor del vendedor para impedir beneficios gratuitos en el intercambio inverso inmediato. Se muestra el precio antes de confirmar y se revalidan precio, existencias, capacidad y acceso. No se crean inventarios ni datos de guardado adicionales. Regresiones de cotización, conservación y rechazo superadas en la ejecución 47682458221. PR #2 integrado en develop.

**Familias extranjeras:** el censo registra como máximo un progenitor vivo por persona; los niños iniciales y nuevos nacimientos reciben un vínculo determinista si hay un adulto con diferencia de edad adecuada. Se conserva al guardar, se eliminan vínculos de fallecidos, se muestran hijos y hermanos derivados y se incluye contexto familiar acotado en Ollama. Las partidas anteriores se migran sin crear habitantes adicionales. No es aún una genealogía completa: faltan parejas, dos progenitores, ascendencia fallecida y decisiones reproductivas individuales. Regresiones superadas en la ejecución 47683029716; PR #3 integrado en develop.

**Optimización del atlas:** distancias geográficas calculadas bajo demanda y conservadas en una matriz Float64 acotada (177 × 177 × 8 bytes = 250.632 bytes de datos), rechazo temprano de conexiones terrestres imposibles, rutas y destinos inalcanzables memoizados por red y tecnología. Se conserva el orden de Dijkstra y se protege la caché de mutaciones externas. El día simulado comparte el cálculo de la fase estacional; el mapa reutiliza su rectángulo de proyección por dibujo. Se añaden comparación exhaustiva con la regla anterior, diagnóstico temporal y pruebas de invalidación. CI 47684858109 correcto y PR #4 integrado; La prueba de aristas del PR #7 midió 56,419 ms sin caché frente a 68,798 ms con la caché anterior; no se ha demostrado una mejora en esa operación. El nuevo PR evita repetir la comprobación de fronteras y conserva un byte de acceso por arista (281.961 bytes de datos en total). Mantiene las distancias direccionales exactas, el rechazo terrestre temprano y las restricciones por época. CI 47691312852 correcto y PR #9 integrado. Aristas en la misma ejecución: 55,633 ms sin caché y 37,210 ms con caché; reducción del 33,1 % en esta operación aislada.

**Eficiencia de ejecución:** índice de identidades durante el paso de movimiento, construido junto al índice espacial y descartado al terminar; la búsqueda dentro del paso pasa de O(n) a O(1) en promedio. Traducción con revisión de idioma, sin escrituras de texto y metadatos cuando no cambian, reutilización de expresión regular y supresión del recorrido periódico en español. Se incluyen regresiones de cambios dinámicos, selección de idioma y personajes viajeros. CI 47689514955 correcto; PR #5 integrado. Microbenchmark de CI: 11.600 consultas en una población de 28, 21,955 ms lineales frente a 3,953 ms indexados; construcción conjunta del índice espacial y de personas: 0,081 ms. No equivale a una aceleración de todo el juego.

**Interfaz y navegación:** panel inferior centrado y más ancho en orientación vertical, con separación del menú principal y mayor área visible del mundo; panel lateral en horizontal, borde y márgenes revisados. Controles táctiles ocultos mientras el panel compacto ocupa su espacio, restaurados al cerrarlo. Corregida navegación a habitantes desde el poblado y restauración del estado expandido al volver; agrupación de habitantes por oficio en una sola pasada. CI 47690198151: 99/99 pasos y 142/142 comprobaciones de presentación, revisión visual de 12 capturas; PR #6 integrado. La revisión detectó avisos que podían solapar acciones. También se localizó un bloqueo circular del tutorial de conversación. Se proponen correcciones en el PR de accesibilidad y se evita repetir el informe del poblado al calcular alertas; CI 47690761596 correcto y PR #8 integrado.

**Rendimiento verificado:** PR #7 integrado. CI 47690440565: batería larga superada, 12 mundos, 1.440 meses completados, 115.200 pasos sin fallos, media 625,07 µs y máximo 13.441 µs por paso; pico de 44 habitantes y 35.514.365 bytes de memoria estática muestreada del motor. También pasaron calendario y simulación. La etiqueta `long-checks` solicita la batería ampliada sin ejecutarla en cada PR. No son mediciones de consumo eléctrico, FPS ni memoria total del proceso.

**Ollama:** perfil de retención reducida opcional aplicado a ambos chats y a la preparación del modelo; historia persistente intacta. Diagnóstico de espera total observada, tiempo del motor, carga, evaluación del contexto y tokens por segundo; cuenta de tokens del prompt registrada internamente. Se evita repetir la consulta de descendientes al construir el contexto. Regresiones del protocolo simulado superadas en CI 47698526355; PR #10 integrado. No se ha medido la inferencia real ni el consumo energético. El perfil normal conserva sus parámetros.

**Parejas extranjeras:** relaciones recíprocas persistentes, migración determinista de censos, adultos de al menos 18 años con diferencia de edad de hasta 15 años y exclusión de hermanos registrados. Emparejamiento codicioso acotado a la población del censo; se ejecuta al inicializar, cambiar población o cada 30 días de juego, nunca por fotograma. Conserva parejas existentes y elimina ambos enlaces tras una baja. La ficha y Ollama reciben el vínculo. No se atribuye todavía la reproducción a las parejas, ni se reconstruye ascendencia desconocida. El contexto de Ollama evita empezar por una respuesta de asistente huérfana al recortar el historial. CI 47699569379 correcto: 99/99 pasos, incluidos censos, protocolo local y presentación. PR #11 integrado.

**Renderizado:** reutilización de límites de cámara y listas visibles por dibujo, orden de profundidad común para fauna, habitantes y edificios; etiqueta del personaje seleccionado centrada y con fondo de contraste. Se elimina una asignación repetida por personaje. Con las ventanas modales abiertas, el mundo pausado deja de actualizar animaciones y cámara por fotograma y limita los redibujos periódicos solicitados a 5 Hz; las ventanas mantienen su tasa normal. Se cancela la detección de modelos al ocultar Ajustes y se evitan escrituras de preferencias sin cambios. CI 47700009405: 99/99 pasos y 181/181 comprobaciones de presentación, revisión de 10 capturas; PR #12 integrado. Todavía no hay mediciones de FPS, potencia eléctrica o consumo gráfico.

**Memoria genealógica:** se conserva el nombre y nacimiento de un progenitor conocido que deja de figurar en el censo, únicamente mientras algún hijo residente lo referencia. Se conservan hermanos conocidos y se excluyen del emparejamiento; no se atribuye una causa de baja que el atlas desconoce. El archivo no supera el número de vínculos parentales de la población viva, se poda al desaparecer la última referencia y no contiene agentes ni conversaciones. Ficha y contexto de Ollama distinguen presencia de ascendencia registrada. Migración compatible con censos previos; no recupera ascendientes ya perdidos. CI 47700503996 correcto; PR #13 integrado.

**Contexto lingüístico:** presupuesto de texto histórico de 1.400 bytes UTF-8 (700 en modo reducido), que descarta intercambios antiguos completos y conserva el último intercambio incluso si este por sí solo supera el presupuesto. No es un límite de tokens ni modifica recuerdos persistentes. Se rechazan respuestas explícitamente incompletas aunque tengan JSON válido. CI 47700769701 correcto tras relanzar un fallo HTTP 403 de la descarga de Godot; PR #14 integrado. Sin inferencia real medida.

**Presentación extranjera:** cabecera compartida con retrato, nombre, edad, clan, oficio y carácter; sin mostrar identificadores internos ni repetir la consulta de familia. Comercio separado y salida disponible aunque no sea posible negociar. CI 47700942561 correcto (217 comprobaciones gráficas, 60 capturas); revisión de las 12 vistas nuevas detectó una edad sin traducir y botones de retroceso ambiguos. Se añaden traducción y distinción entre volver a la ficha y cerrar la conversación. CI 47701324840 correcto: 99/99 pasos y 229/229 comprobaciones de presentación, 60 capturas; revisión de las seis vistas inglesas corregidas. PR #15 integrado.

**Recepción progresiva de Ollama:** las conversaciones locales y la preparación reciben NDJSON por HTTPClient no bloqueante, con consulta cada 20 ms solo mientras hay una petición activa, cancelación, límite temporal y máximo de 256 KiB recibidos. Se mide el primer fragmento de contenido (no un token individual) y se distingue espera de recepción en la interfaz. No se muestra texto parcial ni se ejecutan acciones hasta recibir el cierre y validar JSON completo. Sin redirecciones ni nuevas dependencias. Regresiones del protocolo simulado superadas en CI 47702020890 (99/99 pasos); PR #16 integrado. PR #18 añade prueba HTTP/1.1 chunked real en el servidor simulado y protección de diagnósticos y timeout ante llamadas concurrentes sobre la misma instancia; CI 47702619734 correcto, integrado. Sin medición con modelo real.

**Economía extranjera:** informe de previsión del próximo día accesible desde la ficha de habitantes, incluso sin permiso de comercio. Producción y consumo, balances y reservas previstas con las mismas tasas que aplica el atlas; sin modificar estado ni simular agentes adicionales. La previsión excluye tributos, comercio, gastos de guerra y cambios de población. Se añaden 288 escenarios de equivalencia y seis capturas. La primera ejecución combinada (47702353191) pasó el cálculo, pero falló una expectativa de encabezado en minúsculas; se corrigió la prueba. Revisión de seis capturas detectó Población sin traducir al inglés; se añadió traducción y regresión específica. CI 47702951155 correcto: 99/99 pasos; PR #17 integrado.

**Auditoría en curso:** revisados calendario, guardados, IA de utilidad, atlas, estadísticas, combate, retratos, investigación, artesanía, fauna, transporte y fronteras; no es una auditoría exhaustiva de todos los archivos. PR #20 integrado tras CI 47708086172: 1.440 meses y 115.200 pasos sin fallos; cadencia de combate de 0,7 s con resto acumulado, liberación de índices transitorios y caché de 1.024 retratos con clave numérica canónica y sustitución FIFO. Inspeccionadas diez capturas, sin regresiones observadas en ellas. La cadencia corregida puede cambiar el equilibrio militar. PR #21 integrado tras CI 47708377951: 102/102 pasos, validación de identidades y contadores discretos, estadísticas exactas por rango más próximo y Welford. Doce mundos completados, 115.200 pasos activos, media 645,62 µs, p50 604 µs, p95 1.048 µs, p99 1.425 µs, desviación estándar muestral 292,26 µs, máximo 10.743 µs y memoria estática muestreada 36.717.808 bytes (incluye instrumentación de prueba). Las mediciones se hicieron en la rama del PR #21, antes de verificar todos los cambios juntos; no equivalen a FPS ni consumo del juego.

**Integridad temporal y guardados:** PR #19 corrige el cierre anticipado del mes, conserva y promueve el temporal válido más reciente antes de sobreescribirlo y mantiene la segunda copia independiente si solo existe un archivo recuperable. Las regresiones iniciales revelaron que el atlas recorría regiones según orden de inserción, que cambia al serializar JSON; ahora utiliza el orden geográfico del catálogo y conserva la secuencia aleatoria y la prioridad de comercio limitado. CI 47708667873 correcto con batería larga sobre base del PR #20. CI 47709175638 correcto: 102/102 pasos, 12 mundos, 1.440 meses y 115.200 pasos activos sin fallos; media 629,28 µs, p95 1.004 µs, p99 1.346 µs. PR #19 integrado.

**Investigación, identidad y guerra:** claves positivas canónicas en investigación, artesanía, transporte y diálogo; rechazo de alias que podrían duplicar entradas. Investigación calcula la mejor tasa elegible por clan en una pasada O(N+J), sin caché persistente; se compara con el algoritmo anterior en 288 escenarios. Artesanía reutiliza población y época por decisión. Fronteras reutiliza potencias militares por decisión y contabiliza guerras solo después de movilizar tropas. CI 47710747864 correcto (102/102 pasos, 1.440 meses, 115.200 pasos activos); PR #22 integrado. Media 854,67 µs, p95 1.351 µs, p99 1.799 µs; superior a la medición previa en otro ejecutor, no permite atribuir mejora o regresión causal sin una comparación controlada.

**Navegación:** BFS multifuente de orillas con consulta O(1), tabla derivada de 11.264 bytes, invalidada al reconstruir navegación. Selecciona por distancia cardinal alcanzable. Modelo independiente: 531.441 mapas pequeños y 2.125.764 consultas sin discrepancias; CI 47714142458 correcto sobre PR #23; integrado en develop. CI 47714255715 correcto sobre PR #24 (recorrido incremental de NDJSON, límites de contenido y métricas de Ollama); integrado en develop. Falta verificar ambos juntos.

**Acceso a recursos:** componentes conexas cardinales derivadas de la navegación, O(V+E) al construir y O(1) al comprobar conectividad. Evita elegir madera o piedra inaccesibles cuando existe una alternativa en el radio original. El índice ocupa 11.264 bytes de datos en el mapa actual y se invalida con navegación; no cambia el guardado. La distancia se mide desde el centro de la casilla para que la caché sea determinista. No garantiza una ruta de coste mínimo entre recursos. Regresiones superadas en CI 47718528979; PR #25 integrado.

**Genealogía extranjera ampliada:** las nuevas incorporaciones al censo pueden registrar dos progenitores si el primero tiene una pareja ya establecida y ambos cumplen la diferencia de edad. Se conservan vínculos tras una baja mientras un descendiente los referencia; los hermanos de ambas líneas comparten la restricción de emparejamiento. La ficha y Ollama reciben ambos nombres y su presencia. Los guardados anteriores no adquieren un segundo progenitor retroactivamente. El atlas sigue determinando los cambios netos de población; no es una simulación individual de fertilidad. Regresiones superadas en CI 47800872347; PR #27 integrado.

**Comercio por caravanas:** ofertas presenciales de uno o cinco lotes (3 o 15 unidades), con precio marginal recalculado después de cada lote virtual. La compra conjunta se valida íntegramente antes de transferir recursos y produce el mismo resultado que cinco compras individuales; los precios, capacidad y existencias se revisan de nuevo al confirmar. Interfaz ES/EN y seis regresiones; CI individual 47801072227 y CI conjunto 47805169179 correctos; PR #28 integrado. Sin nuevas variables de guardado.

**Logística de expediciones:** al partir se eligen provisiones para 4, 8 o 16 días de estancia, además de ambos trayectos; se cobra exactamente el presupuesto confirmado. El panel del viaje estima la reserva restante, consumo por día, déficit y margen de días completos. Los cálculos redondean los trayectos hacia arriba; son conservadores, no garantizan la supervivencia ni impiden regresar con pocas raciones. Se conserva la salida de cuatro días por defecto y el mismo esquema de guardado. Ocho regresiones superadas en CI 47805560285; PR #29 integrado.

**Trabajo extranjero:** un viajero adulto puede negociar con un residente adulto un trabajo por raciones. La producción de madera depende de su habilidad; el salario sale del almacén del clan y aumenta cuando escasea la madera. Se protege una reserva mínima de alimentos, capacidad de ambas partes, energía y turno de trabajo ya existente. Se ejecuta al confirmar, sin tarea animada ni nuevos datos persistentes. Nueve regresiones superadas en CI 47806565207; PR #31 integrado.

**Ganadería:** los cercados alojan ocho animales cada uno; los guardados anteriores con cercado terminado reciben cuatro fundadores implícitos. Se registra la población al trabajar o actualizar el mes. Una ración de grano por cuatro animales (redondeo superior), crecimiento limitado a capacidad y pérdidas con escasez. Cada receta de pastor aprovecha una cabeza y conserva dos reproductores; los nuevos animales cuestan grano y comida. Los rebaños se transfieren al cambiar el gobierno. UI ES/EN y 14 regresiones superadas en CI 47814576843; PR #36 integrado. El modelo es agregado, sin identidad ni edad individual.

**Navegación personal:** la búsqueda automática de comida, madera, piedra y pesca explora casillas alcanzables mediante BFS cardinal, sin ordenar todos los recursos ni limitarse a 32 candidatos. Busca el mínimo de pasos cardinales hasta una posición que cumpla el alcance de trabajo, y A* calcula el trayecto real. Usa el mapa actual, interior o exterior; memoria temporal acotada a cinco bytes por casilla para cola y visitados. O(V+E) con vecindarios constantes. Ocho regresiones superadas en CI 47815375114; PR #37 integrado.

**Domesticación:** un gobernante adulto puede incorporar jabalíes, renos y guanacos al rebaño desde el mapa del poblado, con agricultura, espacio, proximidad, tres de grano, veinte de energía y un turno de trabajo. La captura retira exactamente una identidad silvestre y aumenta la población agregada en una cabeza. Los nuevos cercados construidos por el jugador empiezan vacíos; los antiguos completados conservan fundadores implícitos. La destrucción de cercados reduce la población al espacio restante sin reapariciones. La reposición pagada sigue disponible en todas las regiones. Es una abstracción de jugabilidad, no reproducción ni identificación por especie doméstica. Nueve regresiones superadas en CI 47817352775; PR #40 integrado.

**Parcelas rurales:** cultivos y cercados comparten la misma huella de seis casillas para el terreno, vista previa y colisiones con obras nuevas. La restricción es bidireccional: una parcela no tapa caminos y las obras posteriores no tapan parcelas; se aplica también a clanes rivales. Se mantienen los guardados existentes sin invalidar edificios ya colocados. Nueve regresiones superadas en CI 47817881104; PR #41 integrado.

**Cuotas comerciales:** desde el atlas se puede pausar un acuerdo o fijar 0,5, 1 o 2 unidades diarias de alimento por madera a su precio 1:1 existente. Se comprueba cada operación completa contra una reserva de alimento local de media unidad por habitante, una reserva de madera extranjera de un cuarto por habitante y su capacidad de alimentos. El valor anterior de 0,5 sigue siendo el predeterminado; solo se guarda una cuota distinta. Se conserva el orden determinista del atlas y no se añade coste de población por clan (una consulta perezosa por día con comercio). Doce regresiones superadas en CI 47818421991; PR #42 integrado.

**Guía progresiva y avisos:** cuatro pasos físicos iniciales, diez lecciones de pantallas disponibles por etapa, progreso independiente de los desbloqueos, acciones directas y ayuda de IA, ganadería y comercio. Se retiran el modal de bienvenida duplicado, el aviso de guardado inicial y los avisos de cruce ordinario de comarcas. El HUD exterior muestra las raciones y el acceso a la mochila; las comarcas se nombran por dirección respecto al poblado. Se conserva la guía contextual de necesidades urgentes. CI 47829275063 correcto tras conservar el orden de los temas anteriores; PR #47 integrado.

**Revisión visual y arranque:** PR #45 corrige profundidad y selección junto a edificios y reduce la hoguera; CI 47826935665 correcto, 371 comprobaciones gráficas. PR #46 implementa el reinicio temporal de historias y conserva preferencias; CI 47827658461 correcto. PR #48 mejora refugios, almacenes, contorno y ropa de personajes y cámara; CI 47829047811 correcto, 380 comprobaciones de presentación y 102 capturas, con inspección de las seis nuevas vistas de detalle en ES/EN. Aún hay espacio para mejorar variedad de terreno, animaciones y aglomeraciones.

**Conversación y juego probado:** PR #49 integrado en main, CI largo 47830220319 correcto: 12 mundos, 1.440 meses y 115.200 pasos sin fallos; media 882,03 µs, p95 1.401 µs, p99 1.706 µs en este ejecutor, no FPS ni comparación causal. PR #50 integrado, CI 47831235303 correcto: gramática bilingüe de peticiones completas, seguimiento acotado del tema anterior, preguntas sobre salud/edad/recuerdos, sucesión sin órdenes ni disputas heredadas y chat con historial desplazable y sugerencias. Se probaron envíos desde la UI propia/extranjera y se inspeccionaron las seis nuevas capturas; 410 comprobaciones gráficas, 108 imágenes. No equivale a comprensión general de lenguaje ni a inferencia real de Ollama. PR #51 integrado, CI 47831811975 correcto: terreno decorado por bioma, orillas detalladas, selección de árboles visibles por filas, comparación de 176 vistas contra recorrido completo y etiquetas geográficas en el mapa alejado. Sin nuevos campos persistentes. PR #52 integrado, CI 47832452149 correcto: búsqueda BFS compartida de casillas alcanzables para cazar y domesticar, selección de fauna alcanzable, comprobación previa de energía/equipo y rechazo de caza con personaje muerto o trabajo activo; seis regresiones. Conserva los costes y el radio de tres casillas.

**Rediseño de interfaz:** PR #53 integrado, CI 47835227769 correcto: portada de atlas sobria, botones y paneles renovados, cuatro accesos flotantes, menú de pausa y ajustes de IA separados. Se retiran controles ocultos y variables sin uso; se comparten estilos primarios y del dock. Se inspeccionaron las capturas en escritorio y formato vertical. PR #55 integrado, CI 47836242294 correcto: configuración de IA al comienzo de Ajustes, menú de pausa y de IA de altura adaptable, sin encabezado vacío de exploración. La elección de salida usa BFS acotada y una ruta A* final en vez de hasta 64 consultas A*, minimizando pasos cardinales de selección, no garantizando el óptimo ponderado. 470 comprobaciones de presentación, 126 capturas. PR #56 integrado, CI 47836637552 correcto: consulta directa de costes, distancias cuadradas, salidas tempranas en comprobación de recursos y bonificaciones rurales, informe de viviendas y obras en un recorrido y rechazo de posiciones no finitas. Sin nuevos campos persistentes. PR #54 integrado, CI individual 47835660528 y conjunto 47836832560 correctos: tras fallo de Ollama, diálogo integrado durante 30/60/120 s según fallos consecutivos, sin ampliar espera por cancelación voluntaria; una prueba manual exitosa restablece el modelo. El nombre del modelo se guarda al confirmar o salir del campo, no por cada tecla.

**Protección de partidas:** reinicio de prueba explícito y exclusivo del editor; cinco comprobaciones nuevas de la política de arranque. CI 47841479831 correcto; PR #57 integrado. PR #58 integrado, CI 47841886657 correcto: conversaciones extranjeras basadas en edad, etapa histórica y parentescos registrados. PR #59 integrado, CI 47842180226 correcto: perfiles Linux y AAB; no equivale a exportaciones verificadas.

**Conversaciones extranjeras:** la conversación nativa omite el recorrido genealógico del censo cuando el tema no es familiar; la ficha y Ollama mantienen el contexto anterior. Dos comprobaciones de presentación nuevas por escenario. Sin cambios en guardados; CI 47844302916 correcto, PR #60 integrado. Pendiente de medir impacto real.

**Continuidad dinástica:** la sucesión civil recalcula el heredero del nuevo protagonista, elimina el estado de regencia y asuntos del anterior gobierno; el desempate de hijos de igual edad usa su identidad. La sucesión real conserva su prioridad de designación y reinicia la regencia anterior. Seis comprobaciones nuevas, incluidas dos generaciones sucesivas fuera del poder y recarga del guardado. CI 47845136198 correcto; PR #61 integrado. La muerte sin hijos vivos mantiene el final de linaje existente; una continuación opcional con otro ciudadano requeriría una decisión de diseño independiente.

**Selección de parejas:** se sustituye la copia y ordenación de todos los candidatos por una búsqueda lineal del máximo elegible, con una consulta de afinidad por candidato evaluado. El criterio de puntuación y los requisitos de parentesco, edad, pareja y clan se conservan; los empates se resuelven por menor ID (antes sin criterio explícito). El coste de ordenar por aspirante pasa de O(N log N) a O(N) para la selección por puntuación, sin contar las consultas de parentesco, y se evita el array temporal. Cuatro comprobaciones añadidas, incluida comparación con referencia ordenada y conservación del estado RNG. No hay campos persistentes nuevos. CI 47846218752 correcto; PR #62 integrado. Pendiente de medición de rendimiento.

**Alcance de combate:** se calcula una sola distancia euclídea y un único número de muestras por consulta de arquería, conservando el muestreo previo de media casilla y el tratamiento del agua. Se rechazan coordenadas no finitas o fuera del mapa antes de consultar terreno. Cuatro comprobaciones nuevas, incluida equivalencia sobre 225 objetivos. CI 47849677467 correcto; PR #63 integrado. Pendiente de medición real.

**Rutas de refugio:** se precalculan las constantes de seguridad y se omiten búsquedas A* cuando la puntuación máxima posible de un destino no supera la mejor ruta segura encontrada. Se conserva la puntuación original, el orden de desempate y el umbral de seguridad. Prueba de equivalencia contra búsqueda exhaustiva en varios escenarios. Sin cambios en guardados; CI 47850674712 correcto, PR #64 integrado. Pendiente de medición de rendimiento.

**Economía y demografía local:** agrupación transitoria de habitantes vivos por clan para la cosecha mensual y los nacimientos rivales; parejas evaluadas dentro de su clan; recuento de edificios terminados por decisión de construcción y consulta directa del coste. Cinco pruebas nuevas, CI 47851329321 correcto; PR #65 integrado. Sin cambios de guardado y sin medición real de rendimiento todavía.

**Familia:** los fallecimientos actualizan el heredero si se pierde el designado; un nuevo nacimiento puede recuperar la sucesión. Se verifica la reciprocidad de pareja, el intervalo de nacimiento de ambos padres y el parentesco, se utiliza la generación mayor de los padres y ambos recuerdan el nacimiento. Se mantienen los costes y probabilidades de nacimiento existentes para hogares válidos. Siete comprobaciones nuevas; CI 47851904249 correcto, PR #66 integrado.

**Regencias y relaciones:** el consejo conserva un regente adulto vivo de la casa gobernante mientras el protagonista es menor; si fallece, busca otro sin generar residentes artificiales, y al alcanzar los dieciséis años termina la regencia. Se reutiliza el valor de afinidad realmente guardado para evitar consultas redundantes, con el límite de 2400 vínculos intacto. Diez comprobaciones nuevas de regencia, recarga y límites de relaciones. CI 47854527523 correcto; PR #67 integrado. Pendiente de medición de rendimiento.

**IA de residentes:** se comparan las seis utilidades sin crear un diccionario temporal, con idénticas fórmulas y prioridad de empate. Se evita una consulta redundante de estado mental, se reutiliza el contexto del clan por decisión y se conserva la menor distancia cuadrática a obras pendientes sin volver a calcularla. Tres comprobaciones adicionales, incluida comparación con el algoritmo de referencia en 1024 perfiles reproducibles. CI 47855754855 falló por un nombre reservado en el bucle de la prueba; corregido, CI 47856539965 correcto y PR #68 integrado. Pendiente de medición real.

**Diálogo histórico en revisión:** los habitantes locales responden con la etapa de su propio clan, aunque difiera de la del jugador. Traducción ES/EN y tres comprobaciones de regresión; pendiente de CI. No altera guardados ni ejecuta órdenes.

**Siguiente paso concreto:** mejorar los paneles de economía, familia, ejército y construcción con fichas compactas y controles agrupados; profundizar en el diálogo y las relaciones, revisar renderizado y medir rendimiento. Los PR #53–#56 están integrados; CI 47808866832 correcto para la previsión militar. La primera ejecución 47808120223 falló una aserción que confundía el prefijo del mensaje de rechazo con el de éxito. Falta medir inferencia con Ollama real, FPS, energía y rendimiento en el equipo del jugador. Mejorar la presentación y la jugabilidad en paralelo cuando no haya dependencias. Los comandos de ejecución para Windows/WSL están en Empezar.

Consolidar inicio, controles, legibilidad y rendimiento antes de sumar complejidad. Profundizar economía y oficios extranjeros con producción reconciliada, familias y linajes persistentes, mercados y precios, movimiento y rutas físicas, colonización, fauna y ganadería individual. Ampliar suministros, formaciones, portones y asedios, conectando campañas estratégicas con enfrentamientos locales. Dar contenido específico a cada edad (infraestructura antigua, gremios medievales, navegación moderna, industria y redes contemporáneas). Mejorar arte por época, animaciones, sonidos, equilibrio y traducciones. Validar la experiencia de una campaña larga, Windows y Android; iOS y distribución de modelos locales quedan pendientes. No presentar el atlas como un planeta continuo ni los perfiles extranjeros como una economía laboral completa.

## Créditos y referencias

El código y arte propios no se distribuyen bajo una licencia abierta; los componentes de terceros conservan sus licencias. Véase [licenses/CREDITOS.md](licenses/CREDITOS.md), Godot MIT, DejaVu y Natural Earth (dominio público). Referencias de diseño: Stardew Valley, Reigns, Norland, WorldBox, Civilization, Clash of Clans, Rise of Kingdoms y Assassin's Creed; no se incorpora código ni arte de esos juegos. Referencias técnicas: [Ollama API](https://docs.ollama.com/api/chat), [salidas estructuradas](https://docs.ollama.com/capabilities/structured-outputs), [Natural Earth](https://www.naturalearthdata.com/about/terms-of-use/). La clasificación histórica sigue la periodización de [INTEF](https://descargas.intef.es/recursos_educativos/It_didac/CCSS/3/10/Las_epocas_de_la_historia/).
