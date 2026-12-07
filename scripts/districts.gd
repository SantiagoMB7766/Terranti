extends RefCounted
# Home remains the canonical simulation. Outskirts store terrain, wildlife and camps,
# while a single, existing character travels; NPCs and institutions stay at home.
const Caravan=preload("res://scripts/caravan.gd")
const Checks=preload("res://scripts/state_checks.gd")
const Fauna=preload("res://scripts/fauna.gd")
const Visit=preload("res://scripts/foreign_visit.gd")
const HOME="0:0"
const MAX_CELLS=63
const BAG_KEYS=["food","wood","stone","flint","hides","tools","weapons"]
const DIRECTIONS={"Norte":Vector2i(0,-1),"Sur":Vector2i(0,1),"Este":Vector2i(1,0),"Oeste":Vector2i(-1,0)}

static func empty_bag() -> Dictionary:
	var bag={}
	for key in BAG_KEYS:bag[key]=0.0
	return bag

static func ensure(sim):
	if not sim.s.has("districts"):
		sim.s.districts={"schema":1,"current":HOME,"cells":{},"actor":int(sim.s.player),"bag":empty_bag(),"return_pos":[sim.player().x,sim.player().y],"crossings":0}

static func outside(sim) -> bool:
	return sim.s.has("districts") and sim.s.districts.current!=HOME

static func coordinates(key: String) -> Vector2i:
	var parts=key.split(":")
	return Vector2i(int(parts[0]),int(parts[1]))

static func code(point: Vector2i) -> String:
	return "%d:%d" % [point.x,point.y]

static func key_valid(key) -> bool:
	if not key is String or key.length()>12:return false
	var parts=key.split(":")
	return parts.size()==2 and parts[0].is_valid_int() and parts[1].is_valid_int() and absi(int(parts[0]))<=1000 and absi(int(parts[1]))<=1000 and code(coordinates(key))==key

static func current(sim) -> String:
	return str(sim.s.get("districts",{}).get("current",HOME))

static func view_key(sim) -> String:
	return current(sim)+":"+str(Visit.state(sim).phase) if Visit.active(sim) else current(sim)

static func label(sim) -> String:
	if Visit.active(sim):
		var v=Visit.state(sim);var name_value=Visit.host(sim).name
		return str(name_value) if Visit.arrived(sim) else "%s · %.1f días restantes" % ["En viaje" if v.phase=="outbound" else "De regreso",float(v.remaining)/sim.Clock.DAY_SECONDS]
	if not outside(sim):return "Poblado de origen"
	return direction_name(current(sim))+" · "+str(sim.s.region.name)

static func direction_name(key: String) -> String:
	if key==HOME:return "Poblado de origen"
	var p=coordinates(key)
	var direction="norte" if p.y<0 else "sur" if p.y>0 else ""
	if p.x!=0:
		if p.y<0:direction="noreste" if p.x>0 else "noroeste"
		else:direction+=("este" if p.x>0 else "oeste")
	return "Comarca al "+direction

static func terrain(sim) -> Array:
	if Visit.active(sim):return Visit.layout(sim).terrain
	return sim.s.districts.cells[current(sim)].terrain if outside(sim) else sim.s.terrain

static func fauna(sim) -> Dictionary:
	if Visit.active(sim):return {"animals":[]}
	return sim.s.districts.cells[current(sim)].fauna if outside(sim) else sim.s.fauna

static func buildings(sim) -> Array:
	if Visit.active(sim):return []
	if not outside(sim):return sim.s.buildings
	var camp=sim.s.districts.cells[current(sim)].camp
	return [] if camp.is_empty() else [camp]

static func agents(sim) -> Array:
	if not outside(sim):return sim.s.agents
	var result=[sim.player()]
	for key in sim.s.districts.get("party",{}):
		var a=sim.person(int(key))
		if not a.is_empty():result.append(a)
	return result

static func navigation(sim) -> AStarGrid2D:
	if not outside(sim):return sim.nav
	var key=current(sim)
	if sim.district_nav_key!=key:
		var grid=AStarGrid2D.new();grid.region=Rect2i(0,0,sim.W,sim.H);grid.cell_size=Vector2.ONE
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES;grid.update()
		var tiles=terrain(sim)
		for y in range(sim.H):
			for x in range(sim.W):grid.set_point_solid(Vector2i(x,y),int(tiles[y*sim.W+x]) in [2,3])
		sim.district_nav=grid;sim.district_nav_key=key
	return sim.district_nav

static func walkable(sim,point: Vector2) -> bool:
	var cell=Vector2i(point.floor())
	return sim._inside(cell.x,cell.y) and not navigation(sim).is_point_solid(cell)

static func safe_point(sim,point: Vector2) -> Vector2:
	if walkable(sim,point):return point
	for radius in range(1,9):
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				var p=Vector2(Vector2i(point.floor())+Vector2i(x,y))+Vector2(0.5,0.5)
				if walkable(sim,p):return p
	return Vector2(32.5,22.5) if outside(sim) else sim._safe_spawn(sim.home(int(sim.player().house)))

static func _generate(sim,point: Vector2i) -> Dictionary:
	var random=RandomNumberGenerator.new();random.seed=int(sim.s.seed)^(point.x*73856093)^(point.y*19349663)
	var noise=FastNoiseLite.new();noise.seed=int(sim.s.seed)%2147483647;noise.frequency=0.055
	var tiles=[]
	for y in range(sim.H):
		for x in range(sim.W):
			var value=noise.get_noise_2d(x+point.x*sim.W,y+point.y*sim.H)
			var tile=1 if value>0.12 else 2 if value< -0.38 else 0
			# Continuous noise follows the world grid; open trails guarantee four exits.
			if absi(x-32)<=1 or absi(y-22)<=1:tile=0
			tiles.append(tile)
	var animals=[];var choices=Fauna.species(sim.s.region.lon,sim.s.region.lat,int(sim.s.era))
	for i in range(12):
		var x=random.randi_range(3,60);var y=random.randi_range(3,40);var species=str(choices[i%choices.size()])
		if int(tiles[y*sim.W+x]) in [2,3] or species=="crocodile":continue
		animals.append({"id":i+1,"species":species,"x":x+0.5,"y":y+0.5})
	return {"terrain":tiles,"fauna":{"animals":animals,"next_id":13,"last_spawn":int(sim.s.month)},"camp":{},"seed":int(random.seed)}

static func departure_error(sim,minimum_food: float=-1.0) -> String:
	var p=sim.player()
	if p.is_empty() or p.health<=0 or bool(sim.s.get("game_over",false)):return "No puedes viajar ahora."
	if p.age<16:return "Durante la regencia debes permanecer en el poblado."
	if sim.is_detained(int(p.id)):return "No puedes abandonar el territorio mientras estás en custodia."
	if int(p.raid)>0:return "Termina primero la campaña militar."
	if not outside(sim) and p.energy<10:return "Descansa antes de emprender el camino."
	var provisions=sim.Caravan.provisions(sim) if minimum_food<0 else minimum_food
	if not outside(sim) and float(sim.s.resources.food if sim.can_govern() else sim.s.personal_food)<provisions:return "Prepara %d alimentos para las provisiones de viaje." % int(provisions)
	return ""

static func cross(sim,direction: Vector2i) -> String:
	if Visit.active(sim):return "Usa la mochila y caminos para regresar al poblado."
	ensure(sim)
	if not direction in DIRECTIONS.values():return "Elige una salida del norte, sur, este u oeste."
	var error=departure_error(sim)
	if error.is_empty() and not outside(sim):error=sim.Caravan.ready(sim)
	if not error.is_empty():return error
	var p=sim.player();var pos=Vector2(p.x,p.y)
	if (direction.x<0 and pos.x>2) or (direction.x>0 and pos.x<sim.W-2) or (direction.y<0 and pos.y>2) or (direction.y>0 and pos.y<sim.H-2):return "Camina hasta ese borde antes de cruzar."
	var next=code(coordinates(current(sim))+direction);var state=sim.s.districts
	if not key_valid(next):return "Has alcanzado el límite de esta expedición."
	if next!=HOME and not state.cells.has(next) and state.cells.size()>=MAX_CELLS:return "Esta partida conserva 63 comarcas exteriores. Puedes volver a todas las que has visitado."
	if not outside(sim):
		sim.Caravan.depart(sim)
		state.return_pos=[p.x,p.y];state.actor=int(p.id);state.bag.food=sim.Caravan.provisions(sim)
		if sim.can_govern():sim.s.resources.food-=sim.Caravan.provisions(sim)
		else:sim.s.personal_food-=sim.Caravan.provisions(sim)
		for key in ["tools","weapons"]:
			var amount=minf(1.0,sim.Craft.amount(sim,int(p.house),key));state.bag[key]=amount;sim.Craft.add(sim,int(p.house),key,-amount)
	if next!=HOME and not state.cells.has(next):state.cells[next]=_generate(sim,coordinates(next))
	state.current=next;state.crossings+=1
	var entrance=Vector2(1.5 if direction.x>0 else sim.W-1.5 if direction.x<0 else pos.x,1.5 if direction.y>0 else sim.H-1.5 if direction.y<0 else pos.y)
	var safe=safe_point(sim,entrance);p.x=safe.x;p.y=safe.y;p.path=[];p.pi=0;p.task="Explorar" if next!=HOME else "Observar"
	sim.s.manual_action={};sim.s.dialogue.tensions.clear()
	sim.s.dialogue.get("orders",{}).clear()
	sim.Caravan.arrive(sim,next==HOME)
	if next==HOME:_unpack(sim);sim.log_event(p.name+" regresa de las comarcas al poblado.","world")
	else:
		var allowed=Fauna.species(sim.s.region.lon,sim.s.region.lat,int(sim.s.era))
		state.cells[next].fauna.animals=state.cells[next].fauna.animals.filter(func(a):return a.species in allowed)
	return "Llegas a "+label(sim)+(". Las provisiones y materiales se entregan una sola vez." if next==HOME else ". El poblado sigue trabajando; vigila tu mochila.")

static func _unpack(sim):
	var bag=sim.s.districts.bag
	for key in BAG_KEYS:
		if key=="food" and not sim.can_govern():sim.s.personal_food+=float(bag[key])
		else:sim.Craft.add(sim,int(sim.player().house),key,float(bag[key]))
	sim.s.districts.bag=empty_bag()

static func bag_size(sim) -> float:
	var total=0.0
	for n in sim.s.districts.bag.values():total+=float(n)
	return total

static func gather(sim,job: String,amount: float) -> String:
	if Visit.active(sim):return "No puedes extraer recursos de un asentamiento extranjero. Comercia con sus habitantes."
	if not outside(sim) or job not in ["food","wood","stone"] or not is_finite(amount) or amount<=0:return "No hay materiales que recoger."
	var bag=sim.s.districts.bag
	var collected=minf(amount,maxf(0,sim.Caravan.capacity(sim.s.districts)-bag_size(sim)));bag[job]+=collected
	if job=="stone" and bag_size(sim)<sim.Caravan.capacity(sim.s.districts):bag.flint+=minf(1,sim.Caravan.capacity(sim.s.districts)-bag_size(sim))
	return "Guardas %d unidades en la mochila · %d/%d. Se entregan al volver al poblado." % [int(collected),ceili(bag_size(sim)),int(sim.Caravan.capacity(sim.s.districts))]

static func feed(sim,person: Dictionary={}):
	var p=sim.player() if person.is_empty() else person;var bag=sim.s.districts.bag
	if int(p.id)==int(sim.s.player) and sim.s.districts.get("vehicle","foot")=="ox_cart" and bag.food>=1:bag.food-=1
	p.hunger=minf(100,float(p.hunger)+6)
	if bag.food>=1:bag.food-=1;p.hunger=maxf(0,float(p.hunger)-18)
	if p.hunger>90:p.health=maxf(0,float(p.health)-2)

static func camp(sim) -> String:
	if Visit.active(sim):return "No puedes construir en un asentamiento extranjero."
	if not outside(sim):return "Los campamentos de viaje se levantan en las comarcas exteriores."
	if sim.player().health<=0 or bool(sim.s.get("game_over",false)):return "No puedes acampar ahora."
	var p=sim.player();var cell=sim.s.districts.cells[current(sim)]
	if not cell.camp.is_empty():return "Esta comarca ya tiene un campamento. Puedes descansar junto a él."
	if sim.s.districts.bag.wood<6:return "Recoge 6 maderas para levantar el campamento."
	if not walkable(sim,Vector2(p.x,p.y)):return "Busca suelo firme para acampar."
	sim.s.districts.bag.wood-=6
	cell.camp={"id":int(sim.s.next_building),"kind":"camp","x":clampi(int(p.x),1,sim.W-3),"y":clampi(int(p.y),1,sim.H-3),"house":int(p.house),"progress":1.0};sim.s.next_building+=1
	var front=safe_point(sim,Vector2(cell.camp.x+0.5,cell.camp.y+2.5));p.x=front.x;p.y=front.y;sim.s.manual_action={}
	return "Levantas un campamento. Permanecerá aquí cuando regreses."

static func rest(sim) -> String:
	if Visit.active(sim):return Visit.rest(sim)
	if not outside(sim) or sim.player().health<=0 or bool(sim.s.get("game_over",false)):return "No puedes descansar ahora."
	var p=sim.player();var camp_value=sim.s.districts.cells[current(sim)].camp
	if camp_value.is_empty() or Vector2(p.x,p.y).distance_to(Vector2(camp_value.x,camp_value.y))>4:return "Acércate a un campamento de esta comarca para descansar."
	if int(p.get("rest_period",-1))==sim.Clock.work_period(sim):return "Ya has descansado este turno."
	if sim.s.districts.bag.food<1:return "Necesitas una ración de la mochila para descansar."
	sim.s.districts.bag.food-=1;p.rest_period=sim.Clock.work_period(sim);p.energy=minf(100,float(p.energy)+35)
	return "Descansas en el campamento y consumes una ración."

static func reconcile(sim):
	if not sim.s.has("districts"):return
	if int(sim.s.districts.actor)==int(sim.s.player):return
	if not outside(sim):
		for key in sim.s.districts.get("party",{}):
			var companion=sim.person(int(key))
			if not companion.is_empty():companion.next_think=0
		sim.s.districts.party={};sim.s.dialogue.orders.clear();sim.s.dialogue.tensions.clear();sim.s.dialogue.gifts.clear()
		sim.s.districts.actor=int(sim.s.player);return
	# A successor stays at their own home; the old traveller's pack is not duplicated.
	var former=sim.person(int(sim.s.districts.actor))
	if not former.is_empty() and former.health>0:
		var point=sim._safe_spawn(Vector2(sim.s.districts.return_pos[0],sim.s.districts.return_pos[1]));former.x=point.x;former.y=point.y
	sim.Caravan.arrive(sim,true);sim.s.districts.party={}
	sim.s.dialogue.orders.clear();sim.s.dialogue.tensions.clear();sim.s.dialogue.gifts.clear()
	sim.s.districts.erase("visit");sim.s.districts.current=HOME;sim.s.districts.actor=int(sim.s.player);sim.s.districts.bag=empty_bag();sim.s.manual_action={}
	sim.log_event("La historia continúa con "+sim.player().name+" en el poblado. La expedición del anterior personaje termina.","succession")

static func valid(value,raw) -> bool:
	if not value is Dictionary or value.get("schema",0)!=1 or (value.get("current")!=Visit.KEY and not key_valid(value.get("current"))) or not value.get("cells") is Dictionary or value.cells.size()>MAX_CELLS:return false
	if value.current==Visit.KEY:
		if not Visit.valid(value.get("visit"),raw):return false
	elif value.has("visit") or (value.current!=HOME and not value.cells.has(value.current)):return false
	if not Checks.integer(value.get("actor")) or value.actor<1 or (value.current!=HOME and value.actor!=raw.player) or not Checks.integer(value.get("crossings")) or value.crossings<0:return false
	if not value.get("return_pos") is Array or value.return_pos.size()!=2:return false
	if not Checks.number(value.return_pos[0]) or not Checks.number(value.return_pos[1]) or value.return_pos[0]<0 or value.return_pos[0]>=64 or value.return_pos[1]<0 or value.return_pos[1]>=44:return false
	if not value.get("bag") is Dictionary or value.bag.size()!=BAG_KEYS.size():return false
	var total=0.0
	for key in BAG_KEYS:
		if not Checks.number(value.bag.get(key)) or value.bag[key]<0:return false
		total+=value.bag[key]
	if not Caravan.valid(value,raw):return false
	if total>Caravan.capacity(value)+0.00001 or (value.current==HOME and total>0):return false
	var ids={}
	for b in raw.buildings:ids[int(b.id)]=true
	for key in value.cells:
		if not key_valid(key) or key==HOME:return false
		var cell=value.cells[key]
		if not cell is Dictionary or not cell.get("terrain") is Array or cell.terrain.size()!=64*44 or not Fauna.valid(cell.get("fauna")) or not cell.get("camp") is Dictionary or not Checks.integer(cell.get("seed")):return false
		for tile in cell.terrain:
			if not Checks.integer(tile) or tile<0 or tile>3:return false
		var b=cell.camp
		if b.is_empty():continue
		if b.get("kind","")!="camp" or b.get("progress",0)!=1:return false
		for k in ["id","house","x","y"]:
			if not Checks.integer(b.get(k)):return false
		if b.id<1 or b.id>=raw.next_building or ids.has(int(b.id)) or b.house<1 or b.house>raw.families.size() or b.x<1 or b.x>=62 or b.y<1 or b.y>=42:return false
		ids[int(b.id)]=true
	return true
