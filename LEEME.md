# Terranti · Tierras por descubrir

Alfa 0.21 · 2 de diciembre de 2026 · Godot 4.7.2 Standard

La Alfa 0.21 reúne los cambios acumulados desde la 0.20: viajes personales, asentamientos extranjeros visitables, censo persistente, comercio presencial, conversación local y recuperación de partidas. Consulta CAMBIOS_0.21.md. Las pruebas nuevas de Godot quedan pendientes de ejecución.

La Alfa 0.20 corrige las rutas mundiales, añade delegaciones diplomáticas, reservas de madera extranjeras y una crónica de viajes en el atlas. Consulta CAMBIOS_0.20.md. No se modifica la duración del año ni se recalculan viajes ya en marcha.

La Alfa 0.19 conecta la conversación local con expediciones y encargos, conserva los resultados reales de las acciones y corrige el seguimiento de grupos. Mantiene las mejoras de espera de la 0.18.1. Consulta CAMBIOS_0.19.md. No se borra ninguna ranura.

La entrega 0.18 corrigió herramientas que quedaban visibles al cancelar, permite agresiones con consecuencias, añade acompañantes y transporte, navegación con flecha atrás y una guía por apartados.

## Abrir

Extrae el ZIP en una carpeta nueva. Importa project.godot con Godot 4.7.2 Standard y pulsa F5 después de importar los recursos. En Windows puedes utilizar JUGAR_TERRANTI.cmd y seleccionar el ejecutable del motor.

Es el proyecto fuente. No contiene un EXE independiente ni instaladores móviles. La configuración de exportación a Windows está incluida; requiere las plantillas del motor y pruebas en ese sistema.

## Empieza por aquí

1. Camina con WASD, flechas, mando o clic.
2. Selecciona a un habitante y habla con él.
3. Abre Vida para recoger comida, cortar madera, extraer piedra, pescar o acercarte a un animal para cazar. Empiezas con una pieza de equipo de caza.
4. Ordena una vivienda desde Construir y deja que un constructor termine la obra.

La guía muestra un paso cada vez. Al completar los primeros pasos aparecen desarrollo y exploración. Ejército y servicios llegan con fases posteriores. Más concentra las opciones secundarias. Los perfiles muestran un resumen con un botón para abrir sus detalles. Ajustes permite mostrar todas las opciones si prefieres gestionar todo desde el principio.

La rueda y los botones de zoom permiten una vista cercana más amplia. Al alejarte aparece una vista de comarcas conocidas y niebla sobre las que aún no has visitado; no se generan habitantes o regiones al mirar el mapa.

En el título y en Ajustes puedes elegir Español o English. La selección se guarda aparte de la partida. Las claves internas de oficios y recursos se mantienen para conservar los guardados. Los nombres propios y los textos históricos ya guardados pueden conservar su idioma original.

## Cultivos y planificación

Los campos ocupan 3 × 2 casillas de suelo despejado. La previsualización usa esa misma superficie y rechaza roca, agua, árboles y superposición con caminos u obras. Los campos de guardados antiguos se conservan. Se dibujan bajo las personas, sin sombra de edificio ni árboles atravesándolos.

El agua a unas tres casillas mejora la producción un 20 %. Un granero terminado del mismo clan a siete casillas añade un 15 %. Varios graneros no acumulan el bono. La ficha del campo muestra sus condiciones. Solo un agricultor trabajando junto a un cultivo terminado obtiene el bono, tanto para alimento como para grano.

La apariencia cambia con las estaciones: brotes, vegetación, tonos de cosecha y rastrojo. Son estados visuales estacionales; la producción sigue siendo continua, no una simulación de cada planta.

Esta entrega conserva todas las ranuras. Historias mantiene el borrado manual con confirmación.

## Un calendario lento

A 1×, una hora jugada equivale exactamente a un año de partida. El calendario mantiene doce meses de treinta días: un mes dura cinco minutos reales y un día diez segundos. Así, 2.000 años requieren 2.000 horas de reloj sin pausas a 1×.

| Velocidad | Tiempo real por año |
| --- | --- |
| 0,5× | 2 horas |
| 1× | 1 hora |
| 2× | 30 minutos |
| 4× | 15 minutos |
| 8× | 7 minutos y 30 segundos |

Los menús de lectura pausan el reloj. Los guardados de la 0.13 conservan su fracción del mes y los días restantes de las expediciones, adaptados una sola vez al ritmo nuevo.

Las acciones físicas siguen siendo manejables: caminar o fabricar no obliga a esperar el equivalente real de una jornada entera. Recolectar, talar o picar manualmente requiere mantenerte junto al recurso durante 4, 6 u 8 segundos. El progreso aparece sobre la barra inferior. Moverte lo interrumpe. Hay un turno de trabajo manual cada seis horas del mundo; descansar en la hoguera permite recuperar energía.

Los mínimos de años para cambiar de fase se conservan. Con el ritmo nuevo, una campaña de muchas generaciones es muy larga; utiliza los multiplicadores si quieres acelerar. Todavía falta equilibrar el recorrido histórico completo con este calendario.

## El mundo de la 0.16

Mundo abre una cartografía de la Tierra con 177 áreas de Natural Earth a escala 1:110 millones. Hay tres clanes generados en cada una de las 176 áreas pobladas: 528 en total. La Antártida no tiene clanes. Esta escala no incluye todos los microestados ni equivale a una lista completa de países soberanos. Los nombres y límites actuales sirven para orientarse; no representan países políticos existentes en la Prehistoria.

Solo conoces el territorio inicial. Los otros quedan bajo niebla. Puedes enviar un adulto a explorar una frontera conocida. Necesita comida, madera y raciones calculadas según la duración. Durante el viaje no trabaja ni defiende en casa. La expedición y sus participantes se conservan al guardar; si todos mueren, no descubre nada.

Los clanes lejanos evolucionan con una simulación resumida de población, alimentos, madera, conocimiento y conflictos. Las expediciones nuevas calculan la ruta desde el poblado mediante regiones descubiertas, con distancias aproximadas y viaje de ida y vuelta. Las delegaciones eligen un adulto disponible con habilidad diplomática; llevan un obsequio reservado y pueden mejorar relaciones al regresar. El atlas muestra reservas y expediciones pendientes. Los vecinos del poblado activo conservan la simulación detallada de personas. Descubrir una región permite tratar con sus clanes: comercio, alianzas, treguas o campañas. Los acuerdos comerciales intercambian recursos existentes. Una campaña envía tres guardianes reales y compara su preparación con la población y fortificaciones rivales; puede retirarse con heridas y bajas. Un territorio controlado puede aportar alimento y recibir fortificaciones.

Desde la 0.15 puedes recorrer los alrededores del poblado por comarcas de 64 × 44 casillas. Cada cruce carga la comarca vecina, sin crear un nuevo personaje ni reiniciar el poblado. Se conservan hasta 63 comarcas exteriores además del origen; la navegación mantiene en memoria solo la malla activa. El relieve, los animales cazados y los campamentos se guardan. Los habitantes que no viajan permanecen en el poblado y siguen produciendo, construyendo, investigando y viviendo con el mismo calendario.

Esto no convierte todavía el atlas en un planeta continuo a pie: las comarcas son alrededores generados del territorio inicial, sin escala cartográfica exacta ni poblados extranjeros. Las fronteras internacionales, los 528 clanes lejanos y sus campañas siguen en la capa estratégica. La integración de sus poblados detallados es el siguiente paso.

Las rutas marítimas son una primera abstracción por alcance y fase. Faltan barcos reales, rutas sobre el relieve, provisiones por tramos y distancias entre costas.

## Conversación escrita

La conversación sencilla funciona sin instalar nada, con temas y reglas. Ya no corta las preguntas fuera de tema con una lista de asuntos permitidos. Su etiqueta indica sus límites.

Para conversación libre, instala y ejecuta Ollama con un modelo de lenguaje y abre Ajustes → Buscar modelos instalados. Selecciona uno o escribe su nombre. Solo se consulta el servicio de este equipo, en 127.0.0.1:11434. No se incluyen pesos ni se descargan automáticamente modelos. CONVERSACION_LOCAL.md explica la preparación.

El modelo recibe carácter, necesidades, relación, oficio, época, recuerdos e historial. Puede hablar libremente y proponer acompañarte, dejar de acompañarte, descansar, cambiar de oficio o compartir una ración. El juego comprueba cada propuesta: no crea recursos, no ignora edad, autoridad, prisiones o campañas. Las necesidades y peligros pueden interrumpir una petición. Un insulto interpretado por el modelo puede provocar las consecuencias sociales existentes.

La respuesta propone una acción; el estado debajo del chat confirma qué ha ocurrido o por qué se rechazó. Una respuesta inválida no ejecuta acciones. Cerrar la conversación o cambiar de partida descarta las respuestas pendientes.

La integración se ha comprobado con un servidor simulado y escenarios de acciones reales. No hay un modelo instalado en este entorno; no se ha evaluado la calidad ni el rendimiento de un modelo real, ni se promete una conversación comparable a ChatGPT. Esta integración todavía no resuelve distribuir un modelo en móvil.

## Construcciones, herramientas y fauna

Se conservan las diez fases: Paleolítico, Mesolítico, Neolítico, Cobre, Bronce, Hierro, Edad Antigua, Edad Media, Edad Moderna y Edad Contemporánea. Las tres fases de los metales pertenecen a la Edad de los Metales. Industria, electricidad, medicina, informática y cohetes son desarrollos de la Contemporánea. CRITERIO_HISTORICO.md explica la simplificación.

Siguen disponibles diecinueve materiales y diecinueve recetas. Se reservan entradas al comenzar, se trabaja junto al edificio y se entrega al terminar. Los encargos se guardan; cancelarlos devuelve una parte sin duplicaciones. Las herramientas ayudan al trabajo manual y se desgastan. Picar piedra manualmente aporta también sílex; extraer cobre, estaño o hierro corresponde al minero y la etapa adecuada.

La 0.13 añade empalizadas y accesos desde el Neolítico. Un tramo terminado bloquea rutas; el acceso permite pasar. Deja entradas antes de cerrar un recinto. No hay aún portones que se abran y cierren, ingeniería de asedio completa ni murallas de todas las edades.

Hay doce tipos de fauna visibles y cazables, seleccionados con reglas geográficas y de fase. Incluyen ciervos, jabalíes, lobos, renos, mamuts, gacelas, cocodrilos del Nilo, elefantes, bisontes, guanacos, canguros y aves. Madrid no recibe cocodrilos; el cocodrilo del Nilo se limita a una franja fluvial africana y no al bajo Nilo contemporáneo. Los canguros se restringen a Australia. Los mamuts aparecen en primeras fases septentrionales.

Es un catálogo inicial por zonas amplias. No es un ecosistema exacto por país: faltan hábitats más precisos, migraciones, reproducción y comportamiento animal. La caza manual elimina un animal existente y consume equipo y energía. Los cazadores automáticos siguen usando la reserva abstracta de fauna.

## Familia, servicios y guerra local

Al morir, continúa un hijo vivo de cualquier género; primero el designado y después el mayor. Un hijo menor sigue bajo regencia y no combate. Sin hijos vivos termina el linaje. Abdicar exige un hijo adulto. Puedes entregar o perder el poder y continuar como ciudadano, trabajando y reuniendo apoyos.

Se conservan cuidados, incendios, ronda, denuncias y custodia, con desplazamiento, insumos y requisitos. Los vecinos pueden guerrear entre sí sin arrastrarte automáticamente. Reclutar aparta productores y equipar soldados consume material fabricado. La simulación mundial todavía no desarrolla familias individuales para cada clan lejano.

## Guardar y continuar

Los archivos siguen en la carpeta GenesisLinajes de usuario, normalmente dentro de AppData/Roaming en Windows. Autoguardado y guardado manual usan cadenas separadas, con dos copias anteriores y recuperación de temporales válidos.

Se migra la 0.12 conservando habitantes, edificios, materiales, etapa y encargos. La fracción del mes se traslada al calendario nuevo sin envejecer de golpe a las personas. No se reinicia tu progreso para imponer el ritmo nuevo. Las versiones anteriores no entienden estos datos: continúa con la más reciente y conserva una copia antes de alternar versiones.

## Comprobar y conocer el alcance

Con Python 3 y Godot:

    python3 verificar.py --long --godot /ruta/a/godot

En Windows está VERIFICAR_TODO.cmd. VERIFICACION.md y REVISION_0.16 recogen resultados y condiciones. Se revisa la interfaz en cinco resoluciones; el móvil físico, Windows, mandos reales y un ejecutable exportado siguen pendientes de validación.

ESTADO_DEL_JUEGO.md separa lo implementado de lo pendiente. HOJA_DE_RUTA.md prioriza la conexión física de las regiones y ampliar contenido por edad. No se ha completado una campaña natural desde la Prehistoria a la Contemporánea.

## Árbol de investigación

Se abre desde Más → Árbol de investigación o Desarrollo histórico. Sus 23 nodos muestran conexiones y estado. Arrastra con ratón o dedo y pulsa un nodo para consultar requisitos, recursos y efecto. El árbol incluye tanto avances automáticos de fase como investigaciones elegidas por el jugador.

Las investigaciones elegidas reservan conocimiento y materiales al comenzar y avanzan con un adulto del consejo o un investigador disponible, alimentado y con energía. Hay un proyecto por clan. El progreso se guarda; cancelar devuelve la parte no utilizada una sola vez.

Las siete investigaciones nuevas abren talla especializada, formación de lanceros, arquería, tejido, tintes, mampostería y organización de rutas. Añaden casa del telar, taller de tintes, campo de arquería y almacén de piedra. Las fibras, telas, pigmentos, telas teñidas y arcos se fabrican en el poblado. Dos telas teñidas permiten cambiar el color del estandarte desde el árbol.

Un guardián disponible puede formarse como lancero o arquero desde su ficha, tras investigar y aportar equipo y comida. Los arqueros necesitan un campo de arquería y arcos, tienen alcance mayor y no disparan a través de una empalizada. Los lanceros tienen mayor alcance cuerpo a cuerpo. Los clanes vecinos pagan sus propias investigaciones y especializaciones.

## PC, móvil y precio previsto

Se mantiene la base común con controles táctiles y de PC, se conserva la orientación automática y el preset Android arm64 junto al de Windows. No se entrega un APK, AAB o EXE verificado. PLAN_DE_PUBLICACION.md recoge el objetivo de PC y móvil a 1,99 €, con las exportaciones y pruebas reales todavía pendientes.

## Viajar por las comarcas

- Abre Comarcas desde Mundo, Más, un borde del mapa o la tecla C. Elegir una dirección programa una caminata real; WASD y mando también cruzan cuando sales por un borde transitable. Moverte manualmente cancela la ruta programada.
- Salir prepara 16 alimentos y hasta una herramienta y una pieza de equipo existentes. Un ciudadano usa sus provisiones personales. No hay nuevas cargas al pasar de una comarca exterior a otra.
- La mochila admite 80 unidades. Recolectar, cortar, picar y cazar guardan el resultado allí. La caza consume el equipo que llevas. Se entrega al volver al origen; las herramientas y equipo sobrantes también regresan.
- Se consume una ración por día. Puedes recolectar alimento fuera. Seis maderas recogidas permiten acampar; descansar cerca consume una ración y respeta el turno de descanso. El campamento no desaparece al abandonar la zona. Un viajero exhausto puede emprender el regreso.
- Guarda donde estés: se conservan comarca, mochila, fauna, campamento y trabajo manual en curso. Al morir o abdicar continúa el heredero real en casa; no se duplica la mochila de la expedición terminada. Morir sin hijos vivos sigue terminando el linaje.
- Los contactos físicos con habitantes y las obras del poblado requieren regresar. Las comarcas admiten campamentos; aún no permiten fundar asentamientos completos ni trasladar trabajadores.

## Grupo, transporte y combate de la 0.18

En el perfil de un adulto de tu clan, Unirse o dejar el grupo permite elegir hasta tres acompañantes. Espera a que lleguen a cinco casillas antes de cruzar el borde. Fuera del poblado caminan contigo y consumen una ración por persona y día; no trabajan simultáneamente en casa. La salida reserva 16 alimentos de base y ocho más por acompañante.

En Comarcas puedes preparar una carreta por 20 maderas y dos herramientas desde la Edad del Cobre, con un banco de talla terminado. Da 120 de capacidad. Con un cercado de ganado terminado puedes preparar una carreta de bueyes por 30 maderas, dos herramientas y ocho de grano: capacidad 160, ocho raciones adicionales al salir y una ración diaria para el animal. Es una primera abstracción del transporte; no incluye reproducción individual, pasajeros sentados ni rutas comerciales de carruajes.

Espacio golpea al adulto más cercano, dando prioridad a enemigos al alcance. El botón Golpear de un perfil elige una persona concreta. El alcance es de 2,2 casillas y gasta energía. Si gobiernas, atacar a otro clan inicia una guerra incluso sin tropas preparadas; esto tiene coste político y no moviliza mágicamente soldados. Una campaña organizada sigue requiriendo guardianes y provisiones. Agredir a tu clan puede generar un expediente. Los menores y personas en custodia no pueden combatir.

La guía se abre por capítulos desde Menú → Controles y ayuda. Incluye las rutas de guerra y paz, sucesión, materiales, grupo y transporte. La flecha vuelve al panel o ventana anterior; la cruz cierra. En Vida puedes cambiar el peinado, pelo, ropa y detalles del personaje controlado. Hay pelo ondulado, cicatriz y pecas adicionales; no se editan nombres o identidades de otros familiares.

## Borrado histórico de ranura 1 (solo 0.18)

La 0.18 ejecutaba un borrado único solicitado por el usuario. Desde la 0.18.1 ese borrado automático está retirado. Las pruebas utilizan carpetas aisladas.
