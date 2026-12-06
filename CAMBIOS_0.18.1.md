# Alfa 0.18.1 — conversación local

Revisión puntual de la Alfa 0.18. No cambia la simulación, las reglas de las acciones propuestas por el modelo, el formato de guardado, los recursos gráficos ni el motor. Se elimina la llamada de borrado inicial de ranura 1: esta revisión no repite aquella petición de la 0.18.

- Contexto configurado de 2048 tokens (antes 4096), máximo de 144 tokens de salida (antes 260), seis mensajes recientes de hasta 300 caracteres (antes 12 de hasta 900). Se incluyen hasta cuatro recuerdos recientes resumidos en longitud; los recuerdos originales y el historial de la partida no se eliminan. La ventana menor puede reducir memoria conversacional.
- Instrucciones más breves, respuesta de una o dos frases, formato JSON y validación de acciones sin cambios. Qwen3 conserva think=false. No hay respuestas prefabricadas cuando hay un modelo seleccionado.
- Mantiene el modelo en memoria de Ollama durante diez minutos desde la última petición, sujeto a la disponibilidad de memoria y configuración del servicio. Ajustes incluye una prueba real de conversación que prepara el modelo con la misma configuración y muestra tiempos de carga, total y velocidad de generación. La prueba no altera la partida.
- Peticiones de conversación de hasta 20 segundos; la prueba inicial admite hasta 60 segundos. Contador de espera, cancelación, restauración del mensaje y errores más concretos. La cancelación cierra la solicitud del juego; Ollama puede tardar en detener el cálculo. Al cerrar el diálogo no se aplica una acción pendiente.
- No se muestra texto parcial sin validar: se conserva la respuesta estructurada antes de ejecutar acciones.

## Comprobaciones

Se actualizaron las pruebas de protocolo local para verificar parámetros, historial, prueba estructurada, cancelación y timeout. En el entorno de esta revisión no están instalados Godot ni Ollama: las pruebas GDScript, el juego y las mediciones de velocidad reales quedan pendientes. Los informes REVISION_0.18 corresponden al código original, no certifican esta revisión. Se comprobó la sintaxis de Python, JSON, diferencias de archivos y la integridad del ZIP.

Ejecutar en el equipo de juego: `python tests/verify_local_model.py --godot "C:\ruta\Godot.exe"` y, desde Ajustes, preparar el modelo y conversar.
