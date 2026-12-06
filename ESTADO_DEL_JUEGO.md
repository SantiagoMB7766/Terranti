# Estado de Terranti 0.20

| Parte | Funciona en esta entrega | Falta |
| --- | --- | --- |
| Mundo | Cartografía terrestre, 177 áreas, 528 clanes, niebla, expediciones con rutas de ida y vuelta, delegaciones diplomáticas, comercio con existencias, alianzas, campañas y control resumido. | Conectar los países del atlas con poblados detallados y rutas físicas; microestados y más detalle costero. |
| Región local | Poblado de 64 × 44 casillas conectado a hasta 63 comarcas persistentes; mochila, caza, campamentos, regreso y trabajo del poblado durante el viaje. | Poblados extranjeros, colonización, trabajadores viajeros y terreno sin transición entre pantallas. |
| Tiempo | Un año por hora a 1x; multiplicadores de 0,5x a 8x, calendario guardado y necesidades diarias. | Equilibrio de una campaña completa y ritmos de producción, ecología y acontecimientos. |
| Historia | Diez fases hasta la Contemporánea, requisitos, investigación y proyectos repetibles. | Contenido abundante y cadenas completas para cada edad posterior a la Prehistoria. |
| Trabajo | Diecinueve materiales y diecinueve recetas, encargos con reservas, herramientas, picado y recolección manual con progreso. | Vetas diferenciadas, transporte físico, almacenes por edificio e industria más extensa. |
| Conversación | Diálogo sencillo de reglas; con modelo instalado, conversación libre y propuestas de acciones verificadas: acompañar, descansar, trabajo y compartir comida. | Comprensión general sin modelo, recuerdos narrativos más largos y mayor variedad de actos sociales. |
| Modelo local | Detección de modelos instalados en Ollama y respuesta estructurada con acciones. Las respuestas inválidas no ejecutan acciones. | Distribución de un modelo compatible, evaluación de calidad y rendimiento en equipos finales. El incluido por defecto es un sistema de reglas. |
| Familia | Pareja, descendencia, regencia, sucesión estricta y final sin hijos vivos; vida fuera del poder. | Más vida ciudadana, acontecimientos familiares y linajes individuales de clanes lejanos. |
| Guerras | Personas reclutadas, equipo, provisiones, órdenes locales, guerras rivales y campañas mundiales resumidas. | Frentes, formaciones, asedios, logística y combate táctico en países extranjeros. |
| Edificios | Vivienda, producción, cuidados, justicia, conocimiento, empalizadas y accesos. | Portones móviles y catálogo artístico y funcional propio de todas las épocas. |
| Animales | Doce tipos visibles y cazables, con selección geográfica y por fase. | Hábitats precisos, movimiento y conducta elaborados, reproducción, migración y conexión de toda la caza automática con animales individuales. |
| Presentación | Cuatro accesos principales, tres recursos al inicio, opciones progresivas, perfiles resumidos, menú breve, marcha en cuatro direcciones, cultivos a ras del suelo y vista regional al alejar. | Más arte, animación, sonido, música y evaluación con personas que no conozcan el juego. |
| Entrega | Proyecto fuente de Godot con pruebas y migración de guardados. | EXE e instaladores verificados, móvil físico, mando completo y rendimiento en equipos reales. |

La duración es abierta mientras sobreviva el linaje. La simulación detallada conserva límites de región, población, edificios y registros. La existencia del atlas no implica que todos los países tengan ya una simulación local completa.

Desde la 0.14 hay un árbol visual de 23 nodos, siete investigaciones elegidas adicionales y sus materiales, recetas y edificios. La investigación guarda progreso y costes. Lanceros y arqueros se forman con habitantes y equipo existentes. Se incluye configuración Android arm64; su exportación y la distribución a 1,99 € siguen pendientes.

La 0.16 incorpora comarcas a pie, una mochila de viaje separada del almacén y campamentos persistentes. Al cambiar de personaje se vuelve a la ubicación del heredero. Las comarcas no representan todavía países del atlas ni contienen nuevas poblaciones.

La 0.16 prioriza simplificar el inicio. La interfaz tiene selector español/inglés; quedan mensajes narrativos poco frecuentes y textos de guardados antiguos por revisar. La conversación libre requiere un modelo de lenguaje instalado aparte; no hay pesos incluidos ni calidad de un modelo real evaluada. La pesca personal consume una reserva real. El borrado único de ranura 1 responde a una petición concreta del usuario y se consume al primer arranque normal en su equipo.

La 0.18 incorpora grupos de hasta tres personas, carreta y carreta de bueyes con capacidad y consumo reales, combate con agresión diplomática, navegación atrás, guía por capítulos y apariencia modificable. El transporte aún es una abstracción: falta reproducción y control individual del ganado, pasajeros, animales montables y logística de carruajes. El borrado histórico de la 0.18 fue retirado en 0.18.1; esta versión no lo ejecuta.

La 0.19 amplía el diálogo con invitaciones y salida explícita de grupos y petición de encargos. El historial conserva resultados reales y autores; los miembros mantienen el seguimiento tras regresar. Verificación de ejecución de esta entrega pendiente.

La 0.20 corrige el cálculo de las rutas y separa los regalos de las raciones de viaje. Los nuevos desplazamientos se resuelven al retorno; los ya iniciados conservan su duración. No implementa poblados extranjeros visitables ni carreteras físicas. Pruebas de ejecución pendientes.

La 0.21 incorpora visitas físicas a asentamientos extranjeros descubiertos, con censo persistente, planos, movimiento local de residentes, comercio presencial, conversación mediante Ollama y recuperación de partidas. Los perfiles y paseos extranjeros son representaciones deterministas: no equivalen a oficios que producen recursos, familias autónomas ni combate táctico. Las pruebas GDScript de esta entrega no se han ejecutado.
