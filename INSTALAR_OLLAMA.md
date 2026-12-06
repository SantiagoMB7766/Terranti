# Instalar Ollama y conectarlo con Terranti en Windows

1. Descarga el instalador oficial desde https://ollama.com/download/windows e instálalo. Ollama queda ejecutándose en segundo plano.
2. Abre PowerShell o Símbolo del sistema y ejecuta:

       ollama pull qwen3:4b

   El modelo ocupa aproximadamente 2,5 GB, además del programa. Si tu equipo tarda demasiado, puedes probar el modelo más pequeño con `ollama pull qwen3:1.7b` (aproximadamente 1,4 GB). No se han evaluado estos modelos en esta entrega: la velocidad y calidad dependen del equipo.
3. Abre Terranti → Ajustes → Buscar modelos instalados y selecciona `qwen3:4b` o escribe ese nombre exacto. Al detectar modelos, la lista prepara el primero si no había ninguno seleccionado.
4. Habla con un habitante. El modelo redacta la respuesta y propone una acción; el juego confirma qué acción se ha aceptado. La conexión usa 127.0.0.1:11434.

Si el comando no se reconoce, cierra y abre de nuevo la terminal después de instalar. Si no aparecen modelos, comprueba que Ollama está abierto y que `ollama list` muestra el modelo descargado. Terranti solicita respuestas sin razonamiento para Qwen3; no depende de un texto oculto de pensamiento.

No necesitas una API de pago para ejecutar este modelo local. Los pesos no vienen dentro del ZIP y se descargan en tu ordenador. Esta integración no convierte un modelo pequeño en ChatGPT ni acredita funcionamiento en móvil.

Fuentes oficiales consultadas el 26/11/2026:
- https://docs.ollama.com/windows
- https://ollama.com/library/qwen3:4b
- https://ollama.com/library/qwen3
- https://docs.ollama.com/capabilities/thinking

## Alfa 0.18.1: si tarda demasiado

En PowerShell:

    ollama list
    ollama pull qwen3:1.7b

Selecciona `qwen3:1.7b` en Ajustes, pulsa **Preparar y probar modelo** y después conversa. El juego conserva el modelo seleccionado entre sesiones, pero Ollama puede descargarlo de memoria al terminar la retención. Si el primer uso es lento, la preparación muestra qué parte corresponde a la carga y cuántos tokens por segundo genera.

Después de preparar el modelo, ejecuta `ollama ps` en PowerShell para ver la columna PROCESSOR (CPU/GPU). Si todo está en CPU, o es demasiado lento, prueba un modelo pequeño; `qwen3:0.6b` tiene menor calidad y no se garantiza que siga el formato requerido. Si hay una GPU compatible y el modelo no cabe, puede ejecutarse parcialmente en CPU. No se garantiza una latencia concreta sin medir en el equipo.

La conversación admite hasta 20 s y puede cancelarse; la prueba inicial admite 60 s. El juego no sustituye silenciosamente un modelo lento por respuestas de reglas. El modelo puede seguir en RAM o VRAM hasta 10 minutos después de la última petición.

Documentación: https://docs.ollama.com/api/chat y https://docs.ollama.com/faq
