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

static func profile(sim,id: int,full_family: bool=false) -> Dictionary:
	var visit=sim.Districts.Visit;var row=visit.resident(sim,id)
	if row.is_empty():return {}
	var v=visit.state(sim);var clan=visit.host(sim)
	var identity=sim.Planet.Settlement.identity(v.target,int(v.clan),row.person)
	var n=int(identity.hash());var age=sim.Planet.Settlement.age(row.person,sim.Clock.day(sim))
	var family=sim.Planet.Settlement.family(clan.settlement,id)
	# Keep linguistic context bounded; full relationships remain in the census.
	if not full_family:
		family.children=family.children.slice(0,6);family.siblings=family.siblings.slice(0,6)
	return {"family":family,"name":row.person[2],"age":age,"clan":clan.name,"era":sim.Catalog.ERAS[int(clan.era)],"trait":TRAITS[posmod(n,TRAITS.size())],"role":"Niño" if age<16 else ROLES[posmod(floori(float(n)/TRAITS.size()),ROLES.size())],"visitor":sim.player().name,"food":int(clan.food),"wood":int(sim.Planet.timber_stock(clan)),"relations":clan.status}

static func history(sim,id: int) -> Array:
	if not sim.Districts.Visit.arrived(sim):return []
	var turns=sim.Districts.Visit.host(sim).settlement.get("threads",{}).get(str(id),[])
	var actor=int(sim.s.player)
	return turns.filter(func(turn):return int(turn.actor)==actor).duplicate(true)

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
