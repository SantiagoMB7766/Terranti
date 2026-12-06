# Terranti alfa 0.4

## Cambios técnicos

- Simulación de movimiento a intervalos de 0,1 s en la interfaz, límite de acumulación de 1 s para evitar una espiral de recuperación tras una pausa del equipo.
- Reutilización de rutas a la misma casilla, memoria de búsqueda de recursos por casilla y tipo, tabla de caminos, índice espacial de personajes y limpieza a frecuencia de combate. Los límites de población y construcciones se mantienen.
- Se conserva la presentación original. Los objetos alejados de cámara no se dibujan en la vista principal; el agua tiene reflejos animados. El minimapa sigue mostrando todo el territorio.
- Guardados JSON de precisión completa, validación de campos adicionales, comprobación por lectura del temporal, rotación de copias y recuperación de guardados interrumpidos. Si falla el guardado, el menú no descarta la partida.

## Cambios jugables

- Economía vecinal con inventarios, obras autónomas y transferencias reales de mercancías; una pequeña cosecha doméstica mensual complementa la producción visible.
- Informe de recursos con balance neto, historial mensual y reasignación opcional de trabajadores con límite de tres meses por cambio. No es una contabilidad detallada de cada transacción.
- Control progresivo de campamentos: dos guardianes atacantes como mínimo, defensores reducidos a uno o menos y moral suficiente. No es aún un sistema completo de asedios tácticos.
- Descanso y comida compartida, con límites por personaje y mes. Los encargos se vinculan a quien los prometió.
- Las copias antiguas se migran al cargar inicializando los sistemas nuevos. Se mantiene el formato de la alfa anterior; la compatibilidad real requiere la prueba del motor.

## Verificación

Se incluyen pruebas nuevas en `tests/test_alpha04.gd`, además de las anteriores. Las comprobaciones estáticas realizadas no ejecutan GDScript. No se entrega un EXE compilado ni se afirma que la alfa esté libre de errores. Véase VERIFICACION.md.
