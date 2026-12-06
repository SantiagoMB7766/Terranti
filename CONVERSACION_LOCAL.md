# Conversación local

1. Instala Ollama desde https://ollama.com/download y ejecútalo.
2. Instala un modelo de lenguaje compatible con tu equipo desde el catálogo oficial de Ollama. El juego no descarga modelos ni requiere una suscripción.
3. Abre Ajustes → Buscar modelos instalados y selecciona el modelo. También puedes escribir su nombre exacto. Dejarlo vacío mantiene el diálogo sencillo.

El servicio se consulta solo en 127.0.0.1:11434. El mismo modelo responde en español o inglés según el idioma del juego. Su calidad y velocidad dependen del modelo y del equipo. Un modelo pequeño no equivale a ChatGPT; no se ha evaluado un modelo real en esta entrega.

La salida usa el formato estructurado oficial de Ollama. Puede proponer una acción del catálogo del juego y una intención social. La simulación valida recursos, edad, oficio, autoridad y disponibilidad. El texto no ejecuta código ni concede objetos. El chat confirma el resultado real debajo de la respuesta.

Referencias de implementación:
- https://docs.ollama.com/capabilities/structured-outputs
- https://docs.ollama.com/api/tags

Móvil: esta conexión no constituye un modelo incluido en Android o iOS. Su distribución y rendimiento siguen pendientes.

Para instrucciones concretas de Windows, consulta INSTALAR_OLLAMA.md. Qwen3 se solicita con think=false para reservar la respuesta para el diálogo estructurado.

En la revisión 0.18.1, Ajustes permite preparar y probar el modelo, ver la velocidad y cancelar la prueba. El chat envía seis mensajes recientes y cuatro recuerdos acotados, sin borrar el historial guardado. La conversación espera hasta 20 s y puede cancelarse. Consulta CAMBIOS_0.18.1.md.

## Alfa 0.19

El modelo recibe personalidad con etiquetas, objetivo personal, pareja, hijos, grupo y encargo actual. Puede proponer `join_party`, `leave_party` o `ask_favor` además de las acciones existentes. Los encargos no descuentan recursos hasta que el jugador los cumple desde el perfil. El historial guarda `outcome`, `actor` y `speaker` como campos opcionales compatibles con partidas anteriores. Los mensajes del personaje anterior etiquetados se conservan en el historial visible, pero no se envían como si fueran del sucesor.
