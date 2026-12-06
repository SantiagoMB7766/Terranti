# Alfa 0.13 · Tierras por descubrir

25 de noviembre de 2026

## Pantalla y aprendizaje

La navegación principal pasa de diez botones a seis. Se retiran minimapa e indicaciones permanentes de la vista inicial; Más reúne gestión avanzada. El catálogo muestra primero las construcciones de la fase actual. Se ajustan colores, tipografía y el tamaño de interfaz a los píxeles reales de la ventana, conservando la opción de texto grande.

Se añade un Cuaderno de viaje con nueve temas y enlaces a los paneles correspondientes. Después de las primeras acciones, la guía propone revisar comida, obras, herramientas o requisitos históricos.

Los edificios comparten ahora un anclaje y una selección coherentes. El recorte de visualización ignora la sombra semitransparente que hacía flotar las tiendas. Se ajustan tamaño y detalle de personajes, sombras y nombres, dibujados con escala de texto propia.

## Tiempo y trabajo

El calendario pasa a 168:1: siete días del mundo por hora jugada a 1x. Se añade 24x. El guardado conserva segundos de mes y se migra la fracción anterior sin saltos de edad. Las comprobaciones verifican que distintas particiones de tiempo den el mismo calendario.

El trabajo manual tiene duración, animación, progreso, interrupción y restauración. Su recompensa y coste se aplican una vez al terminar. Hay turnos de seis horas del mundo y beneficio/desgaste de herramientas. El picado manual aporta sílex.

## Tierra y clanes

Se incorpora cartografía de 177 áreas y una simulación estratégica de 528 clanes. Solo el origen empieza descubierto. Hay expediciones con personas y raciones, niebla, acuerdos, comercio, campañas, control territorial y fortificaciones.

Los trabajadores ausentes dejan de producir y combatir en casa. El guardado conserva viajes; una expedición sin participantes vivos se cancela y no descubre un destino. Los clanes lejanos crecen e investigan mediante un modelo resumido. La región activa conserva personajes individuales.

Esta capa no completa el mundo recorrible a pie. El mapa local mantiene 64 × 44 casillas; el atlas permite actuar sobre el exterior. La carga de regiones contiguas y la continuidad de personas y construcciones queda priorizada.

## Conversación y fauna

La ficha de habitante abre conversación escrita, historial y respuestas basadas en su situación. Se reconocen temas sociales; insultos y disculpas tienen consecuencias. Algunas personas se acercan para una pelea limitada por carácter, edad y circunstancias. La confianza no se puede aumentar indefinidamente repitiendo disculpas.

Hay integración opcional con un modelo de Ollama ya instalado, mediante localhost, con espera y tamaño acotados y retorno a la conversación básica. Se prueba el protocolo con un servidor simulado; no se incluyen pesos ni se ha evaluado un modelo real.

Se añaden doce tipos de fauna con reglas regionales y de fase, sprites y caza manual. Es una primera selección por zonas amplias. No hay aún una ecología completa ni IA animal elaborada.

## Defensas, limpieza y errores

Empalizadas y accesos transitables se desbloquean en el Neolítico. Los tramos terminados bloquean las rutas y obligan a recalcularlas.

Se centralizan las comprobaciones numéricas, el catálogo de construcciones y la resolución/anclaje de sprites. Se eliminan una rama de artesanía inalcanzable, rutas de diálogo retiradas y dos menús privados sin llamadas.

Se corrige la asignación de agricultor antes del Neolítico, el orden de reconstrucción de navegación al migrar fauna, los identificadores de expediciones tras JSON, la precisión en el cambio de día y la limpieza de viajeros y conversaciones al morir.

VERIFICACION.md recoge la revisión, incluidos escenarios antiguos, reloj nuevo, migración real desde 0.12, conversación, fabricación y presentación.

La finalización manual y automática de construcciones comparte ahora una sola regla. Se corrige también el obstáculo de navegación que podía quedar al destruir una empalizada.
