# Diseño de Terranti 0.18

El objetivo es una historia de personas y civilizaciones, desde la Prehistoria hasta la Edad Contemporánea, con supervivencia del linaje, vida ciudadana, desarrollo y guerras. El jugador elige su primer clan, gobernante, apariencia y origen; el resto nace de la simulación.

El calendario acordado es 8640:1 a velocidad base: un año de partida por hora jugada. Los multiplicadores permiten acelerar. El mes tiene treinta días y el año doce meses. Caminar, fabricar y participar en trabajos conserva tiempos prácticos de interacción.

El mundo tiene dos niveles. El poblado activo usa personas, rutas y construcciones. Los territorios lejanos usan resúmenes de clanes, reservas y acuerdos. La 0.16 conecta el poblado con comarcas exteriores persistentes, sin generar poblaciones alternativas. Los países lejanos aún no se enlazan físicamente. La próxima ampliación debe reconciliar ambos niveles conservando identidades y recursos.

La IA de población y consejos sigue siendo local, con utilidad, necesidades, recuerdos y reglas. La conversación básica reconoce temas concretos y consulta el estado. Un modelo instalado puede redactar respuestas; los efectos se deciden y validan en la simulación. No se promete comprensión libre sin modelo.

Los costes, nombres y fases de las construcciones están en history_catalog.gd. game_clock.gd lleva el calendario; manual_work.gd concentra validación y recompensa del trabajo personal; crafting.gd gestiona materiales y encargos; planet.gd, territorios y expediciones; social_dialogue.gd, conversaciones y reacciones; fauna.gd, la fauna inicial. districts.gd concentra coordenadas, navegación exterior, mochila, campamentos y migración. La simulación del poblado conserva su terreno y navegación; los accesores de vista y de movimiento personal seleccionan la comarca activa. state_checks.gd evita repetir validación numérica. building_art.gd comparte selección de textura y anclaje entre vista, catálogo y colocación.

El objetivo gráfico conserva 2D, formas legibles, bosque, piedra y luz de hoguera. La interfaz debe permitir ver el poblado: acciones habituales delante y gestión extensa bajo demanda. Las imágenes y código de otros juegos no se incluyen por tomarlos como referencia.

Duración abierta no significa contenido ilimitado ya construido. El estado y las pruebas de cada entrega deben distinguir claramente lo implementado, lo simulado de forma resumida y lo pendiente.

La prioridad de la 0.16 es un inicio breve y progresivo. journey.gd concentra las puertas de interfaz; language.gd y data/en.json separan traducción de estado canónico. Los cuatro pasos de marcha dependen del desplazamiento real y conservan orientación al detenerse. El zoom exterior usa pequeñas texturas de terreno conocido sin generar habitantes o guardar áreas por mirarlas.

El modelo local ya no se limita a reescribir respuestas: propone una intención y una acción estructurada. social_dialogue.gd aplica las reglas, y la decisión local de cada habitante consume las órdenes aceptadas sin ignorar hambre o amenazas. El transporte HTTP se comparte y se ha retirado el adaptador de redacción antiguo.
