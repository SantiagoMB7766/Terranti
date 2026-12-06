# Verificación de Terranti 0.18

26 de noviembre de 2026 · Godot 4.7.2 Standard · Linux

893 comprobaciones sin fallos en los registros finales. Incluyen guardado, sucesión, herramientas, agresiones, acompañantes, transporte, navegación, interfaz, calendario y protocolo local simulado. Las ejecuciones gráficas no se cuentan dos veces.

Los casos nuevos verifican la cancelación de herramientas, inicio único de guerra por agresión, daño y justicia sin doble aplicación, acompañantes reales, consumo de comida, regreso sin duplicaciones, sucesión durante un viaje, bajas del grupo, capacidades de 120/160 y compatibilidad del guardado. Se comprueba la vuelta entre paneles y ventanas sin perder la pausa.

La primera pasada tuvo una aserción fallida por el texto de regencia. Tras restaurarlo, los 85 casos de 0.11 pasan. Los registros iniciales y las repeticiones finales están conservados en REVISION_0.18, con sus fuentes indicadas en results.json.

La batería larga incluye doce mundos durante 1.440 meses y 115.200 pasos, y tres mundos durante 1.080 días con guardado diario. No acredita una campaña natural de 2.000 años. La interfaz se comprueba en cinco resoluciones; la presentación en ambos idiomas y en horizontal/vertical. Se renderizan familia, guía de guerra y transporte con OpenGL/Mesa por software.

El paquete se extrae e importa sin caché para verificar su arranque. Para repetir las pruebas:

    python3 verificar.py --long --godot /ruta/a/godot

No hay EXE, APK, iOS ni móvil físico verificados. No se ha evaluado la calidad de un modelo lingüístico real. Ganado y carruajes son una primera abstracción; no simulan todavía cría individual ni pasajeros montados.
