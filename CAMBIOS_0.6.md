# Alfa 0.6 — Rediseño de experiencia

La captura de la 0.5 mostraba controles estrechos, alturas desproporcionadas y un mundo que ocupaba menos espacio del necesario. La estructura del juego se sustituye por un mundo a pantalla completa con barras ancladas y panel contextual ocultable. Los botones de las barras tienen mínimos horizontales y no usan ajuste de texto; el texto largo de los paneles sí puede ajustarse.

- HUD con cuatro reservas e iconos pixel art originales, retrato y controles de tiempo.
- Catálogo visual de ocho obras, coste, estado disponible/no disponible y vista previa sobre el terreno.
- Selección de personajes por su silueta dibujada, de edificios por área visible y de bosques/yacimientos por casilla.
- Movimiento por clic con AStarGrid2D; WASD cancela el movimiento automático. Las órdenes de conversación y trabajo se completan si se alcanza la proximidad requerida. No se eliminan los límites de la simulación.
- Cámara con zoom anclado al cursor, arrastre, seguimiento y desplazamiento del foco cuando se abre un panel. Límites del mapa y minimapa trasladado.
- Terreno precalculado a resolución nativa, ruido de color de baja frecuencia, vegetación, siete variantes de árboles y rocas, ribera y detalles originales. Se conservan los personajes, construcciones y título de las versiones anteriores.
- Menú principal con columna de contraste y botón de fundación fijo en el creador; diálogos desplazables; avisos visibles sobre el mapa.
- Conservación del formato y código de guardado 0.5, sin cambio de carpeta ni de las reglas económicas, militares o familiares.
- 60 FPS como límite normal y modo ahorro 30 FPS. No se ha medido el rendimiento real.

No se incorpora todavía un motor de combate nuevo ni se prometen gráficos finales. Esta entrega se centra en controles, interfaz y legibilidad.
