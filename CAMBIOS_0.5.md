# Terranti 0.5 — Vida en el valle

## Jugabilidad
- Nueva pestaña Vida: producción manual por proximidad, ayuda a la construcción, visitas familiares y descanso. La acción de trabajo consume energía y tiene enfriamiento mensual individual. En el destierro la remuneración sigue siendo en provisiones.
- Red de afinidades simétrica y persistente, encuentros locales mensuales, memoria de amistades y vínculos visibles. La confianza con el jugador sigue siendo un dato separado. Formación de hogar manual con requisitos y emparejamiento automático conservado para la continuidad dinástica.
- Nacimientos en clanes vecinos con comida, vivienda y pareja, con límite global de población.
- El enemigo puede herir al gobernante; atacar gasta energía. El derrocado ya no lleva la corona visualmente.
- Chispas junto a la hoguera y animación de marcha del jugador con WASD. Se conservan los gráficos de la alfa anterior.

## Estabilidad
- Rechazo de destinos fuera del mapa; si ninguna ruta es válida se cancela la tarea anterior.
- Aparición y restauración de habitantes sobre suelo transitable.
- Validación de vínculos, rutas, identificadores y algunos límites de guardado; recuperación de `.bak2.tmp`.
- Pruebas nuevas integradas con los verificadores existentes.

## Límites
No se ha ejecutado Godot en esta sesión. Las pruebas añadidas están pendientes de ejecución. No se ha exportado un ejecutable, medido FPS ni validado el equilibrio. La IA es local basada en reglas, no un modelo generativo. Los recursos del mapa todavía no se agotan y la evolución histórica permanece en las cuatro edades existentes.
