extends RefCounted

# Conventional periodization, used as a game progression rather than a universal dated chronology.
const SCHEMA=2
const ERAS=["Paleolítico","Mesolítico","Neolítico","Edad del Cobre","Edad del Bronce","Edad del Hierro","Edad Antigua","Edad Media","Edad Moderna","Edad Contemporánea"]
const GROUPS=["Prehistoria","Prehistoria","Prehistoria","Prehistoria · Edad de los Metales","Prehistoria · Edad de los Metales","Prehistoria · Edad de los Metales","Edad Antigua","Edad Media","Edad Moderna","Edad Contemporánea"]
const KNOWLEDGE=[50.0,110.0,240.0,500.0,1050.0,1850.0,3400.0,6000.0,11000.0]
const YEARS=[2,5,12,24,42,65,110,180,300]
const LEGACY_ERAS=[0,3,4,5,6,7,8,9,9,9,9,9,9]
const DESCRIPTIONS=[
	"Un campamento de cazadores y recolectores. La talla de piedra, las pieles y la transmisión oral sostienen al clan.",
	"El agua ofrece nuevas formas de alimento. La pesca ayuda a repartir la presión sobre la fauna del bosque.",
	"La agricultura y la ganadería sostienen una vida más sedentaria. El grano, la arcilla y la cerámica requieren nuevos trabajos.",
	"La comunidad extrae mineral y prepara combustible para trabajar el cobre. Los suministros condicionan la producción.",
	"El cobre y el estaño permiten producir bronce. Una aleación exige coordinar extracción, fundición y fabricación.",
	"La siderurgia requiere mineral y combustible. El hierro permite fabricar herramientas y equipo en la forja.",
	"La escritura, la organización urbana y las obras públicas amplían el poblado. Los servicios y la enseñanza ganan peso.",
	"Los talleres, la agricultura y las instituciones se especializan. La comunidad debe sostener sus defensas y sus servicios.",
	"La imprenta y la investigación amplían la circulación del conocimiento. Las academias conviven con talleres y comercio.",
	"La industria, la electricidad, la medicina y las comunicaciones se investigan como tecnologías de una misma edad histórica."]
const BUILDINGS={
	"loom":{"name":"Casa del telar","era":2,"tech":"weaving","cost":[22,8],"text":"Transforma fibras en telas con un artesano."},
	"dyeworks":{"name":"Taller de tintes","era":3,"tech":"dyeing","cost":[25,10],"text":"Prepara pigmentos y telas teñidas."},
	"archery_range":{"name":"Campo de arquería","era":1,"tech":"bowmaking","cost":[25,8],"text":"Permite equipar guardianes como arqueros con arcos fabricados."},
	"stone_store":{"name":"Almacén de piedra","era":6,"tech":"masonry","cost":[15,30],"text":"Aumenta el almacenamiento y exige mampostería."},
	"wall":{"name":"Empalizada","era":2,"cost":[4,2],"text":"Un tramo de defensa de una casilla. Al terminarlo bloquea el paso; deja accesos y puertas."},
	"gate":{"name":"Acceso de la empalizada","era":2,"cost":[6,3],"text":"Un acceso transitable entre tramos de empalizada."},
	"hunter_lodge":{"name":"Refugio de caza","era":0,"cost":[18,4],"text":"Organiza la caza y mejora su rendimiento sin eliminar el límite de fauna."},
	"toolbench":{"name":"Banco de talla","era":0,"cost":[8,4],"text":"Un tallador fabrica herramientas y puntas con sílex, madera y pieles."},
	"firepost":{"name":"Reserva de agua","era":0,"cost":[22,6],"text":"Ayuda a los vecinos que se acercan a apagar un incendio."},
	"fishing_camp":{"name":"Puesto de pesca","era":1,"cost":[16,3],"text":"Se coloca junto al agua. La pesca reduce las reservas locales de peces."},
	"granary":{"name":"Granero","era":2,"cost":[20,6],"text":"Conserva alimentos y permite preparar raciones a partir del grano."},
	"pottery_kiln":{"name":"Horno de cerámica","era":2,"cost":[18,10],"text":"Transforma arcilla y madera en recipientes. También permite preparar carbón vegetal."},
	"livestock_pen":{"name":"Cercado de ganado","era":2,"cost":[20,4],"text":"Alberga ganado. Los pastores consumen grano y aprovechan animales para obtener alimento y pieles."},
	"infirmary":{"name":"Casa de cuidados","era":2,"cost":[28,12],"text":"Mejora los cuidados que consumen provisiones para atender heridos."},
	"smelter":{"name":"Horno de fundición","era":3,"cost":[26,18],"text":"Trabaja mineral y carbón vegetal para producir cobre, bronce o hierro, según la etapa."},
	"forge":{"name":"Forja","era":4,"cost":[30,20],"text":"Permite fabricar herramientas y equipo con metales preparados."},
	"prison":{"name":"Recinto de custodia","era":6,"cost":[35,25],"text":"La custodia exige investigación, sentencia y plazas disponibles."},
	"school":{"name":"Casa del saber","era":6,"cost":[35,20],"text":"Da un lugar a los maestros y apoya la investigación."},
	"watchhouse":{"name":"Casa de la ronda","era":6,"cost":[30,22],"text":"Mejora la investigación de incidentes y la capacidad de custodia."},
	"workshop":{"name":"Taller","era":7,"cost":[45,28],"text":"Reúne tareas de fabricación y permite formar herramientas con más organización."},
	"laboratory":{"name":"Gabinete científico","era":8,"cost":[65,50],"text":"Apoya a investigadores y maestros. Se amplía con las tecnologías contemporáneas."},
	"power":{"name":"Central de energía","era":9,"tech":"electricity","cost":[60,45],"text":"Los ingenieros mantienen la red con recursos reales. Requiere investigar electricidad."},
	"spaceport":{"name":"Centro espacial","era":9,"tech":"rocketry","cost":[85,65],"text":"Apoya la investigación contemporánea. Requiere tecnología de cohetes."}}
const BASE_BUILDINGS={
	"tent":{"name":"Vivienda","era":0,"cost":[20,4],"text":"Aumenta la capacidad del poblado."},
	"farm":{"name":"Cultivo","era":2,"cost":[15,0],"text":"Produce alimentos y grano con agricultores."},
	"store":{"name":"Almacén","era":0,"cost":[25,8],"text":"Amplía las reservas de la comunidad."},
	"woodcamp":{"name":"Leñadores","era":0,"cost":[16,4],"text":"Mejora la tala cerca del bosque."},
	"quarry":{"name":"Cantera","era":0,"cost":[18,8],"text":"Mejora la extracción cerca de la piedra."},
	"barracks":{"name":"Campo de entrenamiento","era":3,"cost":[30,18],"text":"Mejora el entrenamiento y permite equipar la guardia con material fabricado."},
	"watchtower":{"name":"Torre","era":3,"cost":[30,15],"text":"Refuerza la defensa de habitantes cercanos."},
	"road":{"name":"Camino","era":2,"cost":[1,0],"text":"Permite desplazarse más deprisa."}}

const JOBS={"Recolector":0,"Leñador":0,"Cantero":0,"Constructor":0,"Sabio":0,"Agricultor":2,"Cazador":0,"Vigilante":0,"Bombero":0,"Sanador":0,"Artesano":0,"Pescador":1,"Pastor":2,"Minero":3,"Maestro":6,"Investigador":8,"Ingeniero":9}
const AUTO_TECH=["stoneworking","fishing","agriculture","copperworking","bronze_alloy","ironworking","administration","guilds","scientific_method","industrialization"]
const TECHS={
	"fine_tools":{"name":"Talla especializada","era":0,"cost":15,"stock":{"flint":4,"wood":3},"requires":["stoneworking"],"branch":"Producción","text":"Abre herramientas mejoradas y aumenta la productividad un 10%."},
	"spear_drill":{"name":"Formación de lanceros","era":0,"cost":20,"stock":{"weapons":1,"wood":6},"requires":["fine_tools"],"branch":"Guerra","text":"Permite especializar guardianes como lanceros con mayor alcance cuerpo a cuerpo."},
	"bowmaking":{"name":"Arquería","era":1,"cost":30,"stock":{"wood":8,"hides":2},"requires":["fine_tools","fishing"],"branch":"Guerra","text":"Abre arcos, campo de arquería y guardianes arqueros."},
	"weaving":{"name":"Tejido","era":2,"cost":35,"stock":{"grain":5,"hides":2},"requires":["agriculture"],"branch":"Tejidos","text":"Abre el telar, la recogida de fibras y la fabricación de telas."},
	"dyeing":{"name":"Tintes y colores","era":3,"cost":50,"stock":{"cloth":3,"clay":4},"requires":["weaving","copperworking"],"branch":"Tejidos","text":"Abre pigmentos, telas teñidas y colores del estandarte del clan."},
	"masonry":{"name":"Mampostería","era":6,"cost":140,"stock":{"stone":30,"pottery":4},"requires":["writing"],"branch":"Construcción","text":"Abre almacenes de piedra con mayor capacidad."},
	"logistics":{"name":"Organización de rutas","era":6,"cost":180,"stock":{"wood":20,"cloth":4},"requires":["writing","weaving"],"branch":"Construcción","text":"Reduce un 20% el tiempo de las nuevas expediciones."},
	"stoneworking":{"name":"Talla de piedra","era":0,"cost":0,"requires":[],"text":"Herramientas de sílex y puntas para el clan."},
	"fishing":{"name":"Pesca organizada","era":1,"cost":0,"requires":[],"text":"Pescadores y acceso a los recursos del agua."},
	"agriculture":{"name":"Agricultura y ganadería","era":2,"cost":0,"requires":[],"text":"Cultivos, grano y ganado."},
	"copperworking":{"name":"Trabajo del cobre","era":3,"cost":0,"requires":[],"text":"Extracción y fundición del primer metal de la progresión."},
	"bronze_alloy":{"name":"Aleación de bronce","era":4,"cost":0,"requires":[],"text":"Cobre y estaño trabajados juntos."},
	"ironworking":{"name":"Siderurgia","era":5,"cost":0,"requires":[],"text":"Mineral de hierro y combustible para la forja."},
	"writing":{"name":"Escritura y registros","era":5,"cost":120,"requires":[],"text":"Requisito de la transición jugable a la Edad Antigua."},
	"administration":{"name":"Administración del poblado","era":6,"cost":0,"requires":[],"text":"Servicios y enseñanza en una comunidad más organizada."},
	"guilds":{"name":"Oficios especializados","era":7,"cost":0,"requires":[],"text":"Talleres y transmisión de los oficios."},
	"printing":{"name":"Imprenta","era":8,"cost":400,"requires":["writing"],"text":"Mejora la investigación y los archivos del poblado."},
	"scientific_method":{"name":"Investigación experimental","era":8,"cost":0,"requires":[],"text":"Gabinetes y oficios científicos."},
	"industrialization":{"name":"Industrialización","era":9,"cost":0,"requires":[],"text":"Una rama de avances de la Edad Contemporánea."},
	"electricity":{"name":"Electricidad","era":9,"cost":1800,"requires":["industrialization"],"text":"Abre la central y los ingenieros de la red."},
	"medicine":{"name":"Medicina contemporánea","era":9,"cost":1400,"requires":["scientific_method"],"text":"Mejora la atención sanitaria."},
	"computing":{"name":"Informática","era":9,"cost":2400,"requires":["electricity"],"text":"Mejora el rendimiento de la investigación."},
	"rocketry":{"name":"Cohetes y exploración espacial","era":9,"cost":3200,"requires":["scientific_method","electricity"],"text":"Permite construir un centro espacial, dentro de la Edad Contemporánea."}}
const MATERIALS={"flint":"Sílex","hides":"Pieles","grain":"Grano","clay":"Arcilla","pottery":"Cerámica","copper_ore":"Mineral de cobre","tin_ore":"Mineral de estaño","iron_ore":"Mineral de hierro","charcoal":"Carbón vegetal","copper":"Cobre","bronze":"Bronce","iron":"Hierro","tools":"Herramientas","weapons":"Equipo militar","fiber":"Fibras","cloth":"Tela","pigment":"Pigmento","dyed_cloth":"Tela teñida","bows":"Arcos"}
const RECIPES={
	"refined_tools":{"name":"Herramientas mejoradas","era":0,"tech":"fine_tools","building":"toolbench","seconds":10.0,"inputs":{"flint":2,"wood":1,"hides":1},"outputs":{"tools":2}},
	"bows":{"name":"Arcos de caza y guerra","era":1,"tech":"bowmaking","building":"toolbench","seconds":14.0,"inputs":{"wood":2,"hides":1},"outputs":{"bows":1}},
	"weave":{"name":"Tejer fibras","era":2,"tech":"weaving","building":"loom","seconds":12.0,"inputs":{"fiber":3},"outputs":{"cloth":2}},
	"pigments":{"name":"Preparar pigmentos","era":3,"tech":"dyeing","building":"dyeworks","seconds":10.0,"inputs":{"clay":2,"food":1},"outputs":{"pigment":2}},
	"dye_cloth":{"name":"Teñir telas","era":3,"tech":"dyeing","building":"dyeworks","seconds":12.0,"inputs":{"cloth":2,"pigment":1},"outputs":{"dyed_cloth":2}},
	"flint_tools":{"name":"Herramientas de sílex","era":0,"building":"toolbench","seconds":8.0,"inputs":{"flint":2,"wood":1},"outputs":{"tools":1}},
	"stone_spears":{"name":"Puntas y lanzas","era":0,"building":"toolbench","seconds":12.0,"inputs":{"flint":1,"wood":2,"hides":1},"outputs":{"weapons":1}},
	"pottery":{"name":"Recipientes de cerámica","era":2,"building":"pottery_kiln","seconds":12.0,"inputs":{"clay":3,"wood":2},"outputs":{"pottery":2}},
	"grain_rations":{"name":"Preparar el grano","era":2,"building":"granary","seconds":10.0,"inputs":{"grain":3},"outputs":{"food":5}},
	"tend_herd":{"name":"Cuidar el rebaño","era":2,"role":"Pastor","building":"livestock_pen","seconds":14.0,"inputs":{"grain":1},"outputs":{"food":3,"hides":1}},
	"charcoal":{"name":"Carbón vegetal","era":3,"building":"pottery_kiln","seconds":10.0,"inputs":{"wood":3},"outputs":{"charcoal":2}},
	"copper":{"name":"Fundir cobre","era":3,"building":"smelter","seconds":14.0,"inputs":{"copper_ore":3,"charcoal":1},"outputs":{"copper":2}},
	"copper_tools":{"name":"Herramientas de cobre","era":3,"building":"smelter","seconds":12.0,"inputs":{"copper":1,"wood":1},"outputs":{"tools":2}},
	"bronze":{"name":"Preparar bronce","era":4,"building":"smelter","seconds":16.0,"inputs":{"copper":2,"tin_ore":1,"charcoal":1},"outputs":{"bronze":2}},
	"bronze_tools":{"name":"Herramientas de bronce","era":4,"building":"forge","seconds":14.0,"inputs":{"bronze":1,"wood":1},"outputs":{"tools":3}},
	"bronze_equipment":{"name":"Equipo de bronce","era":4,"building":"forge","seconds":16.0,"inputs":{"bronze":2,"wood":1},"outputs":{"weapons":2}},
	"iron":{"name":"Preparar hierro","era":5,"building":"smelter","seconds":20.0,"inputs":{"iron_ore":3,"charcoal":2},"outputs":{"iron":2}},
	"iron_tools":{"name":"Herramientas de hierro","era":5,"building":"forge","seconds":16.0,"inputs":{"iron":1,"wood":1},"outputs":{"tools":4}},
	"iron_equipment":{"name":"Equipo de hierro","era":5,"building":"forge","seconds":18.0,"inputs":{"iron":2,"wood":1},"outputs":{"weapons":3}}}

static func architecture(era: int) -> int:return 0 if era<6 else (1 if era<9 else 2)
static func era_icon(era: int) -> String:return ["flint","fish","grain","copper","bronze","iron","writing","castle","printing","electricity"][era]

static func building_keys() -> Array:return BASE_BUILDINGS.keys()+BUILDINGS.keys()
static func building(kind: String) -> Dictionary:return BUILDINGS.get(kind,BASE_BUILDINGS.get(kind,{}))

const LEGACY_MATERIALS=["flint","hides","grain","clay","pottery","copper_ore","tin_ore","iron_ore","charcoal","copper","bronze","iron","tools","weapons"]
