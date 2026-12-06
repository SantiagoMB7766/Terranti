# Revisión de Terranti 0.9 → 0.10

25 de noviembre de 2026. Se revisaron los nueve scripts originales del juego, las pruebas, la escena principal, la configuración de exportación y los lanzadores. El archivo recibido se conserva como entrada de esta revisión; los registros de los tests anteriores a los cambios se incluyen en REVISION_0.10/baseline.

## Problemas y cambios

| Área | Hallazgo | Corrección y comprobación |
| --- | --- | --- |
| Consejo | Las consecuencias usaban un mínimo de cero al descontar recursos. Era posible obtener autoridad o formación sin poder pagar todo su coste. | Validación previa sin efectos parciales; botón desactivado, motivo visible y alternativa para aplazar formación. Prueba con cero alimentos. |
| Carga y genealogía | JSON convierte los números en flotantes. Los identificadores en parents/children seguían así, mientras otras identidades se convertían a enteros. Las búsquedas con Array.has podían no encontrar a los familiares. | Normalización de ambas listas al restaurar. Pruebas específicas para búsquedas de padres e hijos tras JSON. |
| Continuidad | La prueba original de tercera generación falló. Una comunidad pequeña puede emparejar a todos los adultos iniciales antes de que el heredero crezca y quedarse sin posibles parejas ajenas al linaje. | Llegadas limitadas, coste de acogida y condiciones de vivienda/reservas; emparejamiento con afinidad y diferencia de edad. Pasa de nuevo el escenario de 36 años. |
| Validación | Algunos campos opcionales se aceptaban sin comprobar el tipo que después esperaba el menú o la simulación. | Se comprueban política, objetivos, apariencia adicional, calendario, ajustes económicos, títulos del consejo, RNG y otros campos antes de modificar la partida abierta. |
| Guardado | El autoguardado rotaba la misma cadena del manual. La interfaz no identificaba claramente qué clan ni qué fecha había en cada ranura. | Cadena automática independiente; metadatos validados, menú de historias y continuación del archivo reciente válido. Se mantienen temporales y dos copias en cada cadena. |
| Recuperación | Guardar la partida actual antes de leer una copia elegida puede rotar esa misma copia y cambiar qué se carga. | La versión elegida se lee en una simulación aparte antes de guardar la partida abierta. |
| Ventanas | Reemplazar una ventana abierta podía sustituir el estado de pausa previo. Los tamaños mínimos estaban fijados para escritorio. | Se conserva la pausa original y se limita el tamaño de los diálogos al espacio. Pruebas desde juego pausado y en marcha. |
| Dispositivos | El HUD, el creador y la navegación dependían del ancho de escritorio. | Reorganización de recursos, navegación en dos filas, formulario apilado y desplazamiento vertical. Comprobación de límites y renderizado en cinco resoluciones. |
| Táctil | El poblado dependía de rueda y botón derecho para cámara/zoom. | Toque, arrastre y pinza con dos dedos, sin convertir el final del arrastre en una orden de caminar. Botones opcionales para las acciones directas. |
| Oficios | Se favorecían trabajos sin considerar el desplazamiento. La obra objetivo era la primera de la lista. | Penalización de distancia, cansancio durante el trabajo, límite de habilidades y elección de obra próxima. |
| Peligro | Un civil valiente podía atacar pese a estar muy herido; la primera amenaza encontrada no tenía por qué ser la más cercana. | Se considera la amenaza más próxima, salud, hambre y energía. Refugios con rutas que eviten acercarse al agresor. |
| Obras | Una obra colocada por error no tenía una salida jugable. | Cancelación confirmada y devolución parcial según progreso; una segunda cancelación no devuelve recursos otra vez. |
| Apariencia | Los árboles se mezclaban con el suelo y se dibujaban siempre detrás de los habitantes. | Se ordenan por profundidad con personajes y edificios. Se reduce la extensión de roca en nuevas regiones y se añaden herramientas y señales de hambre. |
| Prueba antigua | Una comparación exigía igualdad exacta de afinidad después de serializar flotantes sin precisión completa. | Comparación aproximada acorde al formato. Este fallo de prueba no demostraba por sí mismo una pérdida significativa de afinidad. |

## Identidad y presentación

La paleta de bosque, piedra y ámbar se mantiene. La hoguera, los hogares y el cambio de generaciones sirven como hilo del juego. Se eliminó el rótulo técnico «Prioridades de su IA» de los perfiles. No se eliminan los créditos de Godot, DejaVu o Natural Earth.

No se han sustituido todos los recursos artísticos ni se ha encargado una dirección de arte completa. La similitud de género con otros juegos no equivale a su volumen de contenido, pulido o profundidad. La evolución propuesta está en HOJA_DE_RUTA.md.

## Límites de esta revisión

Revisar todos los scripts y superar pruebas no permite asegurar ausencia de errores. La simulación extensa cubre paz, economía, población y recargas en varias semillas; los escenarios militares y políticos se comprueban por separado. No equivale a una campaña manual de cientos de horas.

La adaptación táctil se probó con eventos y renderizado del motor en Linux. No se han generado ni probado paquetes Android/iOS, un EXE de Windows o una distribución de Steam. El mando tiene soporte inicial, sin selección completa del mundo ni colocación con palancas. Faltan música, sonido, más variedad narrativa y sesiones con jugadores externos.
