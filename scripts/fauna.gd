extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Craft=preload("res://scripts/crafting.gd")
const SPECIES={
	"ox":{"name":"Buey de tiro","color":"9d8061","food":8,"hide":3,"shape":"boar"},
	"bird":{"name":"Ave silvestre","color":"b8b5a0","food":1,"hide":0,"shape":"bird"},
	"deer":{"name":"Ciervo","color":"b58c61","food":7,"hide":2,"shape":"deer"},
	"boar":{"name":"Jabalí","color":"786b54","food":6,"hide":2,"shape":"boar"},
	"wolf":{"name":"Lobo","color":"9d9e90","food":3,"hide":2,"shape":"wolf"},
	"reindeer":{"name":"Reno","color":"b0a38a","food":7,"hide":3,"shape":"deer"},
	"mammoth":{"name":"Mamut","color":"806348","food":18,"hide":6,"shape":"elephant"},
	"gazelle":{"name":"Gacela","color":"c4aa78","food":5,"hide":1,"shape":"deer"},
	"crocodile":{"name":"Cocodrilo del Nilo","color":"68815e","food":5,"hide":3,"shape":"croc"},
	"elephant":{"name":"Elefante","color":"9a9b8b","food":16,"hide":5,"shape":"elephant"},
	"bison":{"name":"Bisonte","color":"7d6048","food":12,"hide":4,"shape":"boar"},
	"llama":{"name":"Guanaco","color":"b9a078","food":7,"hide":2,"shape":"deer"},
	"kangaroo":{"name":"Canguro","color":"b18c68","food":5,"hide":2,"shape":"kangaroo"}}
static var textures={}
# Simplified husbandry: these wild species may join an aggregate herd.
const DOMESTICABLE=["boar","reindeer","llama"]
const TAME_GRAIN=3
const TAME_ENERGY=20

static func tame_error(sim,id: int,require_near: bool=true) -> String:
	var p=sim.player()
	if p.is_empty() or p.health<=0 or p.age<16 or bool(sim.s.get("game_over",false)) or not sim.can_govern() or sim.Districts.outside(sim):return "Debes ser un gobernante adulto en tu poblado para domesticar."
	var house=int(p.house)
	if sim.era_for(house)<2:return "La domesticación se desbloquea con la agricultura."
	var animal={}
	for entry in sim.visible_fauna().animals:
		if int(entry.id)==id:animal=entry;break
	if animal.is_empty():return "El animal ya no está aquí."
	if animal.species not in DOMESTICABLE:return "Esta especie no se puede incorporar al rebaño."
	if Craft.herd_count(sim,house)>=Craft.herd_capacity(sim,house):return "Necesitas espacio libre en un cercado de ganado terminado."
	if not sim.s.get("manual_action",{}).is_empty():return "Termina el trabajo actual antes de domesticar."
	if int(p.get("work_period",-1))==sim.Clock.work_period(sim):return "Ya has trabajado este turno. El siguiente empieza en seis horas del mundo."
	if p.energy<TAME_ENERGY or Craft.amount(sim,house,"grain")<TAME_GRAIN:return "Necesitas 20 de energía y 3 de grano para domesticar."
	if require_near and Vector2(p.x,p.y).distance_squared_to(Vector2(animal.x,animal.y))>9:return "Acércate al animal antes de domesticar."
	return ""

static func tame(sim,id: int) -> String:
	var error=tame_error(sim,id)
	if not error.is_empty():return error
	var p=sim.player();var house=int(p.house)
	var animals=sim.visible_fauna().animals
	for animal in animals:
		if int(animal.id)!=id:continue
		Craft.set_herd(sim,house,Craft.herd_count(sim,house)+1)
		Craft.add(sim,house,"grain",-TAME_GRAIN);p.energy-=TAME_ENERGY
		p.work_period=sim.Clock.work_period(sim);p.last_manual_work=sim.s.month;sim.s.last_job=sim.s.month
		p.skills[0]=minf(20,float(p.skills[0])+0.18)
		animals.erase(animal);sim.guide_mark(sim.GUIDE_WORK)
		return "Incorporas un animal silvestre al rebaño."
	return "El animal ya no está aquí."

static func species(lon: float,lat: float,era: int) -> Array:
	var result=["bird"]
	if lon>110 and lon<155 and lat< -10 and lat> -44:result=["kangaroo"]
	elif lon< -30:
		result=["reindeer","wolf"] if lat>55 else ["bison","wolf","deer"] if lat>27 else ["llama"] if lat< -20 and lon< -66 or lat< -8 and lon> -80 and lon< -68 else ["deer"]
	elif lon> -18 and lon<43 and lat<24 and lat> -35:
		result=["gazelle","elephant"] if lat<16 else ["gazelle"]
		if lon>27 and lon<38 and lat<23 and lat> -5:result.append("crocodile")
	elif lon> -12 and lon<145 and lat>=30 and lat<=55:result=["deer","boar","wolf"]
	elif absf(lat)>55 and lat>0:result=["reindeer","wolf"]
	if era<=1 and lat>48 and lon> -12 and lon<145:result.append("mammoth")
	return result

static func ensure(sim):
	if sim.s.has("fauna"):return
	sim.s.fauna={"animals":[],"next_id":1,"last_spawn":int(sim.s.month)}
	var random=RandomNumberGenerator.new();random.seed=int(sim.s.seed)^48637
	var options=species(sim.s.region.lon,sim.s.region.lat,int(sim.s.era))
	for i in range(16):
		var p=Vector2(random.randf_range(3,60),random.randf_range(3,40))
		if not sim.walkable(p) or p.distance_to(sim.home())<6:continue
		var kind=str(options[i%options.size()])
		if kind=="crocodile":
			p=Craft.water_access(sim,p)
			if p.x<0:continue
		sim.s.fauna.animals.append({"id":int(sim.s.fauna.next_id),"species":kind,"x":p.x,"y":p.y});sim.s.fauna.next_id+=1

static func valid(v) -> bool:
	if not v is Dictionary or not v.get("animals") is Array or v.animals.size()>32:return false
	for k in ["next_id","last_spawn"]:
		var n=v.get(k)
		if not Checks.number(n) or n<0 or n!=floorf(n):return false
	var ids={}
	for a in v.animals:
		if not a is Dictionary or not SPECIES.has(str(a.get("species",""))):return false
		for k in ["id","x","y"]:
			var n=a.get(k)
			if not Checks.number(n):return false
		if a.id<1 or a.id>=v.next_id or a.id!=floorf(a.id) or ids.has(int(a.id)) or a.x<0 or a.x>=64 or a.y<0 or a.y>=44:return false
		ids[int(a.id)]=true
	return true

# A hunter needs to reach a cell within range, not stand on the animal.
# Plan all candidates together so a nearer unreachable animal cannot hide
# a farther reachable one. A* is used only for the chosen walk.
static func approach(sim,id: int=0) -> Dictionary:
	var p=sim.player()
	if p.is_empty() or p.health<=0 or sim.Districts.Visit.active(sim):return {}
	var origin=Vector2(p.x,p.y)
	var goals={};var nearby={};var near_distance=INF
	for a in sim.visible_fauna().animals:
		if id>0 and int(a.id)!=id:continue
		var point=Vector2(a.x,a.y)
		var distance=origin.distance_squared_to(point)
		if distance<=9 and (distance<near_distance or (distance==near_distance and int(a.id)<int(nearby.get("id",0)))):
			nearby={"id":int(a.id),"point":origin};near_distance=distance
		var cell=Vector2i(point.floor())
		for y in range(cell.y-3,cell.y+4):
			for x in range(cell.x-3,cell.x+4):
				if not sim._inside(x,y):continue
				var candidate=Vector2i(x,y)
				var d=(Vector2(candidate)+Vector2(0.5,0.5)).distance_squared_to(point)
				if d>9:continue
				var previous=goals.get(candidate,{})
				if previous.is_empty() or d<float(previous.distance) or (d==float(previous.distance) and int(a.id)<int(previous.id)):
					goals[candidate]={"id":int(a.id),"distance":d}
	if not nearby.is_empty():return nearby
	if goals.is_empty():return {}
	var target=sim.Manual.nearest_walkable(sim,func(cell):return goals.has(cell))
	if target.x<0:return {}
	return {"id":int(goals[Vector2i(target.floor())].id),"point":target}

static func hunt_error(sim,id: int,require_near: bool=true) -> String:
	var p=sim.player()
	if p.is_empty() or p.age<16:return "Necesitas un personaje adulto para cazar."
	if p.health<=0 or bool(sim.s.get("game_over",false)) or sim.Districts.Visit.active(sim):return "No puedes cazar ahora."
	if not sim.s.get("manual_action",{}).is_empty():return "Termina el trabajo actual antes de cazar."
	var roaming=sim.Districts.outside(sim)
	for a in sim.visible_fauna().animals:
		if int(a.id)!=id:continue
		if require_near and Vector2(a.x,a.y).distance_squared_to(Vector2(p.x,p.y))>9:return "Acércate al animal antes de cazar."
		var equipment=float(sim.s.districts.bag.weapons) if roaming else Craft.amount(sim,int(p.house),"weapons")
		if p.energy<18 or equipment<1:return "Necesitas 18 de energía y una pieza de equipo en la mochila." if roaming else "Necesitas 18 de energía y una pieza de equipo del taller."
		var kind=SPECIES[a.species]
		if roaming and sim.Districts.bag_size(sim)-1+kind.food+kind.hide>sim.Caravan.capacity(sim.s.districts):return "La mochila no tiene espacio para esta caza. Vuelve al poblado o consume provisiones."
		return ""
	return "El animal ya no está aquí."

static func hunt(sim,id: int) -> String:
	var error=hunt_error(sim,id)
	if not error.is_empty():return error
	var p=sim.player();var roaming=sim.Districts.outside(sim);var animals=sim.visible_fauna().animals
	for a in animals:
		if int(a.id)!=id:continue
		var kind=SPECIES[a.species]
		p.energy-=18
		if roaming:sim.s.districts.bag.weapons-=1;sim.s.districts.bag.food+=kind.food;sim.s.districts.bag.hides+=kind.hide
		else:Craft.add(sim,int(p.house),"weapons",-1);Craft.add(sim,int(p.house),"food",kind.food);Craft.add(sim,int(p.house),"hides",kind.hide)
		animals.erase(a);sim.guide_mark(sim.GUIDE_WORK)
		return "La caza aporta %d alimentos y %d pieles. Se consume una pieza de equipo." % [kind.food,kind.hide]
	return "El animal ya no está aquí."

static func month(sim):
	ensure(sim);var allowed=species(sim.s.region.lon,sim.s.region.lat,int(sim.s.era))
	sim.s.fauna.animals=sim.s.fauna.animals.filter(func(a):return a.species in allowed)
	if sim.s.fauna.animals.size()<12 and int(sim.s.month)>int(sim.s.fauna.last_spawn):
		var p=sim._safe_spawn(Vector2(sim.rng.randf_range(3,60),sim.rng.randf_range(3,40)))
		sim.s.fauna.animals.append({"id":int(sim.s.fauna.next_id),"species":allowed[sim.rng.randi_range(0,allowed.size()-1)],"x":p.x,"y":p.y});sim.s.fauna.next_id+=1
	sim.s.fauna.last_spawn=int(sim.s.month)

static func texture(id: String) -> Texture2D:
	if textures.has(id):return textures[id]
	var a=SPECIES[id];var im=Image.create(32,24,false,Image.FORMAT_RGBA8);im.fill(Color.TRANSPARENT);var c=Color(a.color)
	im.fill_rect(Rect2i(7,10,18,9),c);im.fill_rect(Rect2i(22,7,8,8),c.lightened(0.08));im.fill_rect(Rect2i(27,9,1,2),Color("282f29"))
	for x in [9,21]:im.fill_rect(Rect2i(x,18,3,5),c.darkened(0.24))
	im.fill_rect(Rect2i(4,11,4,3),c.darkened(0.1))
	match a.shape:
		"deer":
			im.fill_rect(Rect2i(24,4,2,6),c.darkened(0.3));im.fill_rect(Rect2i(23,3,5,2),c.darkened(0.3));im.fill_rect(Rect2i(25,1,1,4),c.darkened(0.3))
		"wolf":im.fill_rect(Rect2i(23,4,3,5),c);im.fill_rect(Rect2i(3,10,5,6),c)
		"elephant":
			im.fill_rect(Rect2i(5,5,21,13),c);im.fill_rect(Rect2i(27,10,3,12),c);im.fill_rect(Rect2i(23,8,4,8),c.darkened(0.14));im.fill_rect(Rect2i(26,15,2,4),Color("dfd2ac"))
		"bird":
			im.fill(Color.TRANSPARENT);im.fill_rect(Rect2i(11,12,12,7),c);im.fill_rect(Rect2i(20,8,5,8),c);im.fill_rect(Rect2i(24,11,4,2),Color("c6a06c"));im.fill_rect(Rect2i(14,19,1,4),Color("776747"));im.fill_rect(Rect2i(20,19,1,4),Color("776747"))
		"croc":
			im.fill(Color.TRANSPARENT);im.fill_rect(Rect2i(5,14,22,6),c);im.fill_rect(Rect2i(24,13,8,4),c);im.fill_rect(Rect2i(1,16,8,2),c)
			for x in [9,21]:im.fill_rect(Rect2i(x,18,5,4),c.darkened(0.2))
		"kangaroo":im.fill_rect(Rect2i(18,6,7,14),c);im.fill_rect(Rect2i(23,1,2,9),c);im.fill_rect(Rect2i(4,18,14,3),c)
	textures[id]=ImageTexture.create_from_image(im);return textures[id]
