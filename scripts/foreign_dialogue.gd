extends RefCounted
# Conversations belong to the census, not to the home-agent ID namespace.
const Checks=preload("res://scripts/state_checks.gd")
const MAX_THREADS=24
const MAX_TURNS=8
const MAX_TEXT=300
const TRAITS=["prudente","curioso","reservado","amable","ambicioso","paciente"]
const ROLES=["Recolector","Leñador","Cazador","Constructor","Pescador"]

static func valid(threads,people: Dictionary) -> bool:
	if not threads is Dictionary or threads.size()>MAX_THREADS:return false
	for key in threads:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not people.has(int(key)):return false
		var turns=threads[key]
		if not turns is Array or turns.is_empty() or turns.size()>MAX_TURNS or turns.size()%2!=0:return false
		for i in range(turns.size()):
			var turn=turns[i]
			if not turn is Dictionary or turn.get("who")!=("player" if i%2==0 else "npc"):return false
			if not Checks.integer(turn.get("actor")) or turn.actor<1:return false
			if not turn.get("speaker") is String or turn.speaker.is_empty() or turn.speaker.length()>80:return false
			if not turn.get("text") is String or turn.text.strip_edges().is_empty() or turn.text.length()>MAX_TEXT:return false
			if i%2==1 and turn.actor!=turns[i-1].actor:return false
	return true

static func prune(census: Dictionary):
	if not census.has("threads"):return
	var alive={}
	for person in census.people:alive[str(int(person[0]))]=true
	for key in census.threads.keys():
		if not alive.has(key):census.threads.erase(key)

static func profile(sim,id: int,full_family: bool=false,with_family: bool=true) -> Dictionary:
	var visit=sim.Districts.Visit;var row=visit.resident(sim,id)
	if row.is_empty():return {}
	var v=visit.state(sim);var clan=visit.host(sim)
	var identity=sim.Planet.Settlement.identity(v.target,int(v.clan),row.person)
	var n=int(identity.hash());var age=sim.Planet.Settlement.age(row.person,sim.Clock.day(sim))
	# Only build genealogy when the caller actually needs family information.
	var family={}
	if with_family:
		family=sim.Planet.Settlement.family(clan.settlement,id)
		# Keep linguistic context bounded; full relationships remain in the census.
		if not full_family:
			family.children=family.children.slice(0,6);family.siblings=family.siblings.slice(0,6)
	return {"family":family,"name":row.person[2],"age":age,"clan":clan.name,"era":sim.Catalog.ERAS[int(clan.era)],"trait":TRAITS[posmod(n,TRAITS.size())],"role":"Niño" if age<16 else ROLES[posmod(floori(float(n)/TRAITS.size()),ROLES.size())],"visitor":sim.player().name,"food":int(clan.food),"wood":int(sim.Planet.timber_stock(clan)),"relations":clan.status}

static func history(sim,id: int) -> Array:
	if not sim.Districts.Visit.arrived(sim):return []
	var turns=sim.Districts.Visit.host(sim).settlement.get("threads",{}).get(str(id),[])
	var actor=int(sim.s.player)
	return turns.filter(func(turn):return int(turn.actor)==actor).duplicate(true)

# Read-only replies grounded in the census, without inventing relationships.
static func context_reply(info: Dictionary,kind: String,en: bool,era_name: String) -> String:
	match kind:
		"age":
			return ("I am %d years old." if en else "Tengo %d años.") % int(info.age)
		"history":
			return ("Our clan is in the %s." if en else "Nuestro clan está en la etapa: %s.") % era_name
		"family":
			var family: Dictionary=info.family
			var parts=PackedStringArray()
			var parents=PackedStringArray()
			for key in ["parent","second_parent"]:
				var name=str(family.get(key,""))
				if not name.is_empty():parents.append(name)
			if not parents.is_empty():
				parts.append(("My known parents: %s." if en else "Mis padres conocidos: %s.") % ", ".join(parents))
			if not str(family.partner).is_empty():
				parts.append(("My partner is %s." if en else "Mi pareja es %s.") % str(family.partner))
			if not family.children.is_empty():
				parts.append(("Among my children: %s." if en else "Entre mis hijos: %s.") % ", ".join(family.children))
			if not family.siblings.is_empty():
				parts.append(("Among my siblings: %s." if en else "Entre mis hermanos: %s.") % ", ".join(family.siblings))
			if parts.is_empty():
				return "I have no recorded family relationships here." if en else "No tengo vínculos familiares registrados aquí."
			return " ".join(parts).left(MAX_TEXT)
	return ""

# Offline conversation uses the actual foreign census and strategic stocks.
static func quick_reply(sim,id: int,message: String) -> String:
	var kind=sim.Dialogue.intent(message)
	var info=profile(sim,id,false,kind=="family")
	if info.is_empty():return ""
	var en=sim.Dialogue.Language.locale=="en"
	var contextual=context_reply(info,kind,en,sim.Dialogue.Language.text(info.era))
	if not contextual.is_empty():return contextual
	match kind:
		"greet":return ("Welcome to %s, %s." if en else "Bienvenido a %s, %s.") % [info.clan,info.visitor]
		"food":return ("We have %d food in reserve." if en else "Tenemos %d alimentos en reserva.") % info.food
		"work":return ("My role is %s." if en else "Mi oficio es %s.") % sim.Dialogue.Language.text(info.role)
		"war":return "Talk to our ruler about agreements." if en else "Habla con nuestro gobernante sobre los acuerdos."
		"insult":return "I would rather you spoke respectfully." if en else "Prefiero que me hables con respeto."
		"apology":return "We can continue talking." if en else "Podemos seguir hablando."
		"praise":return "Thank you for your kind words." if en else "Gracias por tus palabras."
	var replies=["Ask me about my work, family or our supplies.","We can talk about life in our settlement. What would you like to know?"] if en else ["Pregúntame por mi oficio, mi familia o nuestras reservas.","Podemos hablar de la vida en nuestro poblado. ¿Qué quieres saber?"]
	return replies[posmod(int((str(id)+message+str(history(sim,id).size())).hash()),replies.size())]

static func record(sim,id: int,message: String,reply: String) -> bool:
	if not sim.Districts.Visit.conversation_error(sim,id).is_empty() or message.strip_edges().is_empty() or reply.strip_edges().is_empty():return false
	var census=sim.Districts.Visit.host(sim).settlement
	if not census.has("threads"):census.threads={}
	var key=str(id);var threads=census.threads;var turns=threads.get(key,[]);var actor=int(sim.s.player)
	var row=sim.Districts.Visit.resident(sim,id)
	turns.append({"who":"player","actor":actor,"speaker":str(sim.player().name).left(80),"text":message.strip_edges().left(MAX_TEXT)})
	turns.append({"who":"npc","actor":actor,"speaker":str(row.person[2]),"text":reply.strip_edges().left(MAX_TEXT)})
	threads.erase(key)
	while threads.size()>=MAX_THREADS:threads.erase(threads.keys()[0])
	threads[key]=turns.slice(-MAX_TURNS)
	return true
