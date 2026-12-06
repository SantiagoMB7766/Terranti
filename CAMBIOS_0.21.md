# Terranti Alfa 0.21 — Viajes y pueblos vivos

Entrega acumulada desde Alfa 0.20. No borra partidas ni cambia su carpeta. Los guardados antiguos sin campos opcionales de visita, censo o conversación siguen previstos por la migración existente. Las partidas con viajes extranjeros no deben volver a abrirse en versiones antiguas.

## Cambios acumulados

- Recuperación de partidas mediante manual/autoguardado, temporales válidos y copias; menú y carga usan la misma selección.
- Caché de rutas mundiales y rutas de acompañantes; correcciones de movimiento, sucesión, ubicación, interacciones y disponibilidad de viajeros.
- Censo extranjero persistente, plano de asentamientos por época, visitantes reales con transporte, provisiones, trayecto de ida y vuelta y comercio con el inventario estratégico.
- Residentes con perfiles deterministas, desplazamiento limitado por las calles y conversación libre mediante Ollama, con memoria individual limitada y separación por protagonista. El diálogo extranjero no ejecuta acciones ni sustituye las reservas del atlas.
- Interfaz y guía ampliadas en español e inglés. El código y las pruebas añadidas durante las seis tandas se incluyen en esta entrega.

## Verificación y límites

Consultar DESARROLLO_EN_CURSO.md para las seis tandas. Se han añadido tests alpha21–alpha26, sin ejecución en Godot en este entorno. Se verifican estáticamente referencias y JSON, diferencias Git y archivo ZIP. No hay verificación de ejecución, rendimiento real, calidad de modelos Ollama ni exportación para Windows/Android de esta entrega. Los oficios extranjeros son perfiles, todavía no producción individual; no hay familias extranjeras autónomas ni combate táctico en sus poblados.

Extraer en carpeta nueva y abrir project.godot. Conservar una copia de partidas antes de actualizar.
