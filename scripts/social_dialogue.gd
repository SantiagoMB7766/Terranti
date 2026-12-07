extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Civ=preload("res://scripts/civilization.gd")
const Narrator=preload("res://scripts/local_narrator.gd")
const Mind=preload("res://scripts/citizen_mind.gd")
const Language=preload("res://scripts/language.gd")

static func ensure(sim):
	if not sim.s.has("dialogue"):sim.s.dialogue={"threads":{},"tensions":{}}
	for key in ["orders","gifts"]:
		if not sim.s.dialogue.has(key):sim.s.dialogue[key]={}

static func valid(v) -> bool:
	if not v is Dictionary or not v.has_all(["threads","tensions"]):return false
	for k in ["threads","tensions"]:
		if not v[k] is Dictionary or v[k].size()>160:return false
	for key in v.threads:
		if not Checks.id_key(key) or not v.threads[key] is Array or v.threads[key].size()>24:return false
		for row in v.threads[key]:
			if not row is Dictionary or row.get("who","") not in ["player","npc"] or not row.get("text") is String or row.text.length()>900:return false
			if not row.get("outcome","") is String or row.get("outcome","").length()>240:return false
			if row.has("actor") and (not Checks.integer(row.actor) or row.actor<1):return false
			if not row.get("speaker","") is String or row.get("speaker","").length()>120:return false
	for key in v.tensions:
		if not Checks.id_key(key) or not v.tensions[key] is Dictionary:return false
		for field in ["remaining","cooldown"]:
			var n=v.tensions[key].get(field)
			if not Checks.number(n) or n<0 or n>120:return false
	for field in ["orders","gifts"]:
		if not v.get(field,{}) is Dictionary or v.get(field,{}).size()>160:return false
		for key in v.get(field,{}):
			if not Checks.id_key(key):return false
			var value=v[field][key]
			if field=="gifts":
				if not Checks.integer(value) or value<0:return false
			elif not value is Dictionary or value.get("kind","") not in ["follow","rest"] or not Checks.integer(value.get("until")) or value.until<0:return false
	return true

static func normalized(text: String) -> String:
	var out=text.to_lower().strip_edges()
	for pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"]]:out=out.replace(pair[0],pair[1])
	for mark in [".",",","!","?","¿","¡",";",":","\n"]:out=out.replace(mark," ")
	return " "+" ".join(out.split(" ",false))+" "

static func contains(text: String, words: Array) -> bool:
	for word in words:
		if (" "+word+" ") in text:return true
	return false

static func intent(text: String) -> String:
	var t=normalized(text)
	if contains(t,["sorry","apologize","perdon","disculpa","disculpame","lo siento"]):return "apology"
	if contains(t,["idiot","stupid","hate you","idiota","imbecil","inutil","gilipollas","cabron","te odio","te voy a matar","estupido"]):return "insult"
	if contains(t,["thanks","thank you","well done","gracias","bien hecho","buen trabajo","te aprecio"]):return "praise"
	if contains(t,["family","children","partner","familia","hijos","hijo","hija","pareja","padres","hermanos","siblings","parents"]):return "family"
	if contains(t,["edad","cuantos años","how old","age"]):return "age"
	if contains(t,["salud","enfermo","enferma","cansado","cansada","health","ill","tired"]):return "health"
	if contains(t,["recuerdas","recuerdos","recuerdo","remember","memories"]):return "memory"
	if contains(t,["war","soldiers","army","guerra","soldados","ejercito","enemigos"]):return "war"
	if contains(t,["food","hungry","hunger","comida","hambre","alimentos"]):return "food"
	if contains(t,["tools","craft","herramientas","mineral","picar","cobre","bronce","hierro","fabricar"]):return "craft"
	if contains(t,["progress","era","research","avanzar","etapa","epoca","periodo","progresar","investigar"]):return "history"
	if contains(t,["work","job","help","trabajo","trabajas","trabajando","oficio","haces","ayudar","a que te dedicas"]):return "work"
	if contains(t,["feel","worried","sientes","estas","preocupa","piensas"]):return "mood"
	if contains(t,["hello","hi","hey","hola","buenas","saludos"]):return "greet"
	return "unknown"

# Small bilingual command grammar. Only explicit requests can change the world.
# Negation and ambiguous multi-intent messages never execute a command.
static func requested_action(message: String) -> Dictionary:
	var text=normalized(message).strip_edges()
	var none={"type":"none","job":""}
	# Require a complete request, not a quoted or reported fragment.
	# Polite prefixes and suffixes are optional but bounded.
	for prefix in ["por favor ","please ","oye ","hey "]:
		if text.begins_with(prefix):text=text.trim_prefix(prefix)
	for suffix in [" por favor"," please"," gracias"," thank you"]:
		if text.ends_with(suffix):text=text.trim_suffix(suffix)
	if text.is_empty():return none
	for pair in [
		["follow",["sigueme","me sigues","acompañame","me acompañas","ven conmigo","puedes seguirme","puedes acompañarme","podrias acompañarme","follow me","can you follow me","walk with me","could you walk with me"]],
		["stop",["deja de seguirme","vuelve a tu trabajo","stop following me","return to work"]],
		["rest",["ve a descansar","descansa","puedes descansar","go rest","take a rest"]],
		["share_food",["dame comida","comparte comida","me das comida","puedes darme comida","tienes algo de comer para mi","give me food","share food","can you give me food"]],
		["join_party",["unete a mi grupo","viaja conmigo","quieres viajar conmigo","join my party","travel with me","would you travel with me"]],
		["leave_party",["deja el grupo","sal del grupo","leave the party"]],
		["ask_favor",["necesitas ayuda","puedo ayudarte","que necesitas","en que puedo ayudarte","need help","can i help","what do you need"]]]:
		if text in pair[1]:return {"type":pair[0],"job":""}
	for pair in [["wood",["corta madera","tala arboles","cut wood","chop wood"]],["stone",["extrae piedra","mine stone"]],["food",["recolecta comida","gather food"]],["hunt",["ve a cazar","go hunting"]],["fish",["ve a pescar","go fishing"]],["build",["ve a construir","go build"]],["research",["ve a investigar","go research"]]]:
		if text in pair[1]:return {"type":"work","job":pair[0]}
	return none

# Only the same protagonist's previous topic can resolve a short follow-up.
# Never replay requests, insults, praise or apologies from the transcript.
static func followup_topic(sim,id: int,message: String) -> String:
	if normalized(message).strip_edges() not in ["y que mas","cuentame mas","dime mas","y eso","tell me more","what else","go on"]:return ""
	var rows=sim.s.dialogue.threads.get(str(id),[])
	for i in range(rows.size()-1,-1,-1):
		var turn=rows[i]
		if turn.who!="player" or int(turn.get("actor",sim.s.player))!=int(sim.s.player):continue
		var topic=intent(str(turn.text))
		if requested_action(str(turn.text)).type!="none":return ""
		if topic in ["family","food","work","health","memory","mood"]:return topic
		if normalized(str(turn.text)).strip_edges() not in ["y que mas","cuentame mas","dime mas","y eso","tell me more","what else","go on"]:return ""
	return ""

static func detail_reply(sim,a: Dictionary,topic: String) -> String:
	match topic:
		"family":
			var names=[]
			for child in sim.living_children(int(a.id)).slice(0,6):names.append(str(child.name))
			return "No tengo hijos vivos." if names.is_empty() else "Mis hijos son: %s." % ", ".join(names)
		"food":return "Somos %d habitantes y tenemos %d alimentos." % [sim._population_of(int(a.house)),int(sim.stock_for(int(a.house)).food)]
		"work":return "Ahora mismo: %s. %s" % [str(a.task),str(a.reason)]
		"health":return "Tengo %d de energía y %d de salud." % [int(a.energy),int(a.health)]
		"memory":
			if a.memories.size()>1:return "También recuerdo esto: %s" % str(a.memories[1].get("text",""))
			return "No tengo otro recuerdo reciente que contarte."
		"mood":return sim.citizen_opinion(int(a.id))
	return ""

static func append(sim,id: int,who: String,text: String):
	ensure(sim);var key=str(id)
	if not sim.s.dialogue.threads.has(key):sim.s.dialogue.threads[key]=[]
	var rows=sim.s.dialogue.threads[key];rows.append({"who":who,"text":text.left(900),"actor":int(sim.s.player),"speaker":str(sim.player().name if who=="player" else sim.person(id).name).left(120)})
	while rows.size()>24:rows.pop_front()

static func send(sim,id: int,text: String,meaning: String="") -> Dictionary:
	ensure(sim)
	if sim.Districts.outside(sim):return {"error":"Estás fuera del poblado. Vuelve para conversar con sus habitantes."}
	var a=sim.person(id);var p=sim.player();text=text.strip_edges().left(300)
	if bool(sim.s.get("game_over",false)) or a.is_empty() or p.is_empty() or a.health<=0 or id==int(p.id) or text.is_empty():return {"error":"Elige una persona viva y escribe un mensaje."}
	if sim.Planet.away(sim,id) or sim.Planet.away(sim,int(p.id)):return {"error":"Esa persona no está disponible para conversar."}
	var key=str(id)
	var followup=followup_topic(sim,id,text) if meaning.is_empty() else ""
	append(sim,id,"player",text)
	var kind=meaning if meaning in ["neutral","insult","apology","praise"] else intent(text);var reply="";var reaction=""
	var trust=sim.relationship(id);var hostile=false
	var action=requested_action(text) if meaning.is_empty() else {"type":"none","job":""}
	if action.type!="none":kind="request"
	elif not followup.is_empty():kind="followup"
	match kind:
		"insult":
			sim._change_relationship(id,-12);sim.remember(a,p.name+" le insultó.",-8)
			hostile=a.age>=16 and p.age>=16 and sim.Society.detained(sim,id).is_empty() and not sim.Planet.away(sim,id) and a.traits[0]>0.55 and (a.mood<65 or trust<10 or sim.rng.randf()<0.4)
			if hostile:
				sim.s.dialogue.tensions[key]={"remaining":24.0,"cooldown":0.0};reaction=a.name+" se acerca enfadado. Aléjate o intenta disculparte."
				reply="No vuelvas a hablarme así. Ven y sostén lo que acabas de decir."
			else:reply="No voy a aceptar esos insultos. Si quieres hablar, empieza por respetarme."
		"apology":
			if sim.s.dialogue.tensions.has(key):sim._change_relationship(id,3);a.mood=minf(100,a.mood+2)
			sim.s.dialogue.tensions.erase(key)
			reply="Acepto la disculpa. Recordaré lo ocurrido; reconstruir la confianza lleva tiempo."
		"praise":
			if int(a.get("last_praise_day",-1))<Clock.day(sim):
				a.last_praise_day=Clock.day(sim);sim._change_relationship(id,2);sim.remember(a,sim.player().name+" agradeció su trabajo.",2)
			reply="Gracias por reconocerlo. Me importa que el trabajo sirva al poblado."
		"family":
			var partner=sim.person(int(a.partner));reply=("Comparto mi hogar con "+partner.name+". " if not partner.is_empty() else "Ahora no comparto hogar con nadie. ")+"Tengo %d hijos vivos." % sim.living_children(id).size()
		"food":reply="Quedan %d alimentos en nuestro almacén. " % int(sim.stock_for(int(a.house)).food)+("Necesito comer antes de seguir." if a.hunger>65 else "Mantén recolectores y cazadores; la agricultura se abre en el Neolítico.")
		"work":reply="Trabajo como "+Civ.job_name(str(a.role),sim.era_for(int(a.house))).to_lower()+". "+str(a.reason)
		"age":reply="Tengo %d años." % int(a.age)
		"health":reply=detail_reply(sim,a,"health")
		"memory":
			reply="Recuerdo esto: %s" % str(a.memories[0].get("text","")) if not a.memories.is_empty() else "No tengo recuerdos recientes que contarte."
		"followup":reply=detail_reply(sim,a,followup)
		"mood":reply=sim.citizen_opinion(id)
		"war":
			var guards=0
			for member in sim.s.agents:
				if member.house==a.house and member.health>0 and member.role=="Guardián":guards+=1
			reply="Una guerra aparta trabajadores y consume provisiones. Nuestro clan tiene %d guardianes. Habla con el consejo antes de movilizarlos." % guards
		"craft":reply="El banco de talla necesita sílex y madera. Un artesano reserva los materiales y trabaja junto al edificio. En Taller puedes ver qué falta; los metales requieren minero, combustible y fundición."
		"history":reply="Abre Desarrollo para ver conocimiento, años y producción exigidos. No basta con acumular saber: cada transición tiene sus requisitos."
		"greet":reply=["Hola, "+p.name+". ¿Qué necesitas saber?","Me alegra verte. ¿Hablamos del trabajo o de lo que ocurre en el clan?","Te escucho. Hoy estoy "+("preocupado por nuestras reservas." if a.hunger>50 else "ocupado con mi trabajo.")][posmod(int((str(sim.s.seed)+":"+str(id)+":"+text+":"+str(sim.s.month)).hash()),3)]
		"request":reply="Te he oído. Veamos qué puedo hacer."
		_:
			# Contextual replies, without pretending to understand arbitrary prose.
			var options=["Hoy "+("me preocupan las provisiones." if a.hunger>50 else "he estado ocupado con mi trabajo.")+" ¿Qué tienes en mente?"]
			if a.energy<40:options.append("Estoy agotado. Me vendría bien descansar. ¿Qué tienes en mente?")
			if a.traits[2]>0.5:options.append("Cuéntame algo más. ¿Qué tienes en mente?")
			if trust<0:options.append("Aún no confío demasiado en ti. ¿Qué tienes en mente?")
			if a.hunger<50 and a.energy>=40:options.append("Tengo un rato antes de seguir con mis tareas. ¿Qué tienes en mente?")
			# A stable variation stream avoids changing simulation RNG when chatting.
			reply=options[posmod(int((str(sim.s.seed)+":"+str(id)+":"+text+":"+str(sim.s.dialogue.threads[key].size())).hash()),options.size())]
	append(sim,id,"npc",reply);sim.guide_mark(sim.GUIDE_TALK)
	var outcome=_action(sim,id,action)
	if not outcome.is_empty():sim.s.dialogue.threads[key].back().outcome=outcome.left(240)
	return {"text":reply,"intent":kind,"reaction":reaction,"hostile":hostile,"action":outcome}

static func context(sim,id: int) -> Dictionary:
	var a=sim.person(id);var p=sim.player()
	var memories=[]
	for memory in a.memories.slice(0,3):
		memories.append(str(memory.get("text", "") if memory is Dictionary else memory).left(100))
	var traits=[]
	for item in [[0,"Valiente","Prudente"],[1,"Curioso","Tradicional"],[2,"Sociable","Reservado"],[3,"Resistente","Delicado"]]:
		traits.append(Language.text(item[1] if a.traits[item[0]]>0.5 else item[2]))
	var partner=sim.person(int(a.partner));var children=[]
	var living=sim.living_children(id)
	for child in living.slice(0,4):children.append(str(child.name))
	var pending=sim.s.requests.get(str(id),{})
	var party=sim.s.districts.get("party",{})
	return {"name":a.name,"age":int(a.age),"job":Language.text(Civ.job_name(str(a.role),sim.era_for(int(a.house)))),"era":Civ.ERAS[sim.era_for(int(a.house))],"health":int(a.health),"hunger":int(a.hunger),"energy":int(a.energy),"mood":int(a.mood),"personality":traits,"goal":Language.text(Mind.goal_label(str(a.get("mind",{}).get("goal","craft")))),"relationship":sim.relationship(id),"player":p.name,"player_is_ruler":sim.can_govern(),"same_clan":a.house==p.house,"food":int(sim.stock_for(int(a.house)).food),"memories":memories,"task":Language.text(str(a.task)),"partner":str(partner.get("name","")),"children":children,"children_count":living.size(),"in_travel_party":party.has(str(id)),"party_size":party.size(),"favor":sim.request_description(id) if not pending.is_empty() else ""}

static func apply_model(sim,id: int,message: String,value: Dictionary) -> Dictionary:
	if Narrator.decode(JSON.stringify(value)).is_empty():return {"error":"El modelo no devolvió una respuesta válida. No se ha aplicado ninguna acción."}
	var result=send(sim,id,message,value.intent)
	if result.has("error"):return result
	sim.s.dialogue.threads[str(id)].back().text=value.reply.strip_edges()
	result.text=value.reply.strip_edges();result.action=_action(sim,id,value.action)
	# Store authoritative outcomes separately from generated text, including refusals.
	if not result.action.is_empty():sim.s.dialogue.threads[str(id)].back().outcome=str(result.action).left(240)
	return result

static func _action(sim,id: int,action: Dictionary) -> String:
	var a=sim.person(id);var p=sim.player();var kind=str(action.type)
	if kind=="none":return ""
	if kind=="leave_party":return sim.Caravan.set_member(sim,id,false)
	if a.age<16 or a.health<=0 or sim.Planet.away(sim,id) or sim.is_detained(id) or int(a.raid)>0:return "Ahora no puede atender esa petición."
	if sim.relationship(id)<0 or sim._enemies(a,p):return "No acepta la petición por vuestra relación actual."
	if kind=="join_party":return sim.Caravan.set_member(sim,id,true)
	if kind=="ask_favor":return sim.ask_request(id)
	if kind=="work":return sim.assign_job(id,Narrator.JOBS[action.job])
	if kind=="stop":
		sim.s.dialogue.orders.erase(str(id));a.next_think=0
		return "Sigue en tu grupo de viaje." if sim.s.districts.party.has(str(id)) else "Retoma sus propias tareas."
	if kind in ["follow","rest"]:
		sim.s.dialogue.orders[str(id)]={"kind":kind,"until":Clock.day(sim)+7};a.next_think=0
		return "Te acompañará por el poblado mientras pueda atender sus necesidades." if kind=="follow" else "Buscará un lugar para descansar."
	if kind=="share_food":
		if int(sim.s.dialogue.gifts.get(str(id),-1))==Clock.day(sim):return "Ya ha compartido una ración contigo hoy."
		if p.hunger<10:return "No necesitas otra ración ahora."
		var stock=sim.stock_for(int(a.house))
		if a.carry.food>=1:a.carry.food-=1
		elif stock.food>sim._population_of(int(a.house))*4:stock.food-=1
		else:return "No tiene una ración disponible para compartir."
		p.hunger=maxf(0,float(p.hunger)-18);sim.s.dialogue.gifts[str(id)]=Clock.day(sim);return "Comparte una ración contigo."
	return ""

static func options(sim,a: Dictionary) -> Array:
	ensure(sim);var key=str(int(a.id));var order=sim.s.dialogue.orders.get(key,{})
	if sim.Districts.outside(sim) or sim.Planet.away(sim,int(sim.s.player)) or a.health<=0 or sim.is_detained(int(a.id)) or int(a.raid)>0 or sim.relationship(int(a.id))<0 or sim._enemies(a,sim.player()):
		sim.s.dialogue.orders.erase(key);return []
	if not order.is_empty() and (Clock.day(sim)>=int(order.until) or (order.kind=="rest" and a.energy>=85)):
		sim.s.dialogue.orders.erase(key);order={}
	if not order.is_empty() and order.kind=="rest":
		return [{"task":"Descansar","value":88.0,"why":"Ha aceptado una petición durante la conversación.","pos":sim.home(int(a.house))}]
	var member=sim.s.districts.get("party",{}).has(key) and a.house==sim.player().house and a.age>=16 and a.health>=30
	if not member and order.is_empty():return []
	var target=Vector2(sim.player().x,sim.player().y)
	return [{"task":"Acompañar","value":88.0,"why":"Viaja contigo." if member else "Ha aceptado una petición durante la conversación.","pos":target}]

static func tick(sim,dt: float):
	ensure(sim)
	if sim.Districts.outside(sim):sim.s.dialogue.tensions.clear();return
	for key in sim.s.dialogue.tensions.keys():
		var a=sim.person(int(key));var p=sim.player();var tension=sim.s.dialogue.tensions[key]
		tension.remaining=maxf(0,tension.remaining-dt);tension.cooldown=maxf(0,tension.cooldown-dt)
		if a.is_empty() or p.is_empty() or a.health<=0 or p.health<30 or a.age<16 or p.age<16 or tension.remaining<=0 or sim.Planet.away(sim,int(a.id)) or sim.Planet.away(sim,int(p.id)) or sim.is_detained(int(a.id)) or int(a.raid)>0:
			sim.s.dialogue.tensions.erase(key);continue
		a.task="Discutir";a.reason="Reacciona a los insultos que ha recibido.";a.next_think=sim.movement_time+1
		if Vector2(a.x,a.y).distance_to(Vector2(p.x,p.y))<1.8:
			if tension.cooldown<=0:p.health=maxf(30,p.health-3);tension.cooldown=2
		else:sim._go(a,Vector2(p.x,p.y))
