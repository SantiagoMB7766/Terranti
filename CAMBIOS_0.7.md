# Alfa 0.7 — Primeros pasos

- Guía de cuatro acciones reales, no obligatoria, sin premios artificiales. El progreso y la visibilidad se conservan en la partida. Los guardados antiguos sin `guide_flags` se inicializan con cero.
- Resumen del poblado con población, plazas, adultos, guardianes, obras y alertas concretas de hambre, reservas, vivienda y constructores.
- Lista de residentes agrupada por oficio, accesible desde Pueblo y desde la guía.
- Vida busca recursos cercanos y una casilla de acceso transitable, también para piedra (no transitable). Se mantiene el límite de una jornada al mes y el coste de energía. Se prueban hasta 32 candidatos cercanos; no garantiza encontrar todos los recursos accesibles del mapa.
- Ctrl + clic fuerza una orden de marcha; prioridad de selección según profundidad de personaje y edificio; orden de movimiento dentro de la misma casilla admitida.
- Autoguardado exitoso silencioso; mantiene los avisos de error y el guardado manual explícito. No cambia la ubicación de las partidas ni el algoritmo de copias de seguridad.
- Conservados los gráficos de 0.6 y las mecánicas de guerra y sucesión. No se añade una nueva era ni un nuevo motor de guerra en esta entrega.

Prueba de regresión nueva: `tests/test_alpha07.gd`; integrada en el comprobador de Windows. Pendiente de ejecutar en Godot.
