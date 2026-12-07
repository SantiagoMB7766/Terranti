extends RefCounted
const Civ=preload("res://scripts/civilization.gd")
const Craft=preload("res://scripts/crafting.gd")
const Journey=preload("res://scripts/journey.gd")
# Learning steps are independent of feature unlocks. A bit is recorded only
# when the relevant screen is opened; old saves have zero completed lessons.
const LESSONS=[
	["Economía",0,"Organiza los oficios","Revisa quién produce comida, madera y piedra."],
	["Taller",0,"Fabrica herramientas","Consulta las recetas y los materiales del tallador."],
	["Civilización",0,"Avanza de época","Consulta los requisitos de la siguiente etapa."],
	["Investigación",0,"Descubre tecnologías","Selecciona una tecnología y comprueba su coste."],
	["Familia",0,"Conoce tu linaje","Comprueba tus hijos y quién heredará el clan."],
	["Mundo",0,"Descubre el mundo","Elige una región vecina y revisa cómo llegar."],
	["Comarcas",0,"Explora a pie","Consulta las salidas y prepara provisiones."],
	["Vecinos",1,"Trata con otros clanes","Consulta relaciones, acuerdos y treguas."],
	["Ejército",1,"Prepara tu defensa","Organiza los guardianes y sus provisiones."],
	["Servicios",1,"Cuida del poblado","Organiza la salud, la vigilancia y la justicia."]]
const LESSON_MASK=1023

static func mark(sim,tab: String):
	for i in range(LESSONS.size()):
		if LESSONS[i][0]==tab and int(sim.s.era)>=int(LESSONS[i][1]) and Journey.available(sim,tab):
			sim.s.guide_lessons=int(sim.s.get("guide_lessons",0)) | (1<<i)
			return

static func lesson(sim) -> Dictionary:
	var seen=int(sim.s.get("guide_lessons",0))
	for i in range(LESSONS.size()):
		var entry=LESSONS[i]
		if (seen & (1<<i))==0 and int(sim.s.era)>=int(entry[1]) and Journey.available(sim,str(entry[0])):
			return {"title":entry[2],"text":entry[3],"tab":entry[0]}
	return {}

const TOPICS=[
	["Guerra y combate","Espacio golpea a una persona adulta cercana. En su ficha puedes elegir a quién golpear. Si gobiernas, agredir a otro clan inicia una guerra sin preparar tus tropas. Para una campaña organizada: Más → Guardia y campañas, recluta al menos dos guardianes y prepara 15 alimentos. Retirada llama a tus soldados; negocia la paz desde Vecinos. Atacar a los tuyos reduce la legitimidad y puede generar una denuncia.","Ejército"],
	["Compañeros y transporte","En la ficha de un adulto de tu clan, usa Unirse o dejar el grupo. Puedes llevar tres personas: espera a que lleguen antes de cruzar. Cada una consume una ración por día y deja de trabajar en casa. En Comarcas puedes preparar una carreta desde la Edad del Cobre con un taller; un cercado de ganado permite usar un buey y aumentar la capacidad.","Comarcas"],
	["Menús y flecha atrás","La flecha ← vuelve al apartado anterior. La × cierra el panel o la ventana. Vida reúne trabajo y apariencia; Pueblo reúne habitantes y edificios; Construir permite ordenar obras; Más abre desarrollo, familia, exploración y gestión según avances.","Pueblo"],

	["Tu papel","Controlas a una persona. El resto trabaja por sus necesidades y oficios. Pulsa suelo para caminar, una persona para conocerla o un edificio para entender su función. La barra inferior reúne las acciones principales; Más abre el resto.","Pueblo"],
	["Comida y trabajo","Mantén recolectores, leñadores y canteros antes de ampliar servicios. Comida sostiene a las familias. Pulsa árboles o rocas para trabajar cerca de ellos. Un turno manual dura seis horas del mundo y gasta energía. Descansa en la hoguera.","Economía"],
	["Herramientas y materiales","El tallador trabaja en el banco de talla con sílex y madera. Herramientas mejoran la producción; equipo sirve para cazar o armar soldados. Taller muestra entradas, salidas y encargos. Elegir una prioridad no fabrica inmediatamente.","Taller"],
	["Construir","Escoge una obra disponible y pulsa una ubicación verde. El coste se paga al ordenar; un constructor debe ir a terminarla. Un edificio bloqueado explica su requisito. Esc cancela la colocación. Cancelar una obra devuelve parte de sus materiales.","Construir"],
	["Desarrollo histórico","Desarrollo muestra años, conocimiento acumulado y producción exigidos para la siguiente fase. Agricultura llega en el Neolítico; la metalurgia enlaza mineral, carbón, fundición y forja. La investigación usa conocimiento disponible y conserva lo invertido para calcular el progreso.","Civilización"],
	["Mundo y exploración","El poblado es la vista local de tu territorio. Mundo abre la Tierra, con niebla sobre regiones desconocidas. Selecciona una frontera y envía un adulto a explorar. No trabajará en casa durante el viaje. Los clanes lejanos se simulan de forma resumida; descubiertos, permiten acuerdos y campañas.","Mundo"],
	["Comarcas y mochila","Abre Mundo → Explorar a pie o pulsa C. Elige una salida: tu personaje caminará hasta el borde y cruzará a una comarca. La mochila se prepara con provisiones para el grupo; cada viajero consume una ración por día. Lo recogido permanece en tu mochila hasta volver. Seis maderas permiten acampar; descansar junto al campamento consume una ración. El poblado continúa trabajando. En el atlas puedes visitar personalmente un clan extranjero descubierto.","Comarcas"],
	["Viajes personales","Abre Mundo, selecciona un territorio descubierto y pulsa Viajar personalmente. Prepara raciones para la ida y la vuelta. Al llegar, camina, selecciona habitantes y cambia alimentos por madera. Pulsa C para regresar. El viaje continúa cuando el tiempo avanza.","Mundo"],
	["Personas e historia","Selecciona a alguien y pulsa Escribir. Puedes preguntar por trabajo, familia o preocupaciones. Un insulto empeora la confianza y algunas personas reaccionan físicamente al acercarse. La IA integrada responde sin descargas; Ollama es opcional desde Ajustes.","Habitantes"],
	["Linaje y guerras","Al morir continúa un hijo vivo, incluso menor bajo regencia. Sin hijos vivos termina la partida. Puedes perder el poder y seguir como ciudadano. Reclutar aparta productores: antes de una guerra prepara equipo, alimento y una defensa.","Familia"],
	["Tiempo y guardado","A 1×, una hora jugada equivale a un año del mundo. Los multiplicadores aceleran ese ritmo. Los menús de lectura pausan el tiempo. El autoguardado y la ranura manual tienen copias anteriores; Ajustes y Guardados se abren desde Menú.","Historia"],
	["Conversaciones e IA","No necesitas instalar nada para hablar. Selecciona un habitante, pulsa Escribir y prueba: ¿Cómo estás?, Sígueme o ¿Puedo ayudarte? La IA integrada usa la personalidad y las reservas reales. Si quieres lenguaje más libre, instala Ollama, descarga un modelo pequeño, activa Usar Ollama en Ajustes y pulsa Preparar y probar modelo. Si falla, el juego responde sin Ollama.","Ajustes"],
	["Agricultura y ganado","Desde el Neolítico puedes cultivar una parcela terminada. Los campos cerca del agua y de un granero producen más. Construye un cercado, incorpora animales desde su ficha o compra una reposición con grano y alimentos. Alimenta al rebaño y conserva dos reproductores.","Taller"],
	["Comercio y campañas lejanas","Descubre un clan desde el atlas. Un acuerdo de comercio intercambia alimentos y madera diariamente; puedes ajustar o pausar su cuota. Para viajar lleva provisiones de ida, estancia y vuelta. Antes de una campaña consulta fuerza, coste, duración y participantes.","Mundo"]]

static func next(sim) -> Dictionary:
	if sim.Districts.Visit.active(sim):
		if not sim.Districts.Visit.arrived(sim):return {"title":"Viaje personal","text":"Deja avanzar el tiempo para completar el trayecto.","tab":"Comarcas"}
		return {"title":"Asentamiento extranjero","text":"Acércate a sus habitantes para comerciar. Reserva raciones y pulsa C para regresar.","tab":"Comarcas"}
	if sim.Districts.outside(sim):
		if sim.s.districts.bag.food<3:return {"title":"Vigila las provisiones","text":"Te quedan pocas raciones. Recolecta alimento o sigue las comarcas visitadas hasta el poblado.","tab":"Comarcas"}
		return {"title":"Caminos del territorio","text":"Los materiales van a tu mochila. Cruza los bordes y vuelve para entregarlos; puedes levantar un campamento.","tab":"Comarcas"}
	var report=sim.settlement_report()
	if report.hungry>0 or sim.s.resources.food<report.residents*2:return {"title":"Asegura la comida","text":"Conserva recolectores. Revisa quién produce y quién tiene hambre.","tab":"Economía"}
	if report.works>0:return {"title":"Termina las obras","text":"%d obras pendientes. Necesitas un constructor disponible." % report.works,"tab":"Habitantes"}
	var learning=lesson(sim)
	if not learning.is_empty():return learning
	if Craft.amount(sim,int(sim.s.house),"tools")<2:return {"title":"Prepara herramientas","text":"El tallador necesita 2 sílex y 1 madera junto al banco de talla.","tab":"Taller"}
	for gate in Civ.transition_requirements(sim,int(sim.s.house)):
		if not gate.done:return {"title":"Para la siguiente fase","text":str(gate.text)+". Consulta el requisito y organiza su producción.","tab":"Civilización"}
	return {"title":"Tu siguiente paso","text":"Revisa los requisitos de la siguiente fase o descubre una región vecina.","tab":"Civilización"}
