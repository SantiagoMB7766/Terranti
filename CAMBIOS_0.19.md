# Terranti Alfa 0.19 · Personas y expediciones

Base: Alfa 0.18.1. Se mantienen los ajustes de Ollama (contexto 2048, generación 144, seis mensajes y permanencia de diez minutos). No se incluyen modelos ni se modifica el calendario.

## Cambios

- El modelo recibe personalidad legible, objetivo actual del aldeano, salud, familia, compromisos y estado del grupo. Se reduce el tamaño de los recuerdos individuales para limitar la petición.
- Conversación libre con tres nuevas acciones estructuradas: incorporarse al grupo de viaje, abandonarlo y pedir un encargo real. Usan la lógica existente de expedición y favores. Las invitaciones repetidas no alternan accidentalmente el estado. Los favores se cumplen expresamente desde el perfil; la IA no gasta automáticamente las reservas al solicitarlos.
- Los miembros del grupo siguen al jugador también tras volver a casa; las órdenes temporales de acompañamiento son independientes. El descanso, hambre, amenazas y necesidades siguen teniendo prioridad según la puntuación de utilidad. Se comprueba disponibilidad, clan y confianza antes de partir. Una sucesión en casa libera al grupo antiguo.
- Las conversaciones muestran confianza, grupo y encargo, además del resultado real de cada acción. Los resultados se almacenan y vuelven al modelo en los turnos posteriores. Se registran autor y nombre de los mensajes nuevos; los históricos sin autor se atribuyen al personaje de la partida al cargarla (no es posible reconstruir su autor original).
- Se rechazan conversaciones con habitantes ausentes en misiones. Se restaura el estado del formulario cuando una espera se cancela al ocultar el diálogo. Se mantienen el límite de tiempo y la cancelación de la 0.18.1.
- Se añaden casos de prueba para las nuevas acciones, persistencia, regreso, límites y sucesión. El verificador Windows ahora incluye las pruebas 0.15–0.19, antes omitidas de su lista explícita.

## Guardados y pruebas

No se ejecuta ningún borrado de ranuras, ni se cambian las claves principales, ruta de guardado o versión de esquema. Los campos nuevos del historial son opcionales y se validan. Conserva una copia de tus partidas antes de probar una versión alfa.

Se revisaron las rutas modificadas, JSON de traducciones, referencias de archivos y el ZIP. No hay un ejecutable de Godot ni un servidor Ollama disponibles en el entorno de esta entrega: no se han ejecutado las pruebas de GDScript ni la generación real. Los registros de REVISION_0.10–0.18 corresponden a versiones anteriores, no acreditan esta versión. Ejecuta VERIFICAR_TODO.cmd o `python verificar.py --godot RUTA_AL_MOTOR --long` en tu equipo para validar las pruebas. No se afirma que la IA interprete correctamente todas las peticiones en modelos pequeños.
