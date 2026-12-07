extends RefCounted
# Personal journeys use the existing travelling party, calendar and provisions.
# Foreign inhabitants are census identities, never additional home agents.
const Layout=preload("res://scripts/settlement_layout.gd")
const Checks=preload("res://scripts/state_checks.gd")
const KEY="foreign"
const MAX_DURATION=100000.0
const STAY_OPTIONS=[4,8,16]

static func active(sim) -> bool:
	return sim.s.get("districts",{}).get("current","")==KEY

static func state(sim) -> Dictionary:
	return sim.s.get("districts",{}).get("visit",{})

static func arrived(sim) -> bool:
	return active(sim) and state(sim).get("phase","")=="stay"

static func host(sim) -> Dictionary:
	var v=state(sim)
	return sim.s.planet.regions[v.target].clans[int(v.clan)]

# Reserve one daily ration per traveller and one for the draft animal.
static func daily_rations(sim) -> int:
	return 1+sim.s.districts.get("party",{}).size()+(1 if sim.s.districts.get("vehicle","foot")=="ox_cart" else 0)

static func plan(sim,target: String,index: int,stay_days: int=4) -> Dictionary:
	if stay_days not in STAY_OPTIONS:return {}
	if target==sim.s.planet.origin or not sim.s.planet.regions.has(target):return {}
	var region=sim.s.planet.regions[target]
	if not region.known or index<0 or index>=region.clans.size():return {}
	if not Checks.integer(region.clans[index].population):return {}
	var route=sim.Planet.route(sim,target)
	if route.is_empty():return {}
	var duration=sim.Planet.duration_for_route(sim,route)/2.0
	var party=daily_rations(sim)
	# Round both legs up separately: a conservative budget across day boundaries.
	var travel_days=2*ceili(duration/sim.Clock.DAY_SECONDS)
	var food=(travel_days+stay_days)*party
	return {"duration":duration,"food":food,"km":route.km,"stay_days":stay_days,"daily_rations":party}

# Read-only conservative budget for the rest of the itinerary, assuming
# the present party remains intact. No automatic purchase or extra inventory.
static func supply_report(sim) -> Dictionary:
	if not active(sim):return {}
	var v=state(sim)
	var per_day=daily_rations(sim)
	var days=ceili(float(v.remaining)/sim.Clock.DAY_SECONDS) if v.phase!="stay" else 0
	if v.phase!="returning":days+=ceili(float(v.duration)/sim.Clock.DAY_SECONDS)
	var food=float(sim.s.districts.bag.food)
	var required=days*per_day
	return {"food":food,"daily_rations":per_day,"required":required,"shortfall":maxf(0.0,required-food),"spare_days":maxi(0,floori((food-required)/per_day))}

static func departure_error(sim,target: String,index: int,stay_days: int=4) -> String:
	if sim.Districts.outside(sim):return "Regresa al poblado antes de iniciar otro viaje."
	if stay_days not in STAY_OPTIONS:return "Elige un periodo de provisiones válido."
	var p=plan(sim,target,index,stay_days)
	if p.is_empty():return "No hay una ruta conocida hasta este asentamiento."
	var error=sim.Districts.departure_error(sim,float(p.food))
	if not error.is_empty():return error
	error=sim.Caravan.ready(sim)
	if not error.is_empty():return error
	if sim.s.planet.regions[target].clans[index].status=="war":return "El clan está en guerra contigo. No admite visitas."
	if p.duration>MAX_DURATION or p.food>sim.Caravan.capacity(sim.s.districts):return "El viaje supera la capacidad de provisiones. Usa un transporte mayor o viaja con menos acompañantes."
	var stock=sim.s.resources.food if sim.can_govern() else sim.s.personal_food
	if stock<p.food:return "Necesitas %d alimentos para el viaje." % int(p.food)
	return ""

static func depart(sim,target: String,index: int,stay_days: int=4) -> String:
	var error=departure_error(sim,target,index,stay_days)
	if not error.is_empty():return error
	var p=plan(sim,target,index,stay_days);var d=sim.s.districts;var a=sim.player()
	sim.Planet.census(sim,target,index)
	sim.Caravan.depart(sim)
	d.actor=int(a.id);d.return_pos=[a.x,a.y];d.bag=sim.Districts.empty_bag();d.bag.food=float(p.food)
	if sim.can_govern():sim.s.resources.food-=p.food
	else:sim.s.personal_food-=p.food
	d.visit={"target":target,"clan":index,"phase":"outbound","duration":p.duration,"remaining":p.duration}
	d.current=KEY;d.crossings+=1
	sim.Manual.cancel(sim);sim.s.dialogue.orders.clear();sim.s.dialogue.tensions.clear()
	_position(sim,Vector2(32.5,42.5));a.task="Explorar"
	sim.Planet.record(sim,"%s emprende un viaje personal a %s." % [a.name,host(sim).name])
	return "Emprendes el viaje. El tiempo debe avanzar hasta llegar."

static func _position(sim,point: Vector2):
	sim.district_nav_key=""
	var a=sim.player();var safe=sim.Districts.safe_point(sim,point)
	a.x=safe.x;a.y=safe.y;a.path=[];a.pi=0
	sim.Caravan.arrive(sim)

static func begin_return(sim) -> String:
	if not arrived(sim) or sim.player().is_empty() or sim.player().health<=0 or bool(sim.s.get("game_over",false)):return "Aún no puedes iniciar el regreso."
	var v=state(sim);v.phase="returning";v.remaining=v.duration
	sim.Manual.cancel(sim);sim.player().task="Explorar"
	return "Emprendes el regreso al poblado."

static func tick(sim,dt: float):
	if not active(sim) or arrived(sim) or sim.player().is_empty() or sim.player().health<=0:return
	var v=state(sim);v.remaining=maxf(0,float(v.remaining)-dt)
	if v.remaining>0:return
	if v.phase=="outbound":
		v.phase="stay";_position(sim,Vector2(32.5,42.5));sim.player().task="Observar"
		sim.s.last_work_message="Llegas a %s. Acércate a sus habitantes para comerciar." % host(sim).name
		sim.Planet.record(sim,"%s llega a %s." % [sim.player().name,host(sim).name])
	else:
		var d=sim.s.districts;var p=sim.player();var name_value=host(sim).name
		d.current=sim.Districts.HOME;d.erase("visit");d.crossings+=1
		var point=sim._safe_spawn(Vector2(d.return_pos[0],d.return_pos[1]));p.x=point.x;p.y=point.y;p.path=[];p.pi=0;p.task="Observar"
		sim.Caravan.arrive(sim,true);sim.Districts._unpack(sim)
		sim.s.last_work_message="Regresas al poblado con los materiales restantes."
		sim.Planet.record(sim,"%s regresa de %s." % [p.name,name_value])

static func layout(sim) -> Dictionary:
	var v=state(sim);var clan=host(sim);var census=clan.settlement
	var key="%s|%s|%d|%d|%d|%d|%d" % [sim.s.seed,v.target,int(v.clan),int(census.next_id),census.people.size(),int(clan.era),int(clan.fort)]
	if sim.visit_layout_key!=key:
		sim.visit_layout_key=key;sim.visit_layout_cache=Layout.build(int(sim.s.seed),v.target,int(v.clan),clan)
		var random=RandomNumberGenerator.new()
		# Derived index shares the resident rows; rebuilt with the layout, never saved.
		var by_id={}
		for row in sim.visit_layout_cache.residents:
			var id=int(row.person[0])
			random.seed=int(sim.s.seed)^int(v.target.hash())^(int(v.clan)*73856093)^id
			row.look=sim.Portrait.generated(random,int(v.clan)+2)
			by_id[id]=row
		sim.visit_layout_cache.by_id=by_id
	return sim.visit_layout_cache

static func resident(sim,id: int) -> Dictionary:
	if not arrived(sim):return {}
	return layout(sim).by_id.get(id,{})

# Bounded street movement derived from the calendar; no extra AI agents or saved paths.
# Residents stay on the same road, including at the edges of the settlement.
static func street_phase(sim,row: Dictionary) -> float:
	return float(sim.s.calendar.seconds)*TAU/6.0+float(int(row.person[0])%31)*TAU/31.0

static func position(sim,row: Dictionary) -> Vector2:
	var anchor=Vector2(row.cell)+Vector2(0.5,0.5)
	return Vector2(clampf(anchor.x+sin(street_phase(sim,row))*1.15,2.5,61.5),anchor.y)

static func nearest(sim,range_value: float=4.0) -> int:
	if not arrived(sim) or range_value<=0.0:return 0
	var p=sim.player()
	var origin=Vector2(p.x,p.y)
	var best=0
	var distance_squared=range_value*range_value
	for row in layout(sim).residents:
		var d=origin.distance_squared_to(position(sim,row))
		if d<distance_squared:
			distance_squared=d
			best=int(row.person[0])
	return best

static func conversation_error(sim,id: int) -> String:
	var row=resident(sim,id)
	if row.is_empty():return "Ese habitante no está aquí."
	var p=sim.player()
	if p.is_empty() or p.health<=0 or bool(sim.s.get("game_over",false)):return "No puedes conversar ahora."
	if Vector2(p.x,p.y).distance_to(position(sim,row))>4.0:return "Acércate al habitante para interactuar."
	if host(sim).status=="war":return "El clan está en guerra contigo. Regresa al poblado."
	return ""

static func interaction_error(sim,id: int) -> String:
	var error=conversation_error(sim,id)
	if not error.is_empty():return error
	if sim.player().age<16:return "No puedes negociar ahora."
	if sim.Planet.Settlement.age(resident(sim,id).person,sim.Clock.day(sim))<16:return "Busca a un adulto para comerciar."
	return ""

const BARTER_LOT=3
const MAX_BARTER_LOTS=5

# Scarce goods cost more; a population-sized buffer prevents extreme prices
# in small or nearly depleted settlements. Price the lot against the remaining
# supply, rounding in the seller's favour to prevent profitable reversal loops.
static func barter_price(population: float,available: float,received: float) -> int:
	var buffer=maxf(1.0,population)
	return clampi(ceili(float(BARTER_LOT)*(received+buffer)/maxf(1.0,available+buffer-BARTER_LOT)),2,6)

# Simulate each lot at its marginal price, with no writes before confirmation.
# A bulk transaction has the same price and feasibility as consecutive lots.
static func barter_quote(sim,id: int,buy: String,lots: int=1) -> Dictionary:
	var error=interaction_error(sim,id)
	if not error.is_empty():return {"error":error}
	if buy not in ["food","wood"] or lots<1 or lots>MAX_BARTER_LOTS:return {"error":"Intercambio desconocido."}
	var sell="wood" if buy=="food" else "food"
	var clan=host(sim);var bag=sim.s.districts.bag
	var available=float(clan.food) if buy=="food" else sim.Planet.timber_stock(clan)
	var received=float(clan.food) if sell=="food" else sim.Planet.timber_stock(clan)
	var cost=0
	var cargo=sim.Districts.bag_size(sim)
	var capacity=sim.Caravan.capacity(sim.s.districts)
	for i in range(lots):
		var marginal=barter_price(float(clan.population),available-i*BARTER_LOT,received+cost)
		cost+=marginal
		if float(bag[sell])<cost or available<(i+1)*BARTER_LOT or received+cost>1000.0:
			error="No hay existencias suficientes para este intercambio."
		elif cargo+(i+1)*BARTER_LOT-cost>capacity+0.00001 and error.is_empty():
			error="No queda espacio para este intercambio en la mochila."
	return {"error":error,"sell":sell,"cost":cost,"quantity":lots*BARTER_LOT,"available":available,"received":received}

static func trade(sim,id: int,buy: String,expected_cost: int=-1,lots: int=1) -> String:
	# Revalidate the resident, location, stock, price and capacity at confirmation.
	var quote=barter_quote(sim,id,buy,lots)
	if not quote.error.is_empty():return quote.error
	if expected_cost!=-1 and expected_cost!=int(quote.cost):return "El precio ha cambiado. Consulta la nueva oferta."
	var clan=host(sim);var bag=sim.s.districts.bag
	bag[quote.sell]-=quote.cost;bag[buy]+=quote.quantity
	clan[buy]=quote.available-quote.quantity;clan[quote.sell]=quote.received+quote.cost
	return "Intercambio realizado: entregas %d unidades y recibes %d." % [quote.cost,quote.quantity]

# A single local work contract transfers wages from the host's reserves.
# The timber is produced by the player's work, not taken from their cargo.
static func work_quote(sim,id: int) -> Dictionary:
	var error=interaction_error(sim,id)
	if not error.is_empty():return {"error":error}
	var p=sim.player();var clan=host(sim)
	var wood=4+mini(4,int(p.skills[1]))
	var current_wood=sim.Planet.timber_stock(clan)
	var wage=3 if current_wood<float(clan.population) else 2
	if int(p.get("work_period",-1))==sim.Clock.work_period(sim):
		error="Ya has trabajado este turno. El siguiente empieza en seis horas del mundo."
	elif p.energy<15:
		error="Necesitas descansar antes de trabajar."
	elif current_wood+wood>1000.0:
		error="El clan no necesita más madera ahora."
	elif float(clan.food)-wage<float(clan.population)*0.5:
		error="El clan necesita conservar sus alimentos."
	elif sim.Districts.bag_size(sim)+wage>sim.Caravan.capacity(sim.s.districts)+0.00001:
		error="No queda espacio para las raciones en la mochila."
	return {"error":error,"wood":wood,"wage":wage,"stock":current_wood}

static func accept_work(sim,id: int,expected_wage: int,expected_wood: int) -> String:
	var quote=work_quote(sim,id)
	if not quote.error.is_empty():return quote.error
	if quote.wage!=expected_wage or quote.wood!=expected_wood:return "La oferta de trabajo ha cambiado. Consulta la nueva oferta."
	var p=sim.player();var clan=host(sim)
	clan.food-=quote.wage;clan.wood=quote.stock+quote.wood
	sim.s.districts.bag.food+=quote.wage
	p.energy=maxf(0,float(p.energy)-12);p.skills[1]=minf(20,float(p.skills[1])+0.18)
	p.work_period=sim.Clock.work_period(sim);p.last_manual_work=sim.s.month;sim.s.last_job=sim.s.month
	sim.guide_mark(sim.GUIDE_WORK)
	return "Trabajas para el clan: produces %d maderas y cobras %d raciones." % [quote.wood,quote.wage]

static func rest(sim) -> String:
	if not arrived(sim):return "Debes llegar al asentamiento antes de descansar."
	if sim.player().is_empty() or sim.player().health<=0 or bool(sim.s.get("game_over",false)):return "No puedes descansar ahora."
	var p=sim.player()
	if Vector2(p.x,p.y).distance_to(Vector2(26.5,40.5))>4.0:return "Acércate a la hoguera del asentamiento."
	if host(sim).population<=0 or host(sim).status=="war":return "No puedes descansar en este asentamiento."
	if int(p.get("rest_period",-1))==sim.Clock.work_period(sim):return "Ya has descansado este turno."
	if sim.s.districts.bag.food<1:return "Necesitas una ración de la mochila para descansar."
	sim.s.districts.bag.food-=1;p.rest_period=sim.Clock.work_period(sim);p.energy=minf(100,float(p.energy)+35)
	return "Descansas junto a la hoguera y consumes una ración."

static func valid(v,raw: Dictionary) -> bool:
	if not v is Dictionary or not raw.get("planet") is Dictionary:return false
	var planet=raw.planet;var target=v.get("target")
	if not target is String or target==planet.origin or not planet.regions.has(target):return false
	var region=planet.regions[target]
	if not region.known or not Checks.integer(v.get("clan")) or v.clan<0 or v.clan>=region.clans.size():return false
	if not region.clans[int(v.clan)].has("settlement"):return false
	if v.get("phase","") not in ["outbound","stay","returning"]:return false
	if not Checks.number(v.get("duration")) or v.duration<=0 or v.duration>MAX_DURATION or not Checks.number(v.get("remaining")) or v.remaining<0 or v.remaining>v.duration:return false
	return (v.remaining==0) if v.phase=="stay" else (v.remaining>0)
