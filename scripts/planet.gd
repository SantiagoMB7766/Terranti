extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Catalog=preload("res://scripts/history_catalog.gd")
const Settlement=preload("res://scripts/foreign_settlement.gd")
static var _countries=[]
static var _by_id={}
static var _country_indices={}
# Immutable atlas data: one bounded, lazy numeric cache shared across stories.
# Keep directional slots to preserve the original floating-point route ordering.
static var _distances=PackedFloat64Array()
# 0 unknown, 1 land, 2 early sea, 3 late sea, 4 blocked, 5 non-land not measured.
static var _edge_access=PackedByteArray()
const ENVOY_GIFT=10
const TRADE_RATES=[0.0,0.5,1.0,2.0]
const MISSION_NAMES={"explore":"exploración","campaign":"campaña","envoy":"delegación"}

static func countries() -> Array:
	if _countries.is_empty():
		_countries=JSON.parse_string(FileAccess.get_file_as_string("res://data/world_countries.json"))
		for i in range(_countries.size()):
			var c=_countries[i]
			_by_id[c.id]=c
			_country_indices[c.id]=i
	return _countries

static func country(id: String) -> Dictionary:
	countries();return _by_id.get(id,{})

static func locate(lon: float,lat: float) -> String:
	var p=Vector2(lon,lat);var nearest="";var distance=INF
	for c in countries():
		for ring in c.rings:
			var polygon=PackedVector2Array()
			for point in ring:polygon.append(Vector2(point[0],point[1]))
			if Geometry2D.is_point_in_polygon(p,polygon):return c.id
		var d=Vector2(c.lon,c.lat).distance_squared_to(p)
		if d<distance:nearest=c.id;distance=d
	return nearest

static func ensure(sim):
	if sim.s.has("planet"):return
	Clock.ensure(sim)
	var origin=locate(sim.s.region.lon,sim.s.region.lat)
	var random=RandomNumberGenerator.new();random.seed=int(sim.s.seed)^71849
	var regions={}
	for c in countries():
		var clans=[]
		if c.id!="ATA":
			for i in range(3):
				clans.append({"name":"Clan "+["del Junco","de la Piedra","del Viento","del Roble","de la Llama","del Horizonte"][random.randi_range(0,5)]+" · "+c.name+" "+str(i+1),"population":random.randi_range(18,44),"era":0,"knowledge":0.0,"food":float(random.randi_range(45,100)),"attitude":float(random.randi_range(-15,45)),"status":"peace","owner":"independent","fort":0,"temper":random.randf(),"war":-1})
		regions[c.id]={"known":c.id==origin,"clans":clans}
	if not regions[origin].clans.is_empty():
		regions[origin].clans[0].name=sim.s.clan;regions[origin].clans[0].owner="player"
		for i in range(1,3):regions[origin].clans[i].name=sim.s.families[i].name
	sim.s.planet={"schema":1,"origin":origin,"regions":regions,"missions":[],"last_day":Clock.day(sim),"chronicle":[]}
	for i in range(regions[origin].clans.size()):regions[origin].clans[i].population=sim._population_of(i+1);regions[origin].clans[i].era=sim.era_for(i+1)

static func valid(v) -> bool:
	if not v is Dictionary or not Checks.integer(v.get("schema")) or v.schema!=1 or not v.get("regions") is Dictionary or not v.get("missions") is Array or not v.get("chronicle") is Array:return false
	if not v.get("origin") is String or country(v.origin).is_empty() or v.regions.size()!=countries().size() or v.missions.size()>6 or v.chronicle.size()>40:return false
	if not Checks.integer(v.get("last_day")) or v.last_day<0:return false
	for c in countries():
		if not v.regions.has(c.id):return false
		var r=v.regions[c.id]
		if not r is Dictionary or not r.get("known") is bool or not r.get("clans") is Array or r.clans.size()!=(0 if c.id=="ATA" else 3):return false
		for clan in r.clans:
			if not clan is Dictionary or not clan.get("name") is String or clan.name.length()>80 or clan.get("status","") not in ["peace","trade","ally","war"] or clan.get("owner","") not in ["player","independent"]:return false
			for k in ["population","era","knowledge","food","attitude","fort","temper","war"]:
				var n=clan.get(k)
				if not Checks.number(n):return false
			for k in ["population","era","fort","war"]:
				if not Checks.integer(clan[k]):return false
			if clan.has("settlement") and (c.id==v.origin or not r.known or not Settlement.valid(clan.settlement,clan.population,v.last_day)):return false
			if clan.has("wood") and (not Checks.number(clan.wood) or clan.wood<0 or clan.wood>1000):return false
			if clan.has("trade_rate") and (not Checks.number(clan.trade_rate) or float(clan.trade_rate) not in TRADE_RATES):return false
			if clan.population<0 or clan.population>250 or clan.era<0 or clan.era>9 or clan.fort<0 or clan.fort>5 or clan.food<0 or clan.food>1000 or clan.knowledge<0 or clan.knowledge>1e9 or absf(clan.attitude)>100 or clan.temper<0 or clan.temper>1 or clan.war< -1 or clan.war>2:return false
	for m in v.missions:
		if not m is Dictionary or not m.get("target") is String or not v.regions.has(m.target) or m.get("kind","") not in MISSION_NAMES or not m.get("people") is Array or m.people.is_empty() or m.people.size()>20:return false
		if str(m.target)=="ATA" or str(m.target)==str(v.origin):return false
		if not Checks.number(m.get("remaining")) or m.remaining<0 or m.remaining>Clock.LEGACY_MONTH_SECONDS*120:return false
		if not Checks.integer(m.get("clan")) or m.clan<0 or m.clan>2:return false
		if not Checks.number(m.get("supplies")) or m.supplies<0 or m.supplies>1000000:return false
		for id in m.people:
			if not Checks.integer(id) or id<1:return false
	for row in v.chronicle:
		if not row is String or row.length()>400:return false
	return true

static func km(a: Dictionary,b: Dictionary) -> float:
	var lat1=deg_to_rad(float(a.lat));var lat2=deg_to_rad(float(b.lat));var dx=deg_to_rad(float(b.lon)-float(a.lon));var dy=lat2-lat1
	return 6371.0*2*asin(sqrt(clampf(pow(sin(dy/2),2)+cos(lat1)*cos(lat2)*pow(sin(dx/2),2),0,1)))

# Routes start at home, pass only through discovered regions and may end at
# one unknown frontier. Cache both distance and the first allowed navigation level.
static func _leg(sim,source: String,destination: String) -> float:
	if source==destination or destination=="ATA" or source=="ATA":return INF
	countries()
	var i=int(_country_indices.get(source,-1));var j=int(_country_indices.get(destination,-1))
	if i<0 or j<0:return INF
	var count=_countries.size()
	if _distances.is_empty():
		_distances.resize(count*count)
		_edge_access.resize(count*count)
	var slot=i*count+j
	var era=int(sim.s.era)
	var access=int(_edge_access[slot])
	if access==0:
		var a=_countries[i];var b=_countries[j]
		# French Guiana borders do not connect the European anchor overland.
		var overseas=(source=="FRA" and destination in ["BRA","SUR"]) or (destination=="FRA" and source in ["BRA","SUR"])
		if not overseas and (destination in a.neighbors or source in b.neighbors):
			_distances[slot]=km(a,b)
			access=1
		else:access=5
		_edge_access[slot]=access
	# Early land-only routes do not need a distance for non-neighbors.
	if access==5 and era>=1:
		var distance=km(_countries[i],_countries[j])
		_distances[slot]=distance
		access=2 if distance<1800 else 3 if distance<12000 else 4
		_edge_access[slot]=access
	if access==1 or (access==2 and era>=1) or (access==3 and era>=8):return _distances[slot]
	return INF

static func _network(sim) -> Dictionary:
	ensure(sim)
	var origin=str(sim.s.planet.origin)
	var pending=[]
	for c in countries():
		if c.id!=origin and c.id!="ATA" and sim.s.planet.regions[c.id].known:pending.append(str(c.id))
	# Only the origin, known regions and navigation technology affect routes.
	# Cache per simulation, not in the save or shared between different histories.
	var era=int(sim.s.era)
	var navigation_level=2 if era>=8 else 1 if era>=1 else 0
	var key="%s|%d|%s" % [origin,navigation_level,",".join(pending)]
	if sim.planet_network_key==key and not sim.planet_network_cache.is_empty():return sim.planet_network_cache
	var distances={origin:0.0};var previous={}
	var current=origin
	while not current.is_empty():
		for id in pending:
			var candidate=float(distances[current])+_leg(sim,current,id)
			if candidate<float(distances.get(id,INF)):distances[id]=candidate;previous[id]=current
		var best=INF;current=""
		for id in pending:
			if float(distances.get(id,INF))<best:best=float(distances[id]);current=id
		pending.erase(current)
	sim.planet_network_key=key
	sim.planet_network_cache={"distances":distances,"previous":previous,"routes":{}}
	return sim.planet_network_cache

static func _route(sim,target: String,network: Dictionary) -> Dictionary:
	if target=="ATA" or country(target).is_empty():return {}
	if network.routes.has(target):return network.routes[target]
	var distances=network.distances;var previous=network.previous
	var distance=float(distances.get(target,INF));var last=str(previous.get(target,""))
	if not sim.s.planet.regions[target].known:
		for id in distances:
			var candidate=float(distances[id])+_leg(sim,id,target)
			if candidate<distance:distance=candidate;last=id
	if not is_finite(distance):
		network.routes[target]={}
		return network.routes[target]
	var path=[target]
	while not last.is_empty():
		path.append(last);last=str(previous.get(last,""))
	path.reverse()
	network.routes[target]={"km":distance,"path":path}
	return network.routes[target]

static func route(sim,target: String) -> Dictionary:
	# Do not allow callers to mutate the cached route or its path.
	return _route(sim,target,_network(sim)).duplicate(true)

static func frontier(sim) -> Array:
	var network=_network(sim);var result=[]
	for c in countries():
		if c.id=="ATA" or sim.s.planet.regions[c.id].known:continue
		if not _route(sim,c.id,network).is_empty():result.append(c)
	return result

static func route_error(sim,target: String) -> String:
	if country(target).is_empty() or target=="ATA":return "No hay un asentamiento que explorar."
	if not route(sim,target).is_empty():return ""
	return "Explora un territorio fronterizo. Las travesías marítimas se abren en el Mesolítico y se amplían en la Edad Moderna."

static func away(sim,id: int) -> bool:
	if sim.Caravan.away(sim,id):return true
	if sim.Districts.outside(sim) and id==int(sim.s.player):return true
	if not sim.s.has("planet"):return false
	for m in sim.s.planet.missions:
		if id in m.people:return true
	return false

static func duration(sim,target: String) -> float:
	return duration_for_route(sim,route(sim,target))

static func duration_for_route(sim,journey: Dictionary) -> float:
	if journey.is_empty():return 0.0
	# Expeditions resolve on return; both legs count toward rations and time.
	return maxf(6.0,float(journey.km)*2.0/60.0*24.0)*3600.0/Clock.RATE*(0.8 if sim.Civ.has_tech(sim,int(sim.s.house),"logistics") else 1.0)

static func mission_pending(sim,target: String,kind: String,clan: int=0) -> bool:
	for m in sim.s.planet.missions:
		if m.target==target and m.kind==kind and (kind=="explore" or int(m.clan)==clan):return true
	return false

static func envoy_bonus(person: Dictionary) -> float:
	return clampf(8.0+float(person.skills[3])*1.2,8.0,32.0)

# Shared read-only preflight for the confirmation dialog and dispatch.
static func mission_plan(sim,target: String,kind: String="explore",clan: int=0) -> Dictionary:
	if not sim.can_govern():return {"error":"Solo el gobierno puede organizar expediciones."}
	if sim.s.planet.missions.size()>=3:return {"error":"Ya hay tres expediciones en marcha."}
	if not sim.s.planet.regions.has(target) or clan<0 or clan>2:return {"error":"Destino desconocido."}
	if kind not in MISSION_NAMES:return {"error":"Expedición desconocida."}
	if target==sim.s.planet.origin:return {"error":"Selecciona un territorio extranjero."}
	if mission_pending(sim,target,kind,clan):return {"error":"Ya hay una expedición de ese tipo hacia ese destino."}
	var journey=route(sim,target)
	if journey.is_empty():return {"error":"No hay una ruta conocida desde el poblado hasta ese destino."}
	if kind=="explore" and sim.s.planet.regions[target].known:return {"error":"Ese territorio ya está descubierto."}
	if kind=="campaign" and (not sim.s.planet.regions[target].known or target==sim.s.planet.origin):return {"error":"Selecciona un clan extranjero descubierto. Las guerras del poblado se dirigen desde Ejército."}
	if kind=="envoy":
		if not sim.s.planet.regions[target].known:return {"error":"Descubre primero ese clan."}
		var host=sim.s.planet.regions[target].clans[clan]
		if host.owner=="player" or host.status=="war" or host.attitude>=100:return {"error":"No se puede enviar una delegación a ese clan ahora."}
	var people=[]
	var candidates=[]
	for a in sim.s.agents:
		if a.id==sim.s.player or a.house!=sim.s.house or a.health<=0 or a.age<16 or int(a.raid)>0 or away(sim,int(a.id)) or sim.is_detained(int(a.id)) or sim.s.districts.get("party",{}).has(str(a.id)):continue
		if (kind=="campaign" and a.role=="Guardián") or (kind=="explore" and a.role not in ["Guardián","Gobernante"]):people.append(int(a.id))
		if kind=="envoy" and a.role not in ["Guardián","Gobernante"] and a.health>=30:candidates.append(a)
		if kind!="envoy" and people.size()==(3 if kind=="campaign" else 1):break
	if kind=="envoy" and not candidates.is_empty():
		candidates.sort_custom(func(a,b):return float(a.skills[3])>float(b.skills[3]))
		people.append(int(candidates[0].id))
	if people.size()<(3 if kind=="campaign" else 1):return {"error":"Necesitas tres guardianes disponibles." if kind=="campaign" else "Necesitas un adulto disponible fuera de la guardia."}
	if kind=="campaign" and sim.s.planet.regions[target].clans[clan].owner=="player":return {"error":"Ese territorio ya reconoce tu gobierno."}
	var travel_time=duration_for_route(sim,journey)
	var cost=cost_for_duration(travel_time,kind)
	if sim.s.resources.food<cost or sim.s.resources.wood<5:return {"error":"La expedición necesita %d alimentos y 5 maderas." % cost}
	return {"error":"","people":people,"duration":travel_time,"cost":cost,"km":journey.km}

static func campaign_strength(sim,people: Array) -> float:
	var strength=0.0
	for id in people:
		var a=sim.person(int(id))
		if not a.is_empty() and a.health>0:strength+=(5+a.skills[2]*2+int(a.equipment)*4)*sim.Civ.military(sim,int(a.house))
	return strength

static func campaign_defense(enemy: Dictionary) -> float:
	return float(enemy.population)*0.45*(1+float(enemy.era)*0.1+float(enemy.fort)*0.3)

# Exact continuous uniform model for the existing combat multiplier.
# The displayed estimate assumes strengths and defences do not change.
static func campaign_probability(strength: float,defense: float) -> float:
	if not is_finite(strength) or not is_finite(defense) or strength<=0 or defense<0:return 0.0
	return clampf((1.25-defense/strength)/0.45,0.0,1.0)

static func campaign_forecast(sim,target: String,clan: int) -> Dictionary:
	var plan=mission_plan(sim,target,"campaign",clan)
	if not plan.error.is_empty():return plan
	var enemy=sim.s.planet.regions[target].clans[clan]
	plan.strength=campaign_strength(sim,plan.people)
	plan.defense=campaign_defense(enemy)
	plan.probability=campaign_probability(plan.strength,plan.defense)
	return plan

static func dispatch(sim,target: String,kind: String="explore",clan: int=0,expected_people: Array=[],expected_cost: int=-1) -> String:
	ensure(sim)
	var plan=mission_plan(sim,target,kind,clan)
	if not plan.error.is_empty():return plan.error
	var people=plan.people;var travel_time=plan.duration;var cost=plan.cost
	if (not expected_people.is_empty() and expected_people!=people) or (expected_cost>=0 and expected_cost!=cost):
		return "El plan de expedición ha cambiado. Revisa antes de confirmar."
	sim.s.resources.food-=cost;sim.s.resources.wood-=5
	if kind=="campaign":
		var enemy=sim.s.planet.regions[target].clans[clan]
		if enemy.status=="ally":sim.s.legitimacy=maxf(0,sim.s.legitimacy-10)
		enemy.status="war"
	sim.s.planet.missions.append({"target":target,"kind":kind,"people":people,"remaining":travel_time,"clan":clan,"supplies":float(cost-(ENVOY_GIFT if kind=="envoy" else 0))})
	for id in people:
		var a=sim.person(id);a.task={"explore":"Explorar","campaign":"Expedición militar","envoy":"Delegación diplomática"}[kind];a.reason="Viaja hacia "+country(target).name+".";a.path=[];a.pi=0
	return "La expedición parte hacia "+country(target).name+". El viaje continúa mientras el tiempo avanza."

static func record(sim,message: String):
	sim.s.planet.chronicle.push_front(message.left(400))
	if sim.s.planet.chronicle.size()>40:sim.s.planet.chronicle.pop_back()
	sim.log_event(message,"world")

static func tick(sim,dt: float):
	if not sim.s.has("planet"):return
	reconcile(sim)
	for m in sim.s.planet.missions.duplicate():
		m.remaining=maxf(0,float(m.remaining)-dt)
		if m.remaining>0:continue
		var target=sim.s.planet.regions[m.target]
		if m.kind=="explore":
			if not target.known:
				target.known=true;sim.s.resources.knowledge+=12
				record(sim,"Los exploradores descubren "+country(m.target).name+" y sus tres clanes.")
		elif m.kind=="envoy":
			var host=target.clans[int(m.clan)];var diplomat=sim.person(int(m.people[0]))
			if host.owner=="player" or host.status=="war":
				record(sim,"La delegación de %s regresa sin acuerdo: la situación del clan ha cambiado." % diplomat.name)
			else:
				var gain=minf(100.0-float(host.attitude),envoy_bonus(diplomat))
				host.attitude+=gain;host.food=minf(1000,float(host.food)+ENVOY_GIFT)
				diplomat.skills[3]=minf(20,float(diplomat.skills[3])+0.25)
				sim.remember(diplomat,"Regresó de una delegación ante "+host.name+".",5)
				record(sim,"%s regresa de %s. La relación mejora %.1f puntos." % [diplomat.name,host.name,gain])
		else:
			var enemy=target.clans[int(m.clan)]
			var strength=campaign_strength(sim,m.people)
			var defense=campaign_defense(enemy)
			if enemy.owner=="player":
				record(sim,"La campaña regresa: el territorio ya reconoce tu gobierno.")
			elif strength*sim.rng.randf_range(0.8,1.25)>defense:
				enemy.owner="player";enemy.status="peace";record(sim,"La campaña obtiene el control del territorio de "+enemy.name+" en "+country(m.target).name+".")
			else:
				enemy.status="war"
				for id in m.people:
					var a=sim.person(int(id))
					if not a.is_empty():a.health=maxf(0,a.health-sim.rng.randf_range(15,55))
				record(sim,"La campaña en "+country(m.target).name+" se retira con bajas y heridas.")
		sim.s.planet.missions.erase(m)
		for id in m.people:
			var a=sim.person(int(id))
			if not a.is_empty():a.next_think=0

static func diplomacy(sim,target: String,index: int,action: String) -> String:
	ensure(sim)
	if not sim.can_govern():return "Necesitas gobernar para negociar."
	if not sim.s.planet.regions.has(target) or not sim.s.planet.regions[target].known or index<0 or index>=sim.s.planet.regions[target].clans.size():return "Descubre primero ese clan."
	if target==sim.s.planet.origin:return "Los acuerdos del territorio inicial se gestionan desde Vecinos."
	var clan=sim.s.planet.regions[target].clans[index]
	match action:
		"trade","ally":
			if clan.owner=="player" or clan.status==action:return "Ese acuerdo ya está en vigor."
			if clan.status=="war" or clan.attitude<0:return "Ese clan rechaza el acuerdo por su hostilidad."
			if sim.s.resources.food<12:return "La propuesta necesita 12 alimentos."
			sim.s.resources.food-=12;clan.food=minf(1000,float(clan.food)+12);clan.status=action;clan.attitude=minf(100,clan.attitude+12)
		"peace":
			if clan.status!="war":return "No hay una guerra que terminar."
			if mission_pending(sim,target,"campaign",index):return "Espera a que regrese la campaña antes de negociar una tregua."
			if sim.s.resources.food<15:return "La tregua necesita 15 alimentos."
			sim.s.resources.food-=15;clan.food=minf(1000,float(clan.food)+15);clan.status="peace";clan.attitude=maxf(0,clan.attitude)
		"fortify":
			if clan.owner!="player" or clan.fort>=5:return "Solo puedes fortificar un territorio propio, hasta cinco niveles."
			if sim.s.resources.wood<20 or sim.s.resources.stone<15:return "Necesitas 20 maderas y 15 piedras."
			sim.s.resources.wood-=20;sim.s.resources.stone-=15;clan.fort+=1
		_:return "Acuerdo desconocido."
	record(sim,"Nuevo acuerdo en "+country(target).name+": "+str({"trade":"comercio","ally":"alianza","peace":"tregua","fortify":"fortificación"}.get(action,action))+" con "+clan.name+".")
	return "El acuerdo queda registrado."

# Only an explicit inspection creates identities. Browsing the map and daily
# simulation of uninspected clans remain as cheap as before.
static func census(sim,target: String,index: int) -> Dictionary:
	ensure(sim)
	if target==sim.s.planet.origin or not sim.s.planet.regions.has(target):return {}
	var region=sim.s.planet.regions[target]
	if not region.known or index<0 or index>=region.clans.size():return {}
	var clan=region.clans[index]
	if not Checks.integer(clan.population):return {}
	Settlement.reconcile_population(clan,int(sim.s.seed),"%s:%d" % [target,index],int(sim.s.planet.last_day),true)
	return clan.settlement

static func timber_stock(clan: Dictionary) -> float:
	return float(clan.get("wood",float(clan.population)*1.5))

static func trade_rate(clan: Dictionary) -> float:
	return float(clan.get("trade_rate",0.5))

static func set_trade_rate(sim,target: String,index: int,rate: float) -> String:
	if not sim.can_govern():return "Necesitas gobernar para negociar."
	if not is_finite(rate) or rate not in TRADE_RATES:return "Cuota comercial desconocida."
	if target==sim.s.planet.origin or not sim.s.planet.regions.has(target):return "Descubre primero ese clan."
	var region=sim.s.planet.regions[target]
	if not region.known or index<0 or index>=region.clans.size():return "Descubre primero ese clan."
	var clan=region.clans[index]
	if clan.status!="trade" or clan.owner=="player":return "Necesitas un acuerdo comercial vigente."
	if rate==trade_rate(clan):return "La cuota comercial ya está configurada."
	# The default remains implicit for compatibility with existing saves.
	if rate==0.5:clan.erase("trade_rate")
	else:clan.trade_rate=rate
	return "Cuota comercial actualizada."

# All-or-nothing daily exchange at the established 1:1 treaty price.
# Never debit a side when its reserve, storage or treaty is insufficient.
static func daily_trade(stock: Dictionary,clan: Dictionary,food_reserve: float) -> float:
	if clan.status!="trade" or clan.owner=="player":return 0.0
	var volume=trade_rate(clan)
	var timber=timber_stock(clan)
	if volume<=0 or float(stock.food)-volume<food_reserve or timber-volume<float(clan.population)*0.25 or float(clan.food)+volume>1000.0:return 0.0
	stock.food-=volume;stock.wood+=volume;clan.food+=volume;clan.wood=timber-volume
	return volume

# A signed seasonal contribution: opposite hemispheres have opposite cycles.
# Near the equator, this simplified temperature model has little effect.
static func food_season(day: int,latitude: float) -> float:
	var climate=clampf(latitude/60.0,-1.0,1.0)
	return -0.12*climate*cos(TAU*float(posmod(day,360))/360.0)

const FOOD_CONSUMPTION=0.20

static func food_rate(era: float,season: float,shortage: bool,at_war: bool) -> float:
	var rate=0.28+0.01*era+season
	if shortage:rate+=0.03
	return rate*0.7 if at_war else rate

static func wood_rate(shortage: bool,at_war: bool) -> float:
	var rate=0.04
	if shortage:rate*=0.5
	if at_war:rate*=0.5
	return rate

# Aggregate production and household consumption use the existing atlas stocks.
# Visiting or materializing a census must not change this calculation.
static func produce_day(clan: Dictionary,season: float):
	var population=float(clan.population)
	var era=float(clan.era)
	var old_food=float(clan.food)
	var old_wood=timber_stock(clan)
	var shortage=population>0.0 and old_food<population*0.5
	var at_war=int(clan.war)>=0 or clan.status=="war"
	# Baseline gross yield 0.28 and consumption 0.20 retain the old
	# average net yield of 0.08 per resident in the earliest peacetime era.
	clan.food=clampf(old_food+population*(food_rate(era,season,shortage,at_war)-FOOD_CONSUMPTION),0.0,1000.0)
	clan.wood=clampf(old_wood+population*wood_rate(shortage,at_war),0.0,1000.0)

# Read-only projection, before trade, tribute, war expenditure or population changes.
# Allocate a report only on explicit inspection; no extra per-clan saved state.
static func production_forecast(clan: Dictionary,season: float) -> Dictionary:
	var population=float(clan.population)
	var food=float(clan.food);var wood=timber_stock(clan)
	var shortage=population>0.0 and food<population*0.5
	var at_war=int(clan.war)>=0 or clan.status=="war"
	var rate=food_rate(float(clan.era),season,shortage,at_war)
	var timber=population*wood_rate(shortage,at_war)
	var after_food=clampf(food+population*(rate-FOOD_CONSUMPTION),0.0,1000.0)
	var after_wood=clampf(wood+timber,0.0,1000.0)
	return {"gross_food":population*rate,"consumption":population*FOOD_CONSUMPTION,"gross_wood":timber,"food_after":after_food,"wood_after":after_wood,"food_delta":after_food-food,"wood_delta":after_wood-wood,"shortage":shortage,"at_war":at_war}

static func day_tick(sim):
	ensure(sim);var day=Clock.day(sim)
	if day<=int(sim.s.planet.last_day):return
	sim.s.planet.last_day=day
	var random=RandomNumberGenerator.new();random.seed=int(sim.s.seed)+day*7187
	var season_cycle=cos(TAU*float(posmod(day,360))/360.0)
	var food_reserve=-1.0
	# JSON may sort the region dictionary on save. Keep the RNG sequence
	# and allocation of limited trading stock independent of insertion order.
	for definition in countries():
		var id=str(definition.id)
		if id==sim.s.planet.origin:continue
		var region=sim.s.planet.regions[id]
		var season=-0.12*clampf(float(definition.lat)/60.0,-1.0,1.0)*season_cycle
		for index in range(region.clans.size()):
			var clan=region.clans[index]
			produce_day(clan,season)
			clan.knowledge=minf(1e9,clan.knowledge+float(clan.population)*0.012*(1+clan.era*0.1))
			var era=int(clan.era)
			if era<9 and clan.knowledge>=Catalog.KNOWLEDGE[era] and float(sim.s.month)/12>=Catalog.YEARS[era]:clan.era+=1
			if random.randf()<0.025:clan.population=clampi(int(clan.population)+random.randi_range(-1,2),8,250)
			if clan.owner=="player" and clan.food>=0.2:
				clan.food-=0.2;sim.s.resources.food+=0.2
			if region.known and clan.status=="trade":
				if food_reserve<0.0:food_reserve=0.5*sim._population_of(int(sim.s.house))
				daily_trade(sim.s.resources,clan,food_reserve)
			if int(clan.war)>=0:
				clan.food=maxf(0,clan.food-1);clan.population=maxi(8,int(clan.population)-(1 if random.randf()<0.04 else 0))
				if clan.food<12 or random.randf()<0.025:clan.war=-1
			elif random.randf()<0.001*float(clan.temper):clan.war=(index+1+random.randi_range(0,1))%3
			if clan.has("settlement"):
				if clan.settlement.people.size()!=int(clan.population):
					Settlement.reconcile_population(clan,int(sim.s.seed),"%s:%d" % [id,index],day)
				elif day%30==0:
					Settlement.ensure_partners(clan.settlement,day)
					Settlement.refresh_partners(clan.settlement,day)
	# The active region is simulated in detail, so its summary is synchronized instead of duplicated.
	var locals=sim.s.planet.regions[sim.s.planet.origin].clans
	if locals.size()==3:
		for i in range(3):locals[i].population=sim._population_of(i+1);locals[i].era=sim.era_for(i+1)

static func mission_cost(sim,target: String,kind: String="explore") -> int:
	return cost_for_duration(duration(sim,target),kind)

static func cost_for_duration(travel_time: float,kind: String) -> int:
	return (18 if kind=="campaign" else 8)+(ENVOY_GIFT if kind=="envoy" else 0)+ceili(travel_time/Clock.DAY_SECONDS*(1.5 if kind=="campaign" else 0.5))

static func feed_traveler(sim,a: Dictionary):
	for m in sim.s.planet.missions:
		if int(a.id) not in m.people:continue
		if m.supplies>=0.5:m.supplies-=0.5;a.hunger=maxf(0,float(a.hunger)-6)
		else:
			a.hunger=minf(100,float(a.hunger)+6)
			if a.hunger>90:a.health=maxf(0,float(a.health)-2)
		return

static func reconcile(sim):
	if not sim.s.has("planet"):return
	for m in sim.s.planet.missions.duplicate():
		var recalled=int(sim.s.player) in m.people
		m.people=m.people.filter(func(id):return int(id)!=int(sim.s.player) and not sim.person(int(id)).is_empty() and sim.person(int(id)).health>0)
		if m.people.is_empty():
			sim.s.planet.missions.erase(m)
			if recalled:record(sim,"La expedición hacia "+country(m.target).name+" termina por la sucesión del gobierno.")
			else:record(sim,"La expedición hacia "+country(m.target).name+" ha perdido a sus participantes.")
