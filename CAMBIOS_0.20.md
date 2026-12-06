# Terranti Alfa 0.20 · Rutas y diplomacia

Base: Alfa 0.19. Se mantienen Ollama, los acompañantes, las diez épocas, el calendario y la ubicación de guardados.

## Cambios

- Las rutas estratégicas parten del poblado, atraviesan territorios descubiertos y pueden terminar en una frontera desconocida. Se calcula la distancia mínima mediante los enlaces geográficos disponibles; los dos trayectos cuentan para el coste y el tiempo. Las distancias entre centros de áreas son aproximadas y los enlaces marítimos conservan las reglas abstractas previas. No representan carreteras ni navegación física. Los límites de la Guayana Francesa no crean un paso terrestre desde el centro europeo de Francia a América.
- Delegación diplomática: un adulto no detenido ni asignado a otra expedición o grupo personal, elegido por su habilidad diplomática, parte con raciones y un obsequio de diez alimentos separado. Al retornar, si el clan no está en guerra ni conquistado, aumenta la relación según la habilidad del viajero, se entrega el obsequio (hasta la capacidad de reservas) y se registra una memoria. Si muere o la situación cambia, no hay beneficio. El coste no se reembolsa.
- Se rechazan expediciones duplicadas al mismo destino (y clan en campañas y delegaciones), y no se negocia una tregua con una campaña propia todavía en marcha. No se premia dos veces un descubrimiento o una conquista de un territorio ya controlado. Las personas detenidas y miembros de grupos personales no se seleccionan para las expediciones. Si un viajero sucede al gobernante, se retira de la misión. Un viajero sin raciones puede perder salud si tiene hambre extrema.
- El atlas muestra la ruta, duración total, relaciones y reservas de clanes extranjeros, nombre de viajeros, raciones restantes y cinco entradas recientes de la crónica. Se añaden los textos ES/EN de los controles nuevos.
- La madera comerciada sale de las reservas extranjeras, los alimentos de acuerdos entran en su almacén hasta el límite y los tributos descuentan alimentos extranjeros. La producción de madera es resumida, no se simula la tala individual. Los stocks nuevos se inicializan a partir de población si no están en un guardado antiguo.

## Compatibilidad y verificación

No se borra ninguna ranura. La estructura de las misiones nuevas usa el mismo esquema, con un tipo adicional y un campo opcional de madera en los clanes. Los viajes en marcha conservan la duración anterior. No se garantiza que una versión antigua pueda abrir una partida con una delegación creada por la 0.20. Haz copia de tus partidas antes de actualizar.

Se añade `tests/test_alpha20.gd` y se incluye en el verificador de Windows; el de Python detecta automáticamente los tests. Comprobaciones de regresión diseñadas para rutas, descubrimientos, delegaciones, guardados y existencias comerciales. Sin ejecutable de Godot ni servidor Ollama disponibles en este entorno, no se han ejecutado estas pruebas ni renderizado el juego. Los registros REVISION_0.10–0.18 son históricos. El ZIP contiene código fuente, no un ejecutable.
