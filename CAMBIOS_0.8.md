# Alfa 0.8 — Habitantes con voluntad propia

- Nuevo módulo `citizen_mind.gd`: IA de utilidades con seis objetivos personales persistentes, reacción a las necesidades, especialización e inercia de tareas.
- Las metas influyen en la puntuación de tareas; la escasez se calcula en relación con la población del clan. Los habitantes pueden intentar recolectar comida si el almacén está vacío en vez de intentar comer indefinidamente.
- Encuentros voluntarios con compañeros y familiares reales; distancia, afinidad y un límite mensual. Compartir una ración reduce el alimento transportado por quien ayuda. Encuentros sociales mensuales separados, limitados a una pareja por residente.
- Descontento acumulado por hambre, impuestos y decisiones; favores cumplidos e incumplidos afectan a la confianza. Las decisiones graves se recuerdan. Peticiones del consejo a partir de ciudadanos realmente descontentos. El descontento modifica la lealtad y la selección de aspirantes al trono; las reglas de derrocamiento anteriores se mantienen.
- Opiniones contextuales y panel Voces del poblado, ficha de cada ciudadano con sus objetivos y descontento. No es diálogo libre generado por un modelo lingüístico.
- Validación de nuevos campos persistentes y migración de partidas sin ellos, sin cambiar el formato base del guardado ni sobrescribir los recursos gráficos.
- Nueva prueba `tests/test_alpha08.gd`, incluida en ambos verificadores; ampliación del smoke test de interfaz.

No se ha compilado o ejecutado aquí: Godot no está instalado y no hay acceso a la descarga. El comportamiento, equilibrio y rendimiento reales requieren pruebas en Godot. No es una versión final.
