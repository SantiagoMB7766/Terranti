extends RefCounted
const Caravan=preload("res://scripts/caravan.gd")
const Land=preload("res://scripts/land_use.gd")
const Checks=preload("res://scripts/state_checks.gd")
const Districts=preload("res://scripts/districts.gd")

const Research=preload("res://scripts/research.gd")
const Manual=preload("res://scripts/manual_work.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Planet=preload("res://scripts/planet.gd")
const Dialogue=preload("res://scripts/social_dialogue.gd")
const Fauna=preload("res://scripts/fauna.gd")

const Catalog=preload("res://scripts/history_catalog.gd")
const Craft=preload("res://scripts/crafting.gd")
const Civ=preload("res://scripts/civilization.gd")
const Society=preload("res://scripts/society.gd")
const Frontiers=preload("res://scripts/frontiers.gd")

const Portrait = preload("res://scripts/portrait.gd")
const Geo = preload("res://scripts/geography.gd")
const Mind = preload("res://scripts/citizen_mind.gd")
const ClanMind = preload("res://scripts/clan_mind.gd")
const W = 64
const H = 44
const TILE = 28
const YEAR = 12
const NAMES = ["Ari","Nora","Elio","Lía","Gael","Vera","Milo","Iris","Eira","Teo","Ada","Dara","Ilan","Sira","Nilo","Mara","Aren","Yara","Oren","Aina","Nael","Cira","Duna","Lior","Alda","Taro","Elara"]
const HOUSES = ["los Sauces","la Bruma","el Alba","las Encinas","el Ámbar","el Río","las Rocas","la Luna"]
const TASKS = ["Recolectar","Cortar madera","Extraer piedra","Cultivar","Construir","Investigar","Vigilar","Descansar","Conversar","Comer","Aprender","Defender","Huir"]
const ERAS = Civ.ERAS
const NAMES_M = ["Ari", "Elio", "Gael", "Milo", "Teo", "Ilan", "Nilo", "Aren", "Oren", "Nael", "Lior", "Taro"]
const NAMES_F = ["Nora", "Lía", "Vera", "Iris", "Eira", "Ada", "Dara", "Sira", "Mara", "Yara", "Aina", "Cira", "Duna", "Alda", "Elara"]
const ERA_KNOWLEDGE = Civ.KNOWLEDGE
const ERA_MIN_YEARS = Civ.YEARS
var rng = RandomNumberGenerator.new()
var s = {}
var nav = AStarGrid2D.new()
var movement_time = 0.0
var combat_clock = 0.0
const COMBAT_INTERVAL=0.7
const COMBAT_EPSILON=0.000000001
var resource_cache = {}
var water_access_cells=PackedInt32Array()
var navigation_components=PackedInt32Array()
const NAV_CARDINAL=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var road_cells = {}
var spatial = {}
var step_people = {}
var spatial_active = false
var planet_network_key=""
var planet_network_cache={}
var visit_layout_key=""
var visit_layout_cache={}
var district_nav_key=""
var district_nav: AStarGrid2D
const ECON_KEYS = ["food","wood","stone","knowledge"]
const GUIDE_WALK = 1
const GUIDE_TALK = 2
const GUIDE_WORK = 4
const GUIDE_BUILD = 8
const GUIDE_ALL = 15
const CIVIL_JOBS = ["Recolector","Leñador","Cantero","Agricultor","Constructor","Sabio","Cazador","Vigilante","Bombero","Sanador","Artesano","Maestro","Ingeniero","Investigador","Pescador","Pastor","Minero"]

func create(clan: String, king_name: String, look: Dictionary, lon: float, lat: float, difficulty: int = 1, seed_value: int = 724187) -> Dictionary:
	rng.seed = seed_value
	movement_time=0.0;combat_clock=0.0;spatial_active=false;spatial.clear();step_people.clear();road_cells.clear()
	var region = Geo.describe(lon,lat)
	s = {"format":"genesis-linajes","version":1,"seed":seed_value,"rng":0,"month":0,"chapter":1,"region":region,"difficulty":difficulty,"clan":clan.strip_edges().left(32),"player":1,"house":1,"next_id":1,"next_building":1,"terrain":[],"agents":[],"buildings":[],"families":[],"relations":[],"events":[],"memorial":[],"resources":{"food":100.0,"wood":75.0,"stone":40.0,"knowledge":0.0},"legitimacy":75.0,"heir":0,"era":0,"pending":{},"next_event":3,"last_coup":-99,"stats":{"births":0,"deaths":0,"decisions":0,"succession":0,"battles":0},"objective":posmod(seed_value,5),"milestones":0,"tax_level":1,"last_tax_change":-12,"personal_food":0.0,"last_job":-1,"tutorial":true,"exiled":false,"support":0.0,"ruler":1,"war_order":"Avanzar","campaign_target":0,"last_training":-12,"completed_objectives":[],"social":{},"requests":{},"last_wage":-1}
	s["guide_flags"]=0
	s["guide_lessons"]=0
	s["onboarding_seen"]=false
	s["saved_at"]=0
	s["game_over"]=false
	s["game_over_reason"]=""
	s["regent"]=0
	if s.clan.is_empty(): s.clan = "Clan del Alba"
	var terrain_noise = FastNoiseLite.new()
	terrain_noise.seed = seed_value
	terrain_noise.frequency = 0.055
	for y in range(H):
		for x in range(W):
			var noise = terrain_noise.get_noise_2d(x,y)
			var t = 0
			if noise > 0.22: t = 1
			if noise < -0.46: t = 2
			if x < 3 or y < 3 or x > W-4 or y > H-4: t = 1 if noise > -0.1 else 0
			# A river provides local resources; this is a playable region, not a satellite reconstruction.
			if absf(x - (46 + sin(y*0.16)*3)) < 1.5: t = 3
			if Vector2(x-20,y-23).length() < 7: t = 0
			s.terrain.append(t)
	s.families = [{"id":1,"name":s.clan,"color":"d6bd79","leader":1,"status":"player"}]
	for i in range(2):
		s.families.append({"id":i+2,"name":"Clan de " + HOUSES[rng.randi_range(0,HOUSES.size()-1)],"color":["a4a2d1","8ebaaa"][i],"leader":0,"status":"independent"})
		s.relations.append({"house":i+2,"opinion":15.0+rng.randf()*30.0,"status":"peace","grievance":0.0,"tribute":0,"captured":false})
	generate_building("hearth",20,23,1)
	generate_building("tent",17,20,1)
	generate_building("tent",22,20,1)
	generate_building("store",24,23,1)
	generate_building("toolbench",17,26,1)
	for x in range(18,24):generate_building("road",x,24,1)
	for i in range(2):
		var cx = 12 if i == 0 else 53
		var cy = 9 if i == 0 else 33
		generate_building("camp",cx,cy,i+2)
		for yy in range(cy-3,cy+4):
			for xx in range(cx-3,cx+4):
				if _inside(xx,yy): s.terrain[yy*W+xx] = 0
	# Nearby resources keep each independent settlement able to sustain its own production.
	for center in [Vector2i(12,9),Vector2i(53,33)]:
		for dy in range(2):
			for dx in range(2):
				var ore=center+Vector2i(5+dx,2+dy);var pond=center+Vector2i(4+dx,-4+dy)
				if _inside(ore.x,ore.y):s.terrain[ore.y*W+ore.x]=2
				if _inside(pond.x,pond.y):s.terrain[pond.y*W+pond.x]=3
	# A shallow crossing keeps both riverbanks reachable.
	for xx in range(40,51):
		for yy in [22,23,24]:s.terrain[yy*W+xx]=0
	# Nearby resources make every starting biome playable.
	for yy in range(25,28):
		for xx in range(28,31):s.terrain[yy*W+xx]=2
	for yy in range(17,20):
		for xx in range(14,17):s.terrain[yy*W+xx]=1
	for y in range(17,20):
		for x in range(31,34):s.terrain[y*W+x]=3
	_rebuild_nav()
	var king = _person(1,32.0,"Gobernante",Vector2(20.5,24.5))
	king.name = king_name.strip_edges().left(32) if not king_name.strip_edges().is_empty() else "Aren"
	king.look = look.duplicate(true)
	king.royal = true
	king.skills = [2.0,2.0,2.0,2.0]
	var partner = _person(1,30.0,"Recolector",Vector2(19.0,24.0))
	partner.look.gender=1-int(king.look.get("gender",0))
	partner.look.beard=0 if int(partner.look.gender)==1 else int(partner.look.beard)
	var family_names=NAMES_F if int(partner.look.gender)==1 else NAMES_M
	partner.name=family_names[rng.randi_range(0,family_names.size()-1)]
	king.partner = partner.id; partner.partner = king.id
	partner.royal = true
	var child1 = _person(1,12.0,"Aprendiz",Vector2(20.0,25.0))
	var child2 = _person(1,8.0,"Aprendiz",Vector2(21.0,25.0))
	for child in [child1,child2]:
		child.parents = [king.id,partner.id]; child.royal = true; child.generation = 2
		child.look.skin = look.skin
	king.children = [child1.id,child2.id]; partner.children = king.children.duplicate()
	s.heir = child1.id
	for i in range(12):
		_person(1,18+rng.randf()*30,["Recolector","Leñador","Cantero","Cazador","Constructor","Artesano","Sabio","Guardián"][i%8],Vector2(17+rng.randf()*9,21+rng.randf()*8))
	for family in s.families:
		if family.id == 1: continue
		var pos = home(family.id)
		var leader = _person(family.id,30+rng.randf()*16,"Gobernante",pos+Vector2(1,1))
		leader.royal = true; family.leader = leader.id
		for i in range(5): _person(family.id,19+rng.randf()*20,"Guardián" if i<3 else "Recolector",pos+Vector2(rng.randf_range(-2,2),rng.randf_range(-2,2)))
	log_event("El " + s.clan + " enciende su primera hoguera en " + region.name + ".", "world")
	log_event("Tu familia y tus vecinos tienen su propia identidad. Tú decides cómo gobernar.", "world")
	_init_economy()
	Civ.ensure(self);Craft.ensure(self);Society.ensure(self);Frontiers.ensure(self);Clock.ensure(self);Dialogue.ensure(self);Planet.ensure(self);Fauna.ensure(self);Research.ensure(self)
	Craft.add(self,1,"weapons",1)
	Districts.ensure(self);Caravan.ensure(self);district_nav_key="";visit_layout_key="";visit_layout_cache={}
	_rebuild_roads()
	for a in s.agents: _decide(a)
	s.rng = str(rng.state)
	return s

func _person(house: int, age: float, role: String, pos: Vector2) -> Dictionary:
	pos=_safe_spawn(pos)
	var id = int(s.next_id); s.next_id += 1
	var appearance = Portrait.generated(rng,house-1)
	var possible_names = NAMES_F if int(appearance.get("gender",0))==1 else NAMES_M
	var a = {"id":id,"name":possible_names[rng.randi_range(0,possible_names.size()-1)],"house":house,"age":age,"role":role,"look":appearance,"x":pos.x,"y":pos.y,"health":100.0,"hunger":rng.randf_range(8,30),"energy":rng.randf_range(65,100),"mood":rng.randf_range(65,85),"loyalty":rng.randf_range(60,95),"traits":[rng.randf(),rng.randf(),rng.randf(),rng.randf()],"skills":[rng.randf()*2,rng.randf()*2,rng.randf()*2,rng.randf()*2],"parents":[],"children":[],"partner":0,"royal":false,"generation":1,"task":"Observar","reason":"Conoce su entorno.","target":[pos.x,pos.y],"path":[],"pi":0,"carry":{"food":0.0,"wood":0.0,"stone":0.0},"work":0.0,"memories":[],"next_think":0.0,"thoughts":[],"friend":0,"last_birth":-60,"last_talk":-1,"raid":0,"morale":80.0+rng.randf()*20.0,"equipment":0,"former_role":"Recolector","ambition":rng.randf(),"bond":rng.randf_range(35,65)}
	a["mind"]=Mind.fresh(a, int(s.month))
	s.agents.append(a)
	if spatial_active:step_people[id]=a
	return a

func _safe_spawn(pos: Vector2) -> Vector2:
	if walkable(pos):return pos
	var cell=Vector2i(pos.floor())
	for radius in range(1,8):
		for dy in range(-radius,radius+1):
			for dx in range(-radius,radius+1):
				var candidate=Vector2(cell+Vector2i(dx,dy))+Vector2(0.5,0.5)
				if walkable(candidate):return candidate
	return Vector2(20.5,24.5)

func _inside(x: int, y: int) -> bool: return x>=0 and y>=0 and x<W and y<H

func _rebuild_nav():
	resource_cache.clear();water_access_cells.clear();navigation_components.clear()
	nav.region = Rect2i(0,0,W,H)
	nav.cell_size = Vector2.ONE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in range(H):
		for x in range(W): nav.set_point_solid(Vector2i(x,y),int(s.terrain[y*W+x]) == 3 or int(s.terrain[y*W+x]) == 2)

	for wall in s.buildings:
		if wall.kind=="wall" and wall.progress>=1:nav.set_point_solid(Vector2i(wall.x,wall.y),true)

func home(house: int = 1) -> Vector2:
	for b in s.buildings:
		if int(b.house)==house and b.kind in ["hearth","camp"]: return Vector2(b.x+0.5,b.y+1.5)
	return Vector2(20.5,24.5)

func person(id: int) -> Dictionary:
	if spatial_active:return step_people.get(id,{})
	for a in s.get("agents",[]):
		if int(a.id)==id: return a
	return {}

func player() -> Dictionary: return person(int(s.get("player",0)))

func can_govern() -> bool:
	return not s.is_empty() and not bool(s.get("exiled",false)) and not bool(s.get("game_over",false))

func guide_mark(flag: int):
	if not s.is_empty():s["guide_flags"]=int(s.get("guide_flags",0)) | (flag & GUIDE_ALL)

func guide_count() -> int:
	var count=0
	for flag in [GUIDE_WALK,GUIDE_TALK,GUIDE_WORK,GUIDE_BUILD]:
		if (int(s.get("guide_flags",0)) & flag)!=0:count+=1
	return count

func settlement_report() -> Dictionary:
	var residents=0;var adults=0;var guards=0;var hungry=0;var builders=0;var works=0;var homes=0
	for a in s.agents:
		if a.house!=s.house or a.health<=0:continue
		residents+=1
		if a.age>=16:adults+=1
		if a.role=="Guardián":guards+=1
		if a.hunger>=65:hungry+=1
		if a.role=="Constructor" and a.age>=16:builders+=1
	for b in s.buildings:
		if b.house!=s.house:continue
		if b.progress<1:works+=1
		elif b.kind=="tent":homes+=1
	return {"residents":residents,"adults":adults,"guards":guards,"hungry":hungry,"builders":builders,"works":works,"capacity":8+homes*8}

func objective_description() -> String:
	if s.get("completed_objectives",[]).size()>=5:return "Todas las metas iniciales completadas"
	match int(s.get("objective",0)):
		0:return "Construye cuatro viviendas"
		1:return "Traza doce tramos de camino"
		2:return "Levanta una leñadora y una cantera"
		3:return "Firma acuerdos con los dos clanes vecinos"
		4:return "Forma a un heredero hasta la edad adulta"
	return "Cuida de tu clan"

func objective_progress() -> String:
	if s.get("completed_objectives",[]).size()>=5:return "5/5"
	match int(s.get("objective",0)):
		0:return "%d/4 viviendas" % mini(4,_built_count("tent",int(s.house)))
		1:return "%d/12 caminos" % mini(12,_built_count("road",int(s.house)))
		2:return "%d/2 instalaciones" % (mini(1,_built_count("woodcamp",int(s.house)))+mini(1,_built_count("quarry",int(s.house))))
		3:
			var count=0
			for r in s.relations:
				if r.status=="trade":count+=1
			return "%d/2 acuerdos" % mini(2,count)
		4:return "En formación" if eligible_heirs().is_empty() else "Listo"
	return ""

func _objective_complete() -> bool:
	match int(s.get("objective",0)):
		0:return _built_count("tent",int(s.house))>=4
		1:return _built_count("road",int(s.house))>=12
		2:return _built_count("woodcamp",int(s.house))>=1 and _built_count("quarry",int(s.house))>=1
		3:
			var count=0
			for r in s.relations:
				if r.status=="trade":count+=1
			return count>=2
		4:return not eligible_heirs().is_empty()
	return false

func _check_objective():
	if not _objective_complete() or int(s.objective) in s.completed_objectives:return
	var finished=objective_description()
	s.milestones=int(s.get("milestones",0))+1
	s.legitimacy=minf(100,float(s.legitimacy)+6)
	s.resources.knowledge+=35
	s.completed_objectives.append(int(s.objective))
	var remaining=[]
	for i in range(5):
		if i not in s.completed_objectives:remaining.append(i)
	if not remaining.is_empty():s.objective=remaining[rng.randi_range(0,remaining.size()-1)]
	log_event("El clan cumple una meta: "+finished+". La gente celebra el avance.","objective")

func set_tax(level: int) -> String:
	if not can_govern():return "Ya no controlas el reparto de los recursos."
	if level<0 or level>2:return "Política desconocida."
	if level==int(s.tax_level):return "Ese reparto ya está en vigor."
	if int(s.get("last_tax_change",-12))+12>int(s.month):return "Debes mantener el reparto al menos durante un año."
	s.tax_level=level;s.last_tax_change=s.month
	var policy=["Solidario","Equilibrado","Exigente"][level]
	log_event("El consejo aprueba un reparto "+policy.to_lower()+".","politics")
	return "Nueva política: "+policy+". Sus efectos se aplican cada mes."

func citizen_work(job: String) -> String:
	# Compatibility API for scripts; the player interface starts a timed action.
	return Manual.apply(self,job)

func help_construction() -> String:
	if Districts.outside(self):return "Regresa al poblado para ayudar en sus obras. En las comarcas puedes acampar."
	if not can_govern():return "No puedes dirigir obras sin el trono."
	var a=player()
	if a.is_empty() or a.health<=0 or a.energy<15:return "Necesitas fuerzas para ayudar en una obra."
	if int(a.get("work_period",-1))==Clock.work_period(self):return "Ya has trabajado este turno."
	var closest={}
	var distance=3.0
	for b in s.buildings:
		if b.house!=s.house or b.progress>=1:continue
		var d=Vector2(a.x,a.y).distance_to(Vector2(b.x+0.5,b.y+0.5))
		if d<distance:distance=d;closest=b
	if closest.is_empty():return "Acércate a una obra sin terminar."
	a.work_period=Clock.work_period(self);a.last_manual_work=s.month;a.energy-=15
	_advance_construction(closest,0.20)
	return "Ayudas en la obra. Progreso: %d%%." % roundi(closest.progress*100)

func rest_player() -> String:
	var p=player()
	if p.is_empty() or p.health<=0:return "No puedes descansar ahora."
	if Districts.outside(self):return Districts.rest(self)
	if Vector2(p.x,p.y).distance_to(home(int(s.house)))>5:return "Vuelve a la hoguera del poblado para descansar."
	if int(p.get("rest_period",-1))==Clock.work_period(self):return "Ya has descansado este turno."
	p.rest_period=Clock.work_period(self);p.last_rest=s.month
	p.energy=minf(100,float(p.energy)+35)
	p.mood=minf(100,float(p.mood)+5)
	return "Descansas junto al fuego y recuperas energía."

func share_meal(id: int) -> String:
	if not _near_person(id):return "Acércate a esa persona."
	var a=person(id)
	if a.house!=s.house and a.house!=player().house:return "Solo puedes compartir comida con habitantes de tu poblado."
	var p=player()
	if int(p.get("meal_day",-1))==Clock.day(self):return "Ya has compartido una comida hoy."
	if can_govern():
		if s.resources.food<3:return "Necesitas tres alimentos del almacén."
		s.resources.food-=3
	else:
		if s.personal_food<3:return "Necesitas tres provisiones personales."
		s.personal_food-=3
	p.meal_day=Clock.day(self);p.last_meal=s.month
	p.hunger=maxf(0,float(p.hunger)-20)
	a.hunger=maxf(0,float(a.hunger)-20)
	_change_relationship(id,7)
	Mind.adjust_grievance(a,-5.0,int(s.month))
	remember(a,"Compartió una comida con "+p.name+".",5)
	return "Compartes una comida con "+a.name+". Mejora vuestra confianza."

func army_report() -> Dictionary:
	var soldiers=0
	var field=0
	var power=0.0
	var morale=0.0
	for a in s.agents:
		if a.house!=s.house or a.role!="Guardián" or a.health<=0 or a.age<16 or Planet.away(self,int(a.id)) or is_detained(int(a.id)):continue
		soldiers+=1
		if int(a.raid)>0:field+=1
		power+=(4.0+float(a.skills[2])*1.7+float(a.get("equipment",0))*2.5)*float(a.get("morale",75))/100.0
		morale+=float(a.get("morale",75))
	return {"soldiers":soldiers,"field":field,"power":roundf(power*Civ.military(self,int(s.house))),"morale":roundf(morale/maxi(1,soldiers))}

func recruit(id: int) -> String:
	if not can_govern():return "Sin el trono no puedes reclutar soldados."
	var a=person(id)
	if a.is_empty() or int(a.house)!=int(s.house) or a.age<16 or a.health<=0 or a.id==s.player or a.role in ["Guardián","Gobernante"]:return "Elige a un adulto de tu clan que no sea guardián."
	if s.resources.food<7 or s.resources.wood<5:return "Reclutar cuesta 7 alimentos y 5 maderas."
	s.resources.food-=7;s.resources.wood-=5
	a.former_role=a.role;a.role="Guardián";a.raid=0;a.morale=clampf(float(a.get("morale",65))+12,0,100);a.next_think=0
	remember(a,"Juró proteger al clan, dejando su antiguo oficio.",2)
	log_event(a.name+" abandona su oficio para unirse a la guardia.","war")
	return a.name+" se incorpora al ejército. Ya no produce recursos."

func dismiss(id: int) -> String:
	if not can_govern():return "No puedes dar órdenes militares desde el destierro."
	var a=person(id)
	if a.is_empty() or a.house!=s.house or a.role!="Guardián":return "Selecciona a uno de tus guardianes."
	if int(a.raid)>0:return "Espera a que regrese de la campaña."
	a.role=str(a.get("former_role","Recolector"));a.next_think=0
	log_event(a.name+" deja la guardia y retoma su oficio.","war")
	return a.name+" vuelve al trabajo civil."

func train_army() -> String:
	if not can_govern():return "Necesitas recuperar el gobierno para instruir tropas."
	if int(s.month)-int(s.last_training)<3:return "La guardia puede entrenar una vez cada tres meses."
	var soldiers=[]
	for a in s.agents:
		if a.house==s.house and a.role=="Guardián" and a.age>=16 and a.health>0 and int(a.raid)==0 and not Planet.away(self,int(a.id)) and not is_detained(int(a.id)):soldiers.append(a)
	if soldiers.is_empty():return "No hay soldados para entrenar."
	var food=soldiers.size()*2
	var wood=soldiers.size()
	if s.resources.food<food or s.resources.wood<wood:return "El entrenamiento necesita %d alimentos y %d maderas." % [food,wood]
	s.resources.food-=food;s.resources.wood-=wood;s.last_training=s.month
	var prepared=_built_count("barracks",int(s.house))>0
	for a in soldiers:
		a.skills[2]=minf(20,float(a.skills[2])+(0.75 if prepared else 0.3))
		a.morale=minf(100,float(a.get("morale",70))+8)
		if (prepared or int(s.era)<3) and int(a.get("equipment",0))<(2 if int(s.era)>=4 else 1) and s.resources.stone>=3 and Craft.amount(self,int(s.house),"weapons")>=1:
			s.resources.stone-=3;Craft.add(self,int(s.house),"weapons",-1);a.equipment=int(a.get("equipment",0))+1
	log_event("La guardia entrena: gana experiencia y moral. Un campo de entrenamiento permite mejorar su equipo.","war")
	return "Guardia entrenada. El equipo y la experiencia permanecen en cada soldado."

func war_command(order: String, target: int = 0) -> String:
	if not can_govern():return "No puedes comandar el ejército sin el trono."
	if order not in ["Avanzar","Defender","Retirada"]:return "Orden desconocida."
	if order=="Avanzar":
		if target!=0 and relation(target).get("status","")!="war":return "Ese clan no está en guerra contigo."
		if target==0:target=int(s.get("campaign_target",0))
		if relation(target).get("status","")!="war":
			target=0
			for r in s.relations:
				if r.status=="war":target=int(r.house);break
		if target==0:return "No hay una guerra activa."
	else:target=0
	s.campaign_target=target
	s.war_order=order
	for r in s.relations:
		if int(r.house)!=target:r.siege=0.0
	for a in s.agents:
		if a.house==s.house and a.role=="Guardián" and not Planet.away(self,int(a.id)) and not is_detained(int(a.id)):
			if order=="Defender" or order=="Retirada":a.raid=0
			elif order=="Avanzar":a.raid=target
			a.next_think=0
	log_event("La guardia recibe la orden: "+order.to_lower()+".","war")
	return "Orden transmitida: "+order+"."

func gather_support(id: int) -> String:
	if can_govern():return "Ya tienes el gobierno del clan."
	var a=person(id)
	if a.is_empty() or a.id==s.player or a.age<16 or a.health<=0 or a.house!=s.house or a.id==s.ruler:return "Habla con un ciudadano adulto del poblado, no con el gobernante rival."
	if not _near_person(id):return "Debes acercarte a esa persona para ganar su apoyo."
	if int(a.get("last_support",-99))==int(s.month):return "Ya has hablado con esa persona este mes."
	a.last_support=s.month
	var grievance=float(a.get("mind",{}).get("grievance",0.0))
	var influence=clampf(3+relationship(int(a.id))*0.05+(100.0-float(a.loyalty))*0.04+grievance*0.035+float(player().skills[3])*0.5,1,17)
	s.support=minf(100,float(s.support)+influence)
	remember(a,"Escuchó la propuesta de restaurar la antigua casa.",3)
	log_event(a.name+" escucha tu causa; aumentan tus apoyos.","politics")
	return a.name+" te escucha. Apoyos: %d/70." % int(s.support)

func restore_throne() -> String:
	if can_govern():return "Ya eres gobernante."
	if float(s.get("support",0))<70:return "Necesitas reunir 70 puntos de apoyo entre los ciudadanos."
	var old=player()
	if old.is_empty() or old.health<=0 or Districts.outside(self):return "Tu personaje debe estar en el poblado para recuperar el trono."
	if Vector2(old.x,old.y).distance_to(home(int(s.house)))>8:return "Acércate al centro del poblado para convocar a tus seguidores."
	var incumbent=person(int(s.ruler))
	if not incumbent.is_empty() and incumbent.id!=old.id:incumbent.role="Consejero"
	s.exiled=false;s.support=0.0
	_succeed(old,"Con el apoyo de sus aliados, "+old.name+" recupera el gobierno de su clan.")
	s.legitimacy=45
	return "Has recuperado el trono. La comunidad recordará lo sucedido."


func walkable(pos: Vector2) -> bool:
	var p = Vector2i(pos.floor())
	return _inside(p.x,p.y) and not nav.is_point_solid(p)

func _go(a: Dictionary, target: Vector2) -> bool:
	var start = Vector2i(clampi(int(a.x),0,W-1),clampi(int(a.y),0,H-1))
	if not walkable(target):return false
	var end = Vector2i(target.floor())
	if nav.is_point_solid(end): return false
	# Keep an already valid route to the same cell instead of walking back to its first point.
	if int(a.pi)<a.path.size() and a.target.size()==2 and Vector2i(int(a.target[0]),int(a.target[1]))==end:return true
	var route = nav.get_id_path(start,end)
	if route.is_empty() and start != end: return false
	a.path = []
	for p in route:
		a.path.append([p.x+0.5,p.y+0.5])
	a.pi = 0; a.target = [end.x+0.5,end.y+0.5]
	return true

# Cardinal connected components match the reachability of diagonal A*
# with no corner cutting. Derived lazily, invalidated with navigation.
func _build_navigation_components():
	var labels=PackedInt32Array();labels.resize(W*H);labels.fill(-1)
	var queue=PackedInt32Array();queue.resize(W*H)
	var component=0
	for y in range(H):
		for x in range(W):
			var start=y*W+x
			if labels[start]>=0 or nav.is_point_solid(Vector2i(x,y)):continue
			var head=0;var tail=1
			queue[0]=start;labels[start]=component
			while head<tail:
				var index=int(queue[head]);head+=1
				var cell=Vector2i(index%W,int(index/W))
				for offset in NAV_CARDINAL:
					var neighbor=cell+offset
					if not _inside(neighbor.x,neighbor.y):continue
					var other=neighbor.y*W+neighbor.x
					if labels[other]>=0 or nav.is_point_solid(neighbor):continue
					labels[other]=component;queue[tail]=other;tail+=1
			component+=1
	navigation_components=labels

func _resource(a: Dictionary, type: int) -> Vector2:
	var cell=Vector2i(Vector2(a.x,a.y).floor())
	if not _inside(cell.x,cell.y) or nav.is_point_solid(cell):return Vector2(-1,-1)
	var key=Vector3i(cell.x,cell.y,type)
	if resource_cache.has(key):return resource_cache[key]
	if navigation_components.is_empty():_build_navigation_components()
	var component=int(navigation_components[cell.y*W+cell.x])
	# The cache is keyed by cell, so rank from its center, not the first
	# resident's fractional position. Retain the existing search radius.
	var origin=Vector2(cell)+Vector2(0.5,0.5)
	var best=Vector2(-1,-1)
	var distance=INF
	for y in range(maxi(1,cell.y-10),mini(H-1,cell.y+11)):
		for x in range(maxi(1,cell.x-10),mini(W-1,cell.x+11)):
			if int(s.terrain[y*W+x])!=type:continue
			for offset in NAV_CARDINAL:
				var neighbor=Vector2i(x,y)+offset
				if int(navigation_components[neighbor.y*W+neighbor.x])!=component:continue
				var p=Vector2(neighbor)+Vector2(0.5,0.5)
				var d=origin.distance_squared_to(p)
				if d<distance:best=p;distance=d
	resource_cache[key]=best
	return best

func _decide(a: Dictionary):
	if a.id == s.player or bool(s.get("game_over",false)) or Planet.away(self,int(a.id)): return
	var options = Society.options(self,a)+Craft.options(self,a)+Dialogue.options(self,a)
	var mind=Mind.ensure(a,int(s.month))
	var house=int(a.house)
	var own=house==int(s.house)
	var former_house=bool(s.exiled) and house==int(player().house)
	var h=home(int(s.house) if former_house else house)
	var war=relation(house).get("status","peace")=="war" if not own else false
	var stock=s.resources if own or former_house else _rival_stock(house)
	var rest_pos=Vector2(a.x,a.y) if int(a.raid)>0 or war else h
	var threat=_nearest_threat(a,6.0)
	if not threat.is_empty():
		if a.age>=16 and (a.role=="Guardián" or a.traits[0]>0.7) and float(a.get("morale",75))>=22 and a.health>=30 and a.energy>=10 and a.hunger<90 and not (own and s.war_order=="Retirada"):
			options.append({"task":"Defender","value":160,"why":"Defiende a su familia ante un enemigo cercano.","pos":Vector2(threat.x,threat.y)})
		else:
			options.append({"task":"Huir","value":170,"why":"Busca una ruta que lo aleje del peligro.","pos":_refuge(a,threat,h)})
	if a.hunger>30 and (float(stock.food)>=1.0 or float(a.carry.food)>=1.0):
		options.append({"task":"Comer","value":a.hunger*1.8,"why":"Tiene hambre y busca una ración disponible.","pos":Vector2(a.x,a.y) if float(a.carry.food)>=1.0 else h})
	elif a.hunger>45 and a.age>=16 and float(stock.food)<1.0:
		options.append({"task":"Recolectar","value":minf(150.0,float(a.hunger)*1.65),"why":"El almacén está vacío. Busca comida antes de pasar hambre.","pos":h+Vector2(-4,3)})
	if a.energy<65:
		options.append({"task":"Descansar","value":(100-a.energy)*1.6,"why":"Necesita recuperar fuerzas junto a su comunidad.","pos":rest_pos})
	var companion=_choose_companion(a) if int(mind.last_social)!=int(s.month) else {}
	if not companion.is_empty():
		var social_value=Mind.social_score(a,social_bond(int(a.id),int(companion.id)))
		options.append({"task":"Conversar","value":social_value,"why":"Busca a "+companion.name+" para pasar tiempo juntos.","pos":Vector2(companion.x,companion.y),"subject":int(companion.id)})
	if a.carry.food+a.carry.wood+a.carry.stone>=4 or (a.hunger>55 and a.carry.food<1 and a.carry.food+a.carry.wood+a.carry.stone>=1):
		options.append({"task":"Entregar","value":110,"why":"Transporta recursos al almacén del clan.","pos":h})
	if a.age<16:
		options.append({"task":"Aprender","value":50,"why":"Aprende de los mayores y juega con otros niños.","pos":h+Vector2(rng.randf_range(-2,2),rng.randf_range(-2,2))})
	elif a.role=="Guardián":
		var ordered_retreat=own and s.get("war_order","Avanzar")=="Retirada"
		var destination = home(int(a.raid)) if int(a.raid)>0 and not ordered_retreat else (h if ordered_retreat or war else h+Vector2(rng.randf_range(-4,4),rng.randf_range(-4,4)))
		if float(a.get("morale",75))<22:destination=h
		options.append({"task":"Vigilar","value":70 if int(a.raid)>0 else 55,"why":"Marcha hacia un poblado rival." if int(a.raid)>0 else "Protege el poblado y sus caminos.","pos":destination})
	else:
		var origin=Vector2(a.x,a.y)
		var build_pos=Vector2(-1,-1)
		var farm_pos=Vector2(-1,-1)
		var nearest_build=INF
		for site in s.buildings:
			if int(site.house)!=house:continue
			if site.progress<1:
				var point=Vector2(site.x+0.5,site.y+0.5)
				var distance=origin.distance_squared_to(point)
				if distance<nearest_build:nearest_build=distance;build_pos=point
			if site.kind=="farm" and site.progress>=1 and farm_pos.x<0:farm_pos=Vector2(site.x+0.5,site.y+0.5)
		var jobs = [{"task":"Recolectar","role":"Recolector","resource":"food","pos":h+Vector2(-4,3)}, {"task":"Cortar madera","role":"Leñador","resource":"wood","pos":_resource(a,1)}, {"task":"Extraer piedra","role":"Cantero","resource":"stone","pos":_resource(a,2)}, {"task":"Cultivar","role":"Agricultor","resource":"food","pos":farm_pos}, {"task":"Investigar","role":"Sabio","resource":"knowledge","pos":h}, {"task":"Construir","role":"Constructor","resource":"wood","pos":build_pos}]
		var population=_population_of(int(a.house))
		for job in jobs:
			if not walkable(job.pos): continue
			if job.task=="Cultivar" and Civ.era_for(self,int(a.house))<2:continue
			var score=Mind.job_score(a,job,stock,population)
			if own and ((s.civilization.focus=="subsistence" and job.resource=="food") or (s.civilization.focus=="society" and job.resource=="knowledge")):score+=6
			options.append({"task":job.task,"value":score-minf(18.0,origin.distance_to(job.pos)*0.65),"why":Mind.job_reason(a,job,stock),"pos":job.pos})
	options.sort_custom(func(x,y):return x.value>y.value)
	a.thoughts=[]
	for option in options.slice(0,3): a.thoughts.append({"task":option.task,"value":roundi(option.value)})
	var found_route=false
	for option in options:
		if _go(a,option.pos):
			a.task=option.task;a.reason=option.why;mind.subject=int(option.get("subject",0));found_route=true;break
	if not found_route:
		a.task="Observar";a.reason="No encuentra una ruta segura.";a.path=[];a.pi=0;a.target=[a.x,a.y];mind.subject=0
	a.next_think = movement_time + rng.randf_range(3,6)
	if a.pi<a.path.size() and a.task not in ["Huir","Defender"]:a.next_think+=2.0
	if a.task=="Acompañar":a.next_think=movement_time+0.5
	s.stats.decisions += 1

func advance_movement(dt: float):
	if not is_finite(dt) or dt<=0.0 or s.is_empty() or bool(s.get("game_over",false)): return
	movement_time += dt
	combat_clock += dt
	_index_spatial()
	spatial_active=true
	for a in s.agents:
		if a.id==s.player or a.health<=0 or Planet.away(self,int(a.id)): continue
		if movement_time>=a.next_think: _decide(a)
		if a.get("unit","guard")=="archer" and a.task=="Defender":
			var target=_nearest_threat(a,6.0)
			if not target.is_empty() and in_attack_range(a,target):a.path=[];a.pi=0
		if a.pi<a.path.size():
			var goal=Vector2(a.path[a.pi][0],a.path[a.pi][1])
			var road_bonus=1.25 if is_road(Vector2(a.x,a.y)) else 1.0
			var p=Vector2(a.x,a.y).move_toward(goal,dt*(1.2+a.traits[3]*0.45)*road_bonus)
			a.x=p.x;a.y=p.y
			if p.distance_to(goal)<0.04:a.pi+=1
		if a.pi>=a.path.size(): _work(a,dt)
	# Retain the remainder and compensate binary rounding (seven 0.1 s
	# steps must fire one 0.7 s pulse, not wait for an eighth step).
	var combat_ticks=floori((combat_clock+COMBAT_EPSILON)/COMBAT_INTERVAL)
	combat_clock=maxf(0.0,combat_clock-combat_ticks*COMBAT_INTERVAL)
	for pulse in range(combat_ticks):
		for a in s.agents:
			if a.id==s.player or a.health<=0 or a.age<16 or Planet.away(self,int(a.id)):continue
			if a.house==s.house and s.war_order=="Retirada":continue
			if a.task=="Defender" or a.role=="Guardián":
				for enemy in _nearby(Vector2(a.x,a.y),attack_range(a)+0.5):
					if enemy.age>=16 and (enemy.role=="Guardián" or enemy.task=="Defender" or enemy.id==s.player) and _enemies(a,enemy) and in_attack_range(a,enemy):
						if float(a.get("morale",75))<18:break
						var damage=(4+a.skills[2]*0.8+float(a.get("equipment",0))*2.0)*(0.60+float(a.get("morale",75))/200.0)*Civ.military(self,int(a.house))
						enemy.health=maxf(0,enemy.health-damage*_defense_factor(enemy))
						enemy.morale=maxf(0,float(enemy.get("morale",75))-damage*0.95)
						a.morale=maxf(0,float(a.get("morale",75))-1.4)
						a.skills[2]=minf(20.0,float(a.skills[2])+0.05)
						break
	Caravan.tick(self,dt)
	Dialogue.tick(self,dt)
	Manual.tick(self,dt)
	Research.tick(self,dt)
	spatial_active=false;step_people.clear();spatial.clear()
	# Cleanup and conquest checks share the combat cadence.
	for pulse in range(combat_ticks):
		if bool(s.get("game_over",false)):break
		_update_sieges(COMBAT_INTERVAL)
		Frontiers.tick(self,COMBAT_INTERVAL)
		_cleanup()

func _work(a: Dictionary, dt: float):
	if Society.work(self,a,dt):return
	var own = a.house==s.house or (s.exiled and a.house==player().house)
	var stock=s.resources if own else _rival_stock(int(a.house))
	if a.task=="Descansar":a.energy=minf(100,a.energy+dt*7)
	elif a.task=="Comer":
		if float(a.carry.food)>=1.0:
			a.carry.food-=1.0;a.hunger=maxf(0,a.hunger-55)
		elif stock.get("food",0)>=1 and Vector2(a.x,a.y).distance_to(home(int(s.house)) if s.exiled and int(a.house)==int(player().house) else home(int(a.house)))<=2.5:
			stock.food-=1;a.hunger=maxf(0,a.hunger-55)
		a.next_think=0
	elif a.task=="Entregar":
		for key in ["food","wood","stone"]:stock[key]=minf(5000,float(stock[key])+float(a.carry[key]));a.carry[key]=0.0
		a.next_think=0
	elif a.task=="Conversar":
		_social_visit(a)
	elif a.task=="Aprender":a.skills[0]=minf(20,a.skills[0]+dt*0.01);a.mood=minf(100,a.mood+dt)
	elif a.task in ["Recolectar","Cultivar"]:
		var season_factor=0.65 if posmod(int(s.month),12)>=9 else 1.0
		var farm_factor=1.0
		if a.task=="Cultivar":
			var field=Land.working_field(self,a)
			if field.is_empty():a.next_think=0;return
			farm_factor=Land.bonuses(self,field).factor
			Craft.add(self,int(a.house),"grain",dt*0.16*farm_factor)
		a.carry.food+=dt*0.42*(0.65*(0.8+0.2*_built_count("farm",int(a.house))) if a.task=="Cultivar" else 0.45)*float(s.region.fertility)*season_factor*Civ.production(self,int(a.house))*farm_factor
		a.skills[0]=minf(20,a.skills[0]+dt*0.008)
	elif a.task=="Cortar madera":a.carry.wood+=dt*0.42*0.36*(1+_built_count("woodcamp",int(a.house))*0.30);a.skills[1]=minf(20,a.skills[1]+dt*0.008)
	elif a.task=="Extraer piedra":
		a.carry.stone+=dt*0.42*0.26*(1+_built_count("quarry",int(a.house))*0.28);a.skills[1]=minf(20,a.skills[1]+dt*0.008)
		Craft.add(self,int(a.house),"flint",dt*0.10)
	elif a.task=="Investigar":stock.knowledge+=dt*0.42*0.12*(1+a.skills[3]*0.08)*Civ.research(self,int(a.house));a.skills[3]=minf(20,a.skills[3]+dt*0.01)
	elif a.task=="Construir":
		for b in s.buildings:
			if b.house==a.house and b.get("progress",1.0)<1.0 and Vector2(a.x,a.y).distance_to(Vector2(b.x+0.5,b.y+1.5))<2.5:
				_advance_construction(b,dt*0.012)
				break
	if a.task in ["Recolectar","Cultivar","Cortar madera","Extraer piedra","Construir"]:a.energy=maxf(0,float(a.energy)-dt*0.22)
	if a.energy<15:a.next_think=0
	if (a.task=="Descansar" and a.energy>85) or a.task=="Huir":a.next_think=minf(a.next_think,movement_time+1.5)
	if a.carry.food+a.carry.wood+a.carry.stone>=5 or (a.hunger>45 and float(a.carry.food)>=1.0):a.next_think=0

func move_player(direction: Vector2, dt: float):
	if Districts.Visit.active(self) and not Districts.Visit.arrived(self):return
	var p = player()
	if p.is_empty():return
	var start=Vector2(p.x,p.y)
	var end=start+direction.normalized()*dt*3.8*(1.25 if player_road(start) else 1.0)
	if player_walkable(Vector2(end.x,start.y)):p.x=end.x
	if player_walkable(Vector2(p.x,end.y)):p.y=end.y
	var exit=Vector2i(-1,0) if end.x<0 else Vector2i(1,0) if end.x>=W else Vector2i(0,-1) if end.y<0 else Vector2i(0,1) if end.y>=H else Vector2i.ZERO
	if exit!=Vector2i.ZERO:
		# A held direction crosses once; the opposite edge is safely inside the next area.
		var before=Districts.current(self);Districts.cross(self,exit)
		if Districts.current(self)!=before and not Districts.outside(self):s.last_work_message="Has vuelto al poblado."
	if start.distance_squared_to(Vector2(p.x,p.y))>0.0001:guide_mark(GUIDE_WALK)

func is_road(pos: Vector2) -> bool:
	return road_cells.has(Vector2i(pos.floor()))

func _rebuild_roads():
	road_cells.clear()
	for b in s.buildings:
		if b.kind=="road" and b.progress>=1:road_cells[Vector2i(int(b.x),int(b.y))]=true

func _index_spatial():
	spatial.clear();step_people.clear()
	for a in s.agents:
		step_people[int(a.id)]=a
		if Planet.away(self,int(a.id)):continue
		var cell=Vector2i(floori(float(a.x)/8.0),floori(float(a.y)/8.0))
		if not spatial.has(cell):spatial[cell]=[]
		spatial[cell].append(a)

func _nearby(pos: Vector2, radius: float) -> Array:
	if not spatial_active:return s.agents.filter(func(a):return not Planet.away(self,int(a.id)))
	# Include a margin for characters moving during this simulation step.
	var reach=radius+1.0
	var out=[]
	for y in range(floori((pos.y-reach)/8.0),floori((pos.y+reach)/8.0)+1):
		for x in range(floori((pos.x-reach)/8.0),floori((pos.x+reach)/8.0)+1):
			out.append_array(spatial.get(Vector2i(x,y),[]))
	return out

func month():
	if s.is_empty() or bool(s.get("game_over",false)):return
	_init_economy()
	Civ.ensure(self);Craft.ensure(self);Society.ensure(self);Frontiers.ensure(self);Clock.ensure(self);Dialogue.ensure(self);Planet.ensure(self);Fauna.ensure(self);Research.ensure(self)
	s.month+=1
	var winter = posmod(int(s.month),12) in [9,10,11]
	for a in s.agents:
		a.age+=1.0/YEAR
		if absf(a.age-roundf(a.age))<0.000001:a.age=roundf(a.age)
		a.hunger=clampf(a.hunger+8+(3 if winter else 0),0,100)
		a.energy=clampf(a.energy-9,0,100)
		if a.id==s.player and not Districts.outside(self):
			if not can_govern():
				if float(s.get("personal_food",0))>=2:
					s.personal_food-=2;a.hunger=maxf(0,a.hunger-12);a.energy=maxf(40,a.energy)
			elif s.resources.food>=2:
				s.resources.food-=2;a.hunger=maxf(0,a.hunger-12);a.energy=maxf(40,a.energy)
		if a.hunger>90:a.health=maxf(0,a.health-9*(1+int(s.difficulty)*0.4))
		elif a.health<100:a.health=minf(100,a.health+1.5)
		a.mood=clampf(a.mood+(1 if a.hunger<60 else -5),0,100)
		var authority=float(s.legitimacy) if a.house==s.house else 60.0
		a.loyalty=clampf(a.loyalty+(authority-60)*0.02+(a.mood-70)*0.02,0,100)
		if a.role=="Guardián" and a.age>=16:
			var campaign=int(a.raid)>0
			if campaign:
				var supply=s.resources if a.house==s.house else _rival_stock(int(a.house))
				if supply.food>=2:supply.food-=2
				else:a.morale=maxf(0,float(a.get("morale",75))-12)
				a.energy=maxf(0,a.energy-5)
				if float(a.get("morale",75))<20:a.raid=0;a.next_think=0
			else:a.morale=minf(100,float(a.get("morale",75))+3)
		if a.age>64+a.traits[3]*18 and rng.randf()<0.14:a.health=0
		if a.age>=16 and a.role=="Aprendiz":a.role=["Sabio","Guardián","Agricultor" if era_for(int(a.house))>=2 else "Recolector"][int(a.id)%3];log_event(a.name+" alcanza la edad adulta y aprende un oficio.","family")
	var tax_level=int(s.get("tax_level",1))
	if tax_level==0:
		s.resources.food=maxf(0,float(s.resources.food)-2)
		s.legitimacy=minf(100,float(s.legitimacy)+0.35)
	elif tax_level==2:
		s.resources.food+=7
		s.legitimacy=maxf(0,float(s.legitimacy)-1.25)
		for citizen in s.agents:
			if citizen.house==s.house:
				citizen.mood=maxf(0,float(citizen.mood)-1.2)
				citizen.loyalty=maxf(0,float(citizen.loyalty)-1.7)
	_update_minds()
	_social_month()
	if s.month%12==0:
		_consider_arrivals()
		_form_households()
	_try_player_birth()
	_rival_month()
	_update_clan_councils()
	Frontiers.month(self)
	Society.month(self)
	for rel in s.relations:
		var stock=_rival_stock(int(rel.house))
		if rel.status=="trade" and stock.food>=maxf(8.0,_population_of(int(rel.house))*2.0)+2 and s.resources.stone>=1:
			stock.food-=2;s.resources.food+=2;stock.stone+=1;s.resources.stone-=1
		if rel.tribute>0:
			var payment=minf(float(stock.food),float(rel.tribute));stock.food-=payment;s.resources.food+=payment
		if rel.status=="war":rel.grievance=minf(100,float(rel.grievance)+1)
	if bool(s.economy.auto_jobs) and can_govern():_auto_jobs()
	Civ.month(self);Fauna.month(self)
	_reconcile_regency()
	if can_govern() and s.month>=s.next_event and s.pending.is_empty(): _create_dilemma()
	_expire_requests()
	if s.month%12==0:
		var protected_food=60+_built_count("store",int(s.house))*100+_built_count("granary",int(s.house))*100+_built_count("stone_store",int(s.house))*250+mini(80,int(Craft.amount(self,int(s.house),"pottery"))*4)
		if s.resources.food>protected_food:s.resources.food-=(s.resources.food-protected_food)*0.08
		var shortage=s.resources.food<25
		if shortage:s.legitimacy=maxf(0,s.legitimacy-8)
		for rel in s.relations:
			if rel.status=="trade":
				rel.opinion=minf(100,float(rel.opinion)+3);rel.grievance=maxf(0,float(rel.grievance)-4)
	# A very unpopular ruler can be replaced by an ambitious member of another house.
	if can_govern() and s.legitimacy<18 and s.month-s.last_coup>36 and _government_slot_available():
		s.last_coup=s.month
		var challenger={}
		var best=-1.0
		for a in s.agents:
			if a.house!=s.house or a.age<=20 or a.health<=0 or a.royal or a.id==s.player or a.traits[0]<=0.65:continue
			var score=Mind.challenge_score(a)
			if score>best:best=score;challenger=a
		if not challenger.is_empty():
			challenger.house=_new_government_house(challenger,"bda782")
			_depose(challenger)
	_cleanup()
	if can_govern():_check_objective()
	_record_economy()
	s.rng=str(rng.state)

# A child is an actual resident, not a generated succession fallback.
func _try_player_birth() -> bool:
	var p=player()
	if p.is_empty() or p.health<=0 or p.age<18 or p.age>=55 or Planet.away(self,int(p.id)):return false
	var partner=person(int(p.partner))
	if partner.is_empty() or partner.health<=0 or partner.age<18 or partner.age>=48 or Planet.away(self,int(partner.id)):return false
	if int(partner.partner)!=int(p.id) or int(partner.id)==int(p.id) or _close_kin(p,partner):return false
	if s.month-maxi(int(p.last_birth),int(partner.last_birth))<=30 or s.resources.food<=55 or s.agents.size()>=90:return false
	var population=0
	var player_house=int(p.house) if s.exiled else int(s.house)
	for citizen in s.agents:
		if citizen.house==s.house or citizen.house==player_house:population+=1
	if population>=8+_built_count("tent",int(s.house))*8 or rng.randf()>=0.08:return false
	var child=_person(int(p.house),0,"Aprendiz",home(int(s.house))+Vector2(1,1))
	child.parents=[p.id,partner.id];child.generation=maxi(int(p.generation),int(partner.generation))+1;child.royal=true
	child.look.skin=p.look.skin if rng.randf()<0.5 else partner.look.skin
	p.children.append(child.id);partner.children.append(child.id);partner.last_birth=s.month;p.last_birth=s.month
	for i in range(4):child.traits[i]=clampf((p.traits[i]+partner.traits[i])*0.5+rng.randf_range(-0.1,0.1),0,1)
	s.stats.births+=1;s.resources.food-=6
	remember(p,"Nació "+child.name+".",10);remember(partner,"Nació "+child.name+".",8)
	_update_dynastic_heir()
	log_event("Nace "+child.name+" en tu familia.","family")
	return true

func _depose(challenger: Dictionary):
	var former=player()
	var old_house=int(s.house)
	Craft.transfer_herd(self,old_house,int(challenger.house))
	for a in s.agents:
		if a.house==old_house and not a.royal:a.house=challenger.house
	for b in s.buildings:
		if b.house==old_house:b.house=challenger.house
	_transfer_institutions(old_house,int(challenger.house))
	former.role="Ciudadano";former.morale=35
	for a in s.agents:
		if a.house==challenger.house:a.raid=0;a.next_think=0
	s.war_order="Defender";s.campaign_target=0
	remember(former,"Perdió el trono y tuvo que ganarse la vida entre sus antiguos súbditos.",-20)
	challenger.role="Gobernante";challenger.royal=true
	s.families[old_house-1].status="deposed"
	s.house=challenger.house;s.ruler=challenger.id;s.clan=s.families[challenger.house-1].name
	for a in s.agents:
		if a.raid==old_house:a.raid=int(s.house);a.next_think=0
	s.families[challenger.house-1].leader=challenger.id
	s.exiled=true;s.support=8.0;s.legitimacy=42.0;s.personal_food=10.0;s.last_job=-1;s.pending={};s.regent=0
	s.chapter+=1
	log_event("El consejo derroca a "+former.name+". "+challenger.name+" ocupa el trono. Ahora controlas al antiguo gobernante como ciudadano.","politics")

func _form_households():
	# Partnerships emerge once a year. Close family cannot pair with one another.
	var adults=[]
	var adults_by_house={}
	for a in s.agents:
		if a.age>=18.0-0.00001 and a.age<50 and a.health>0 and not Planet.away(self,int(a.id)):
			var partner=person(int(a.partner))
			if partner.is_empty() or partner.health<=0:
				a.partner=0;adults.append(a)
				var house=int(a.house)
				if not adults_by_house.has(house):adults_by_house[house]=[]
				adults_by_house[house].append(a)
	adults.sort_custom(func(a,b):return a.id!=b.id and (a.id==s.player or (b.id!=s.player and a.age<b.age)))
	for a in adults:
		if a.partner!=0:continue
		var candidate=_best_household_candidate(a,adults_by_house[int(a.house)])
		if not candidate.is_empty():_pair(a,candidate)
	# A small stream of families keeps the settlement alive between reigns.
	var population=0
	var player_house=int(player().house) if s.exiled else int(s.house)
	for a in s.agents:
		if a.house==s.house or a.house==player_house:population+=1
	if population>=8+_built_count("tent",int(s.house))*8 or s.resources.food<75 or s.agents.size()>=90:return
	for a in s.agents.duplicate():
		if a.house!=s.house or a.partner==0 or a.age<19 or a.age>48 or a.id==s.player or a.health<=0 or Planet.away(self,int(a.id)):continue
		var partner=person(int(a.partner))
		if partner.is_empty() or partner.health<=0 or partner.id==s.player or Planet.away(self,int(partner.id)) or a.id>partner.id or partner.age<19 or partner.age>48 or s.month-maxi(int(a.last_birth),int(partner.last_birth))<36:continue
		if rng.randf()>0.22:continue
		var child=_person(int(s.house),0,"Aprendiz",home(int(s.house))+Vector2(1,1))
		child.parents=[a.id,partner.id];child.generation=maxi(int(a.generation),int(partner.generation))+1
		child.royal=a.royal or partner.royal;child.look.skin=a.look.skin
		a.children.append(child.id);partner.children.append(child.id);a.last_birth=s.month;partner.last_birth=s.month
		s.stats.births+=1;s.resources.food-=6
		remember(a,"Nació "+child.name+".",8);remember(partner,"Nació "+child.name+".",8)
		log_event("Nace "+child.name+" en el poblado.","family")
		break

func _defense_factor(a: Dictionary) -> float:
	for b in s.buildings:
		if b.house==a.house and b.kind=="watchtower" and b.progress>=1 and Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))<5:return 0.7
	return 1.0

func remember(a: Dictionary, text: String, mood: float = 0):
	a.memories.push_front({"month":s.month,"text":text})
	if a.memories.size()>6:a.memories.resize(6)
	a.mood=clampf(a.mood+mood,0,100)

func _cleanup():
	for key in s.get("districts",{}).get("party",{}).keys():
		var companion=person(int(key))
		if companion.is_empty() or companion.health<=0:s.districts.party.erase(key)
	if bool(s.get("game_over",false)):return
	var dead=[]
	for a in s.agents:
		if a.health<=0:dead.append(a)
	var absent_ruler=false
	var heir_lost=false
	for a in dead:
		if int(a.id)==int(s.heir):heir_lost=true
		Craft.cancel(self,int(a.id))
		s.stats.deaths+=1
		s.memorial.push_front({"name":a.name,"age":int(a.age),"month":s.month,"house":a.house})
		if s.memorial.size()>80:s.memorial.resize(80)
		log_event(a.name+" fallece a los "+str(int(a.age))+" años.","family")
		if a.id==s.ruler and a.id!=s.player:absent_ruler=true
		var social_key=str(int(a.id))
		s.requests.erase(social_key)
		if s.has("dialogue"):
			for field in ["threads","tensions","orders","gifts"]:s.dialogue.get(field,{}).erase(social_key)
		for link in s.bonds.keys():
			if str(link).begins_with(social_key+":") or str(link).ends_with(":"+social_key):s.bonds.erase(link)
		for living in s.agents:
			if int(living.partner)==int(a.id):living.partner=0
		for key in s.requests.keys():
			if int(s.requests[key].get("giver",0))==int(a.id):s.requests.erase(key)
		for link in s.social.keys():
			if str(link).begins_with(social_key+":") or str(link).ends_with(":"+social_key):s.social.erase(link)
		if a.id==s.player:
			var children=living_children(int(a.id))
			if children.is_empty():
				s.game_over=true;s.game_over_reason=a.name+" ha muerto sin hijos vivos. Su linaje termina aquí."
				s.pending={};log_event(s.game_over_reason,"succession")
				return
			var successor=children[0]
			if bool(s.get("exiled",false)):_citizen_succession(a)
			else:
				_succeed(successor,"Tras la muerte de "+a.name+", su descendiente "+successor.name+" hereda el gobierno.")
				if successor.age<16:
					_reconcile_regency()
					log_event("El consejo establece una regencia hasta que "+successor.name+" cumpla dieciséis años.","succession")
		s.agents.erase(a)
		step_people.erase(int(a.id))
	if absent_ruler:_replace_external_ruler()
	if heir_lost:_update_dynastic_heir()
	if not dead.is_empty():
		_reconcile_regency()
		for family in s.families:
			if family.id==s.house:continue
			if not person(int(family.leader)).is_empty():continue
			for a in s.agents:
				if a.house==family.id and a.age>=16 and a.health>0 and not (s.exiled and a.house==player().house):
					family.leader=a.id;a.royal=true;a.role="Gobernante";break

	Districts.reconcile(self);Planet.reconcile(self);Manual.tick(self,0)

func _citizen_succession(former: Dictionary):
	# Losing the founder in exile does not magically give the player the crown.
	var children=living_children(int(former.id))
	if children.is_empty():return
	var heir=children[0]
	s.player=heir.id;s.chapter+=1;s.stats.succession+=1
	s.exiled=true;s.support=maxf(5,float(s.get("support",0))*0.55)
	s.regent=0;s.pending={};s.requests.clear()
	# The next heir belongs to the new protagonist, not their predecessor.
	_update_dynastic_heir()
	heir.role="Ciudadano"
	remember(heir,"Heredó la causa de "+former.name+" y la memoria de su casa.",2)
	log_event(heir.name+" continúa la historia familiar fuera del trono.","succession")
	Planet.reconcile(self)

func _replace_external_ruler():
	var candidate={}
	for a in s.agents:
		if a.house==s.house and a.health>0 and a.age>=16 and a.id!=s.player:
			if candidate.is_empty() or (a.royal and not candidate.royal):candidate=a
	if candidate.is_empty():candidate=_person(int(s.house),24,"Gobernante",home(int(s.house)))
	candidate.royal=true;candidate.role="Gobernante";s.ruler=candidate.id
	for family in s.families:
		if family.id==s.house:family.leader=candidate.id
	log_event("El consejo elige a "+candidate.name+" para gobernar tras la muerte del anterior dirigente.","succession")

func living_children(id: int) -> Array:
	var parent=person(id);var out=[]
	if parent.is_empty():return out
	for a in s.agents:
		if a.health>0 and a.id!=id and (parent.children.has(int(a.id)) or a.parents.has(id)):out.append(a)
	# Equal ages (including twins) use identity as a stable final tie-break.
	out.sort_custom(func(a,b):
		if a.id==b.id:return false
		if a.id==s.heir:return true
		if b.id==s.heir:return false
		if a.age!=b.age:return a.age>b.age
		return int(a.id)<int(b.id))
	return out

func eligible_heirs() -> Array:
	var out=[]
	for child in living_children(int(s.player)):
		if child.age>=16:out.append(child)
	return out

# Keep a living adult regent from the governing house while the ruler is a minor.
# An empty council does not create a replacement resident.
func _reconcile_regency():
	var ruler=player()
	if not can_govern() or ruler.is_empty() or ruler.health<=0 or ruler.age>=16:
		s.regent=0
		return
	var current=person(int(s.get("regent",0)))
	if not current.is_empty() and current.health>0 and current.age>=18 and int(current.house)==int(s.house):return
	s.regent=0
	for adult in s.agents:
		if int(adult.house)==int(s.house) and adult.age>=18 and adult.health>0:
			s.regent=int(adult.id)
			break

func _update_dynastic_heir():
	var heirs=living_children(int(s.player))
	s.heir=heirs[0].id if not heirs.is_empty() else 0

func _succeed(a: Dictionary, reason: String):
	var old=player()
	var old_house=int(s.house)
	if old_house!=int(a.house):
		Craft.transfer_herd(self,old_house,int(a.house))
		for villager in s.agents:
			if int(villager.house)==old_house and not villager.royal:villager.house=a.house;villager.loyalty=50
		for building in s.buildings:
			if building.house==old_house:building.house=a.house
		_transfer_institutions(old_house,int(a.house))
		for soldier in s.agents:
			if int(soldier.raid)==old_house:soldier.raid=int(a.house);soldier.next_think=0
	if not old.is_empty() and old.health>0 and old.id!=a.id:old.role="Consejero";old.royal=true
	if not old.is_empty() and old.id!=a.id:
		s.requests.clear()
		# Orders and temporary hostility concern the previous protagonist.
		# Preserve conversations and long-term relationships, not active commands.
		s.dialogue.orders.clear();s.dialogue.tensions.clear();s.dialogue.gifts.clear()
	s.player=a.id;s.house=a.house;s.ruler=a.id;s.exiled=false;s.support=0.0;a.role="Gobernante";a.royal=true
	s.regent=0;s.pending={}
	_update_dynastic_heir()
	s.chapter+=1;s.stats.succession+=1;s.legitimacy=clampf(45+a.skills[3]*5+a.loyalty*0.2,20,95)
	remember(a,"Asumió el gobierno de su clan.",15)
	log_event(reason,"succession")
	for family in s.families:
		if family.id==a.house:family.leader=a.id;family.status="player";s.clan=family.name
		elif family.status=="player":family.status="deposed"
	Districts.reconcile(self);Planet.reconcile(self)

func abdicate() -> String:
	if not can_govern():return "Antes debes recuperar el trono."
	var heirs=eligible_heirs()
	if heirs.is_empty():return "Todavía no hay un heredero adulto. Puedes educar a tus hijos mientras crecen."
	var old=player().name
	_succeed(heirs[0],old+" abdica. "+heirs[0].name+" hereda el gobierno, las tierras y los conflictos pendientes.")
	return "Comienza una nueva generación."

func designate(id: int) -> String:
	if not can_govern():return "No decides la sucesión mientras vivas como ciudadano."
	var a=person(id)
	if a.is_empty() or a not in living_children(int(s.player)):return "Solo puedes designar a uno de tus hijos vivos."
	s.heir=id;log_event("El consejo reconoce a "+a.name+" como próximo heredero.","family")
	for other in s.agents:
		if other.royal and other.id!=id and other.id!=s.player:other.loyalty=maxf(0,other.loyalty-4)
	return a.name+" ha sido designado."

func educate(id: int, martial: bool) -> String:
	if not can_govern():return "No puedes usar el almacén de la casa gobernante."
	var a=person(id)
	if a.is_empty() or not a.royal or a.house!=s.house or a.id==s.player or a.health<=0:return "Selecciona a un miembro de tu casa."
	if s.resources.food<8:return "Necesitas 8 alimentos para dedicar tiempo a su formación."
	s.resources.food-=8;a.skills[2 if martial else 3]+=1.2
	remember(a,"Recibió formación "+("militar" if martial else "diplomática")+" del gobernante.",5)
	return a.name+" mejora su formación."

func generate_building(kind: String, x: int, y: int, house: int = 1):
	s.buildings.append({"id":s.next_building,"kind":kind,"x":x,"y":y,"house":house,"progress":1.0})
	s.next_building+=1
	if kind=="road":road_cells[Vector2i(x,y)]=true

func _built_count(kind: String, house: int) -> int:
	var count=0
	for b in s.buildings:
		if b.kind==kind and int(b.house)==house and float(b.progress)>=1.0:count+=1
	return count

func building_costs() -> Dictionary:
	var costs={}
	for kind in Catalog.building_keys():costs[kind]=Catalog.building(kind).cost
	return costs

func placement_error(kind: String, pos: Vector2) -> String:
	if Districts.outside(self):return "Las obras del poblado se ordenan allí. Usa Comarcas para levantar un campamento."
	if not can_govern():return "Has perdido la autoridad para ordenar obras. Reúne apoyos primero."
	var definition=Catalog.building(kind)
	if definition.is_empty():return "Construcción desconocida."
	if not pos.is_finite():return "Elige terreno transitable dentro de la región."
	var cost=definition.cost
	var era_error=Civ.building_error(self,kind,int(s.house))
	if not era_error.is_empty():return era_error
	if s.buildings.size()>=180:return "Has alcanzado el límite de construcciones de esta región."
	var cell=Vector2i(pos.floor())
	if not walkable(Vector2(cell)) or cell.x<4 or cell.x>=W-4 or cell.y<4 or cell.y>=H-4:return "Elige terreno transitable dentro de la región."
	var plot_error=Land.error(self,Vector2(cell),kind) if kind in Land.RURAL else Land.overlap_error(self,kind,Vector2(cell))
	if not plot_error.is_empty():return plot_error
	if kind=="fishing_camp":
		var water=Craft.water_access(self,pos)
		if water.x<0 or water.distance_to(pos)>5:return "El puesto de pesca necesita agua accesible cerca."
	var point=Vector2(cell)
	var narrow=kind in ["road","wall","gate"]
	for b in s.buildings:
		var distance_sq=Vector2(b.x,b.y).distance_squared_to(point)
		if b.kind=="road" and kind!="road":
			if distance_sq<1:return "No puedes levantar un edificio encima de un camino."
			continue
		var minimum_sq=1.55*1.55 if kind=="road" and b.kind!="road" else 0.75*0.75 if narrow or b.kind in ["wall","gate"] else 9.0
		if distance_sq<minimum_sq:return "Deja algo de espacio entre las construcciones."
	if point.distance_squared_to(home(int(s.house)))>324:return "Construye cerca de tu poblado."
	if kind in ["woodcamp","quarry"]:
		var target_tile=1 if kind=="woodcamp" else 2
		var nearby=false
		for dy in range(-5,6):
			for dx in range(-5,6):
				var xx=cell.x+dx;var yy=cell.y+dy
				if _inside(xx,yy) and int(s.terrain[yy*W+xx])==target_tile:nearby=true;break
			if nearby:break
		if not nearby:return "Ese edificio debe estar cerca de árboles o piedra, según su uso."
	if s.resources.wood<cost[0] or s.resources.stone<cost[1]:return "Faltan materiales para construir."
	return ""

func build(kind: String, pos: Vector2) -> String:
	var error=placement_error(kind,pos)
	if not error.is_empty():return error
	var cell=Vector2i(pos.floor())
	var cost=Catalog.building(kind).cost
	s.resources.wood-=cost[0];s.resources.stone-=cost[1]
	# New pens do not create animals. The implicit four founders exist only
	# for already completed legacy pens until the first recorded transaction.
	if kind=="livestock_pen" and not s.crafting.get("herds",{}).has(str(int(s.house))):
		Craft.set_herd(self,int(s.house),Craft.herd_count(self,int(s.house)))
	generate_building(kind,cell.x,cell.y,int(s.house))
	s.buildings.back().progress=1.0 if kind=="road" else 0.12
	if kind!="road":guide_mark(GUIDE_BUILD)
	log_event("Ordenas construir "+{"tent":"una vivienda","farm":"un cultivo","store":"un almacén","watchtower":"una torre de vigilancia","woodcamp":"una cabaña de leñadores","quarry":"una cantera","barracks":"un campo de entrenamiento","road":"un tramo de camino"}.get(kind,Civ.building_name(kind,int(s.era)))+".","building")
	return "Camino terminado. Puedes seguir trazándolo; pulsa Esc para salir." if kind=="road" else "Obra comenzada. Los constructores la terminarán."

func relation(house: int) -> Dictionary:
	for r in s.relations:
		if r.house==house:return r
	return {}

func _enemies(a: Dictionary, b: Dictionary) -> bool:
	if a.house==b.house or a.health<=0 or b.health<=0 or Planet.away(self,int(a.id)) or Planet.away(self,int(b.id)):return false
	if s.exiled and (a.id==s.player or b.id==s.player):return false
	if not Society.detained(self,int(a.id)).is_empty() or not Society.detained(self,int(b.id)).is_empty():return false
	return Frontiers.status(self,int(a.house),int(b.house))=="war"

func declare_war(house: int) -> String:
	if not can_govern():return "Sin el trono no puedes declarar guerras."
	var rel=relation(house)
	if rel.is_empty() or _population_of(house)==0:return "No se encuentra un clan habitado."
	if rel.captured:return "Ese poblado ya acepta tu autoridad."
	if rel.status=="war":return "La guerra ya está en marcha."
	if s.resources.food<15:return "Necesitas 15 alimentos para preparar la incursión."
	if army_report().soldiers<2:return "Reúne al menos dos guardianes antes de iniciar una campaña."
	s.resources.food-=15;_begin_war(house,true)
	log_event("Declaras la guerra a "+s.families[house-1].name+". Tus guardianes se movilizan.","war")
	return "Los guerreros marchan. Puedes acompañarlos y combatir con Espacio."

func _begin_war(house: int,mobilize: bool):
	var rel=relation(house)
	rel.siege=0.0;rel.status="war";rel.captured=false;rel.tribute=0;rel.opinion=-70;s.stats.battles+=1;s.war_order="Avanzar";s.campaign_target=house
	if int(s.month)<int(rel.strategy.truce_until):
		s.legitimacy=maxf(0,float(s.legitimacy)-8);rel.grievance=minf(100,float(rel.grievance)+20)
	rel.strategy.war_since=int(s.month);rel.strategy.peace_offer=false;rel.strategy.intent="defend";rel.strategy.reason="Se prepara para defender el poblado."
	for a in s.agents:
		if mobilize and a.house==s.house and a.role=="Guardián" and not Planet.away(self,int(a.id)) and not is_detained(int(a.id)):a.raid=house;a.next_think=0
		elif a.house==house and a.role=="Guardián":a.next_think=0
func attack(target_id: int=0) -> String:
	var p=player()
	if p.is_empty() or p.health<=0:return "No puedes combatir ahora."
	if Districts.Visit.active(self) or (Districts.outside(self) and visible_agents().size()<2):return "No hay enemigos humanos en esta comarca."
	if p.age<16:return "Durante la regencia tu personaje aún no puede combatir."
	if is_detained(int(p.id)):return "No puedes combatir mientras estás en custodia."
	if p.energy<3:return "Estás demasiado cansado para combatir."
	var targets=visible_agents().duplicate()
	targets.sort_custom(func(a,b):
		var da=Vector2(a.x,a.y).distance_squared_to(Vector2(p.x,p.y));var db=Vector2(b.x,b.y).distance_squared_to(Vector2(p.x,p.y))
		var hostile_a=_enemies(p,a) and da<=4.84;var hostile_b=_enemies(p,b) and db<=4.84
		return hostile_a if hostile_a!=hostile_b else da<db)
	for enemy in targets:
		if enemy.id==p.id or (target_id>0 and enemy.id!=target_id) or enemy.health<=0 or enemy.age<16 or (Planet.away(self,int(enemy.id)) and not Caravan.away(self,int(enemy.id))) or is_detained(int(enemy.id)):continue
		if Vector2(p.x,p.y).distance_to(Vector2(enemy.x,enemy.y))>2.2:continue
		if enemy.house!=p.house and can_govern() and not relation(int(enemy.house)).is_empty() and relation(int(enemy.house)).status!="war":
			_begin_war(int(enemy.house),false);s.legitimacy=maxf(0,s.legitimacy-8)
			log_event("Una agresión de "+p.name+" inicia una guerra con "+s.families[int(enemy.house)-1].name+".","war")
		enemy.health=maxf(0,enemy.health-(15+p.skills[2]*2)*_defense_factor(enemy)*Civ.military(self,int(p.house)));p.skills[2]=minf(20,float(p.skills[2])+0.08);p.energy=maxf(0,float(p.energy)-3)
		_change_relationship(int(enemy.id),-18)
		if not _enemies(p,enemy):s.dialogue.tensions[str(int(enemy.id))]={"remaining":24.0,"cooldown":0.0}
		if enemy.house==p.house:
			s.legitimacy=maxf(0,s.legitimacy-5);Society.report_crime(self,int(p.id),int(enemy.id),"assault",false)
		return "Golpeas a "+enemy.name+"."
	return "Acércate a una persona adulta para golpear."

func peace(house: int) -> String:
	if not can_govern():return "No puedes negociar tratados sin el trono."
	var r=relation(house)
	if r.is_empty():return "No se encuentra ese clan."
	if r.status!="war":return "No hay una guerra activa con ese clan."
	if s.resources.food<12 and not bool(r.strategy.peace_offer):return "Necesitas 12 alimentos para ofrecer un acuerdo."
	var cost=0 if bool(r.strategy.peace_offer) else 12
	s.resources.food-=cost;r.siege=0.0;r.status="peace";r.opinion=maxf(0,r.opinion);r.grievance=0
	r.strategy.truce_until=int(s.month)+12;r.strategy.war_since=-1;r.strategy.peace_offer=false;r.strategy.intent="recover";r.strategy.reason="Las familias se recuperan tras la guerra."
	_recall_rival(house,int(s.house))
	for a in s.agents:
		if a.house==s.house and int(a.raid)==house:a.raid=0;a.next_think=0
	if int(s.campaign_target)==house:s.campaign_target=0;s.war_order="Defender"
	log_event("Los clanes firman la paz. Las pérdidas permanecen en su memoria.","diplomacy")
	return "Se ha firmado la paz."

func trade(house: int) -> String:
	if not can_govern():return "No puedes firmar acuerdos siendo ciudadano."
	var r=relation(house)
	if r.is_empty() or r.status=="war" or _population_of(house)==0:return "Primero necesitas un clan habitado y unas relaciones pacíficas."
	if r.status=="trade":return "El acuerdo comercial ya está activo."
	if r.captured:return "Ese clan ya paga tributo."
	r.status="trade";r.opinion=minf(100,float(r.opinion)+8);r.strategy.intent="trade";r.strategy.reason="El consejo ha aceptado intercambios regulares."
	log_event("Abres intercambios regulares con "+s.families[house-1].name+".","diplomacy")
	return "Intercambiarás 1 piedra por 2 alimentos cuando el vecino tenga reservas suficientes."

func _update_sieges(dt: float):
	for rel in s.relations:
		if rel.status!="war" or rel.captured:
			rel.siege=0.0;continue
		var defenders=0;var attackers=0
		var camp=home(int(rel.house))
		for a in s.agents:
			if a.health<=0 or Planet.away(self,int(a.id)) or is_detained(int(a.id)):continue
			if a.house==rel.house and a.age>=16 and a.role=="Guardián" and a.morale>=22:defenders+=1
			if a.house==s.house and a.role=="Guardián" and int(a.raid)==int(rel.house) and a.morale>=22 and Vector2(a.x,a.y).distance_to(camp)<6:attackers+=1
		var progress=float(rel.get("siege",0))
		if can_govern() and defenders<=1 and attackers>=2:
			progress=minf(100,progress+dt*(2.0+float(attackers-defenders)*0.75))
		else:progress=maxf(0,progress-dt*5.0)
		rel.siege=progress
		if progress>=100:
			rel.siege=0.0;rel.captured=true;rel.status="vassal";rel.tribute=3
			rel.strategy.war_since=-1;rel.strategy.peace_offer=false;rel.strategy.intent="tribute";rel.strategy.reason="El consejo se somete y sostiene a sus familias.";_recall_rival(int(rel.house))
			log_event(s.families[rel.house-1].name+" se somete y acepta pagar tributo.","war")
			for a in s.agents:
				if a.house==s.house and int(a.raid)==int(rel.house):a.raid=0;a.next_think=0
			if int(s.campaign_target)==int(rel.house):s.campaign_target=0;s.war_order="Defender"

func relationship(id: int) -> float:
	return float(s.social.get(str(int(s.player))+":"+str(id),0.0))

func _bond_key(first: int, second: int) -> String:
	return "%d:%d" % [mini(first,second),maxi(first,second)]

func social_bond(first: int, second: int) -> float:
	return float(s.get("bonds",{}).get(_bond_key(first,second),0.0))

func _bond_change(first: int, second: int, change: float) -> float:
	if first==second:return social_bond(first,second)
	var key=_bond_key(first,second)
	if not s.bonds.has(key) and s.bonds.size()>=2400:return 0.0
	var updated=clampf(float(s.bonds.get(key,0.0))+change,-100,100)
	s.bonds[key]=updated
	return updated

func social_contacts(id: int) -> Array:
	var contacts=[]
	for a in s.agents:
		if a.id==id or a.health<=0:continue
		var score=social_bond(id,int(a.id))
		if absf(score)>=5:contacts.append({"id":a.id,"name":a.name,"score":score})
	contacts.sort_custom(func(a,b):return absf(a.score)>absf(b.score))
	return contacts.slice(0,5)

func _population_of(house: int) -> int:
	var total=0
	for resident in s.agents:
		if int(resident.house)==house and resident.health>0:total+=1
	return total

func _choose_companion(a: Dictionary) -> Dictionary:
	var closest={}
	var best=-100.0
	var origin=Vector2(a.x,a.y)
	for other in _nearby(origin,8.0):
		if other.id==a.id or other.id==s.player or other.house!=a.house or other.health<=0:continue
		if int(other.get("mind",{}).get("last_social",-1))==int(s.month):continue
		var distance=origin.distance_to(Vector2(other.x,other.y))
		if distance>8.0 or not walkable(Vector2(other.x,other.y)):continue
		var bond=social_bond(int(a.id),int(other.id))
		if bond< -20:continue
		var family_bonus=18.0 if int(a.partner)==int(other.id) or a.children.has(other.id) or a.parents.has(other.id) else 0.0
		var score=bond*0.45+family_bonus-distance*2.0+float(other.traits[2])*5.0
		if score>best:best=score;closest=other
	return closest

func _social_visit(a: Dictionary):
	var mind=Mind.ensure(a,int(s.month))
	if int(mind.last_social)==int(s.month):a.next_think=0;return
	var other=person(int(mind.subject))
	if other.is_empty() or other.health<=0 or other.house!=a.house or Vector2(a.x,a.y).distance_to(Vector2(other.x,other.y))>2.2:
		mind.subject=0;a.next_think=0;return
	var target_mind=Mind.ensure(other,int(s.month))
	if int(target_mind.last_social)==int(s.month) or other.id==s.player:mind.subject=0;a.next_think=0;return
	# An encounter is reciprocal and cannot be farmed each simulation tick.
	mind.last_social=int(s.month);target_mind.last_social=int(s.month)
	var affinity=Mind.encounter(a,other)
	_bond_change(int(a.id),int(other.id),affinity)
	a.mood=clampf(float(a.mood)+(4.0 if affinity>0 else -2.0),0,100)
	other.mood=clampf(float(other.mood)+(3.0 if affinity>0 else -2.0),0,100)
	# A compassionate resident may share a carried ration, never create food.
	if float(a.carry.food)>=1.0 and other.hunger>65 and a.hunger<50 and affinity>0:
		a.carry.food-=1.0;other.hunger=maxf(0,float(other.hunger)-20.0)
		_bond_change(int(a.id),int(other.id),5.0)
		remember(other,a.name+" compartió parte de su comida.",3)
		remember(a,"Ayudó a "+other.name+" cuando tenía hambre.",2)
	a.next_think=0

func _update_minds():
	for a in s.agents:
		if a.health<=0 or a.id==s.player:continue
		var mind=Mind.ensure(a,int(s.month))
		var own=int(a.house)==int(s.house)
		var authority=float(s.legitimacy) if own else 60.0
		var old_goal=str(mind.goal)
		Mind.monthly(a,int(s.month),authority,int(s.get("tax_level",1)) if own else 1)
		if old_goal!=str(mind.goal):remember(a,"Ahora aspira a "+Mind.goal_label(str(mind.goal)).to_lower()+".")
		if own:
			a.loyalty=clampf(float(a.loyalty)-maxf(0.0,float(mind.grievance)-25.0)*0.035,0,100)

func citizen_opinion(id: int) -> String:
	var a=person(id)
	if a.is_empty():return ""
	return Mind.opinion(a,int(s.month))

func political_report() -> Dictionary:
	var result={"content":0,"concerned":0,"hostile":0,"voices":[]}
	for a in s.agents:
		if a.house!=s.house or a.id==s.ruler or a.age<16 or a.health<=0:continue
		var grievance=float(a.get("mind",{}).get("grievance",0))
		if grievance>=60:result.hostile+=1
		elif grievance>=25:result.concerned+=1
		else:result.content+=1
		if grievance>=25:result.voices.append({"id":int(a.id),"name":a.name,"grievance":grievance})
	result.voices.sort_custom(func(a,b):return a.grievance>b.grievance)
	result.voices=result.voices.slice(0,4)
	return result

func _social_month():
	# One local encounter per resident per month, not an all-pairs update every frame.
	_index_spatial();spatial_active=true
	var met={}
	for a in s.agents:
		if a.health<=0 or Planet.away(self,int(a.id)) or met.has(int(a.id)):continue
		var nearby=_nearby(Vector2(a.x,a.y),3.0)
		for i in range(nearby.size()):
			var b=nearby[posmod(i+int(s.month)+int(a.id),nearby.size())]
			if b.id==a.id or met.has(int(b.id)) or b.house!=a.house or b.health<=0 or Vector2(a.x,a.y).distance_to(Vector2(b.x,b.y))>3:continue
			met[int(a.id)]=true;met[int(b.id)]=true
			var affinity=Mind.encounter(a,b)
			var before=social_bond(int(a.id),int(b.id))
			var after=_bond_change(int(a.id),int(b.id),affinity)
			if before<35 and after>=35:
				remember(a,"Se ha hecho amigo de "+b.name+".",3)
				remember(b,"Se ha hecho amigo de "+a.name+".",3)
			if before>-25 and after<=-25:
				remember(a,"Comenzó una rivalidad con "+b.name+".",-3)
				remember(b,"Comenzó una rivalidad con "+a.name+".",-3)
			break
	spatial_active=false;step_people.clear();spatial.clear()

func _close_kin(a: Dictionary,b: Dictionary) -> bool:
	if a.id==b.id or a.parents.has(b.id) or b.parents.has(a.id) or a.children.has(b.id) or b.children.has(a.id):return true
	for parent in a.parents:
		if b.parents.has(parent):return true
		var ancestor=person(int(parent))
		if not ancestor.is_empty() and ancestor.parents.has(b.id):return true
	for parent in b.parents:
		var ancestor=person(int(parent))
		if not ancestor.is_empty() and ancestor.parents.has(a.id):return true
	return false

# Greedy maximum over eligible candidates, with no copied or sorted candidate array.
# Equal scores use the lower resident ID; no additional random draws.
func _best_household_candidate(a: Dictionary,candidates: Array) -> Dictionary:
	var best={}
	var best_score=-INF
	for b in candidates:
		if b.partner!=0 or a.id==b.id or a.house!=b.house:continue
		var gap=absf(float(a.age)-float(b.age))
		if gap>18:continue
		var bond=social_bond(int(a.id),int(b.id))
		if bond< -20:continue
		var score=bond-gap*2.0
		if not best.is_empty() and (score<best_score or (score==best_score and int(b.id)>=int(best.id))):continue
		if _close_kin(a,b):continue
		best=b;best_score=score
	return best

func _pair(a: Dictionary,b: Dictionary):
	a.partner=b.id;b.partner=a.id
	_bond_change(int(a.id),int(b.id),20)
	remember(a,"Forma un hogar con "+b.name+".",8);remember(b,"Forma un hogar con "+a.name+".",8)
	if a.id==s.player or b.id==s.player:
		a.royal=true;b.royal=true
		log_event(a.name+" y "+b.name+" forman un hogar.","family")

func propose_household(id: int) -> String:
	if not _near_person(id):return "Acércate a esa persona."
	var a=player();var b=person(id)
	if a.age<18 or b.age<18 or a.age>=55 or b.age>=55 or absf(a.age-b.age)>18:return "No es posible formar ese hogar por la edad."
	if a.partner!=0 or b.partner!=0:return "Alguno de los dos ya tiene pareja."
	if a.house!=b.house or _close_kin(a,b):return "No podéis formar un hogar dentro de estas circunstancias."
	if relationship(id)<30:return "Todavía no hay suficiente confianza (30)."
	_pair(a,b)
	return "Formas un hogar con "+b.name+". Vuestra historia continúa juntos."


func _change_relationship(id: int, amount: float):
	s.social[str(int(s.player))+":"+str(id)]=clampf(relationship(id)+amount,-100,100)
	_bond_change(int(s.player),id,amount*0.7)

func _near_person(id: int) -> bool:
	var a=person(id)
	var p=player()
	return not Districts.outside(self) and not Planet.away(self,id) and not a.is_empty() and not p.is_empty() and a.health>0 and id!=int(p.id) and Vector2(a.x,a.y).distance_to(Vector2(p.x,p.y))<=4.0

func request_description(id: int) -> String:
	var job=s.requests.get(str(id),{})
	if job.is_empty():return ""
	var labels={"food":"alimentos","wood":"maderas","stone":"piedras"}
	return "%d %s · vence en %d meses" % [int(job.amount),labels.get(job.resource,job.resource),maxi(0,int(job.deadline)-int(s.month))]

func ask_request(id: int) -> String:
	if not can_govern():return "Como ciudadano, no puedes comprometer las reservas del poblado."
	if not _near_person(id):return "Acércate a esa persona."
	var a=person(id)
	if a.house!=s.house or a.age<16:return "Solo un adulto de tu poblado puede hacerte un encargo."
	if s.requests.has(str(id)):return "Ya tienes un encargo de esta persona."
	if int(a.get("last_request",-12))+6>int(s.month):return "Esta persona aún no necesita otro favor."
	var resource="food" if a.hunger>40 else ("stone" if a.role in ["Cantero","Guardián"] else "wood")
	var amount=4 if resource=="stone" else 8
	s.requests[str(id)]={"resource":resource,"amount":amount,"deadline":int(s.month)+6,"giver":int(s.player)}
	a.last_request=s.month
	remember(a,"Pidió ayuda a "+player().name+".")
	return a.name+" pide "+request_description(id)+"."

func fulfill_request(id: int) -> String:
	if not can_govern():return "No controlas el almacén."
	if not _near_person(id):return "Acércate a quien solicitó la ayuda."
	var job=s.requests.get(str(id),{})
	if job.is_empty():return "No hay un encargo pendiente."
	if int(s.month)>=int(job.deadline):return "El plazo del encargo ha terminado."
	if int(job.get("giver",s.player))!=int(s.player):return "El encargo pertenecía a otro gobernante."
	var a=person(id)
	if a.house!=s.house:return "Esa persona ya no pertenece a tu poblado."
	if float(s.resources[job.resource])<float(job.amount):return "No tienes suficientes recursos."
	s.resources[job.resource]-=job.amount
	s.requests.erase(str(id))
	_change_relationship(id,15)
	a.loyalty=minf(100,float(a.loyalty)+8)
	if job.resource=="food":a.hunger=maxf(0,float(a.hunger)-35)
	Mind.adjust_grievance(a,-16.0,int(s.month))
	remember(a,"Recibió la ayuda prometida por "+player().name+".",12)
	log_event("Cumples el encargo de "+a.name+".","life")
	return a.name+" recordará que cumpliste tu palabra."

func _expire_requests():
	for key in s.requests.keys():
		var job=s.requests[key]
		if int(s.month)<int(job.deadline):continue
		var a=person(int(key))
		if not a.is_empty():
			var link=str(int(job.get("giver",s.player)))+":"+str(int(key))
			s.social[link]=clampf(float(s.social.get(link,0))-8,-100,100)
			Mind.adjust_grievance(a,14.0,int(s.month))
			_bond_change(int(job.get("giver",s.player)),int(a.id),-8.0)
			remember(a,"La ayuda prometida nunca llegó.",-5)
		s.requests.erase(key)

func assign_job(id: int, job: String) -> String:
	if not can_govern():return "No puedes asignar oficios sin gobernar."
	var a=person(id)
	if a.is_empty() or a.house!=s.house or a.age<16 or a.health<=0 or a.id==s.player or a.role=="Guardián":return "Elige un trabajador adulto que no esté en la guardia."
	if job not in CIVIL_JOBS:return "Oficio desconocido."
	if Civ.JOBS.has(job) and int(s.era)<int(Civ.JOBS[job]):return "Ese oficio todavía no se ha desbloqueado."
	if a.role==job:return "Ya tiene ese oficio."
	Craft.cancel(self,int(a.id))
	a.role=job;a.next_think=0
	remember(a,"Comenzó a trabajar como "+job.to_lower()+".")
	return a.name+" pasa a trabajar como "+job.to_lower()+"."

func talk(id: int) -> String:
	if not _near_person(id):return "Acércate a esa persona para conversar."
	var a=person(id)
	if a.last_talk==s.month:return a.name+": «Seguimos con lo hablado. Volvamos a reunirnos el próximo mes»."
	a.last_talk=s.month
	guide_mark(GUIDE_TALK)
	if a.house!=s.house and a.house!=player().house:return a.name+": «Habla con nuestro gobernante si deseas un acuerdo entre clanes»."
	_change_relationship(id,3+float(a.traits[2])*3)
	if can_govern():
		a.loyalty=minf(100,a.loyalty+3)
		Mind.adjust_grievance(a,-2.0,int(s.month))
	remember(a,"Conversó con "+player().name+".",3)
	if a.hunger>65:return a.name+": «El almacén está lejos de bastarnos. Necesitamos comida antes del frío»."
	if a.royal and a.id==s.heir and can_govern():return a.name+": «Quiero aprender a gobernar antes de heredar»."
	if relationship(id)>=40:return a.name+": «Sé que puedo contar contigo. Si necesitas algo, ven a verme»."
	if relationship(id)<-10:return a.name+": «Todavía recuerdo las promesas que no cumpliste»."
	if a.role=="Guardián":return a.name+": «Si marchamos, recuerda a quienes se quedan aquí»."
	return a.name+": «"+Mind.opinion(a,int(s.month))+"»"

func _create_dilemma():
	var options=[]
	var subject={}
	var locals=[]
	for a in s.agents:
		if a.house==s.house and a.id!=s.player and a.age>=16:locals.append(a)
	if not locals.is_empty():subject=locals[rng.randi_range(0,locals.size()-1)]
	var rel=s.relations[rng.randi_range(0,s.relations.size()-1)]
	var neighbor=s.families[rel.house-1]
	var voices=political_report().voices
	if not voices.is_empty() and float(voices[0].grievance)>=45.0:
		var critic=person(int(voices[0].id))
		if not critic.is_empty():
			options.append({"key":"petition","title":"Una petición de "+critic.name,"speaker":critic.name,"subject":critic.id,"body":citizen_opinion(int(critic.id))+" Pide que el consejo escuche a las familias que comparten su preocupación.","choices":[{"text":"Escuchar a las familias y responder a sus preocupaciones","effects":{"legitimacy":3,"mood":4,"personal_grievance":-20}},{"text":"Ignorar su petición","effects":{"legitimacy":-3,"mood":-3,"personal_grievance":12}}]})
	if s.resources.food<35:
		options.append({"key":"hunger","title":"El almacén se vacía","speaker":subject.get("name","El consejo"),"body":"Las reservas no alcanzan para todos. Los recolectores piden ayuda y los vecinos esperan una decisión.","choices":[{"text":"Repartir las reservas y organizar la cosecha","effects":{"food":-12,"legitimacy":8,"mood":9}},{"text":"Reservar comida para la familia gobernante","effects":{"food":5,"legitimacy":-14,"mood":-12}}]})
	if rel.status=="peace":
		options.append({"key":"neighbor","title":"Una mano tendida","speaker":neighbor.name,"body":"Un emisario propone abrir los caminos a cambio de alimentos. Un pacto podría aliviar la escasez de ambos clanes y también aumentar su influencia.","house":rel.house,"choices":[{"text":"Compartir alimentos y abrir intercambios","effects":{"food":-10,"opinion":16,"trade":1,"legitimacy":3}},{"text":"Mantener cerrados nuestros caminos","effects":{"opinion":-12,"grievance":9,"legitimacy":1}}]})
	if int(s.heir)>0:
		var child=person(int(s.heir))
		if not child.is_empty():options.append({"key":"heir","title":"El futuro del clan","speaker":child.name,"body":child.name+" quiere acompañarte para aprender. El consejo propone que dediques recursos a su educación. Lo que aprenda cambiará su futuro gobierno.","subject":child.id,"choices":[{"text":"Formación diplomática y conocimiento","effects":{"food":-6,"wisdom":1,"legitimacy":2}},{"text":"Entrenamiento y liderazgo militar","effects":{"food":-6,"martial":1,"legitimacy":2}},{"text":"Aplazar la formación hasta tener reservas","effects":{"legitimacy":-1}}]})
	if army_report().soldiers>=3:
		options.append({"key":"guard","title":"La guardia pide más provisiones","speaker":subject.get("name","La guardia"),"body":"Los soldados temen pasar hambre durante la siguiente campaña. Los agricultores dicen que ya no pueden sostener tantas bocas sin ayuda.","choices":[{"text":"Recompensar a la guardia y abrir los almacenes","effects":{"food":-20,"legitimacy":4,"mood":3}},{"text":"Negar las raciones y amenazar a quien proteste","effects":{"food":7,"legitimacy":-10,"mood":-11}}]})
	if s.legitimacy<52:
		options.append({"key":"protest","title":"Voces contra la corona","speaker":subject.get("name","Los vecinos"),"body":"Algunas familias dicen que tus decisiones favorecen a tus aliados. Una reunión pública podría calmar los ánimos, pero te obligaría a ceder recursos.","choices":[{"text":"Escucharlos y reparar los agravios","effects":{"food":-14,"legitimacy":12,"mood":7}},{"text":"Prohibir las reuniones","effects":{"legitimacy":-14,"mood":-14,"wood":5}}]})
	if s.month>48:
		options.append({"key":"drought","title":"Un año de cosechas inciertas","speaker":subject.get("name","El consejo"),"body":"Los campos han rendido menos. Alguien propone reservar semillas y aplazar las obras; los constructores temen quedarse sin trabajo.","choices":[{"text":"Guardar semillas y sostener las familias","effects":{"wood":-12,"food":12,"legitimacy":3}},{"text":"Continuar las obras a cualquier precio","effects":{"wood":8,"food":-16,"legitimacy":-4,"mood":-5}}]})
	if not s.society.fires.is_empty():
		options.append({"key":"brigade","title":"Cubos junto a la hoguera","speaker":"La brigada","body":"El fuego amenaza los hogares. Hace falta preparar equipos y repartir alimento a quienes intentan apagarlo.","choices":[{"text":"Proveer a la brigada · 8 alimentos y 6 maderas","effects":{"food":-8,"wood":-6,"fire_relief":20,"legitimacy":3}},{"text":"Confiar en los medios que ya tiene el poblado","effects":{"legitimacy":-2}}]})
	if int(s.era)>=9:
		options.append({"key":"health","title":"El precio de crecer","speaker":"La casa de cuidados","body":"La actividad del poblado exige mejores condiciones de salud. El consejo propone destinar materiales a cuidados y mantenimiento.","choices":[{"text":"Preparar los servicios · 12 piedras y 8 alimentos","effects":{"stone":-12,"food":-8,"public_health":5,"mood":4}},{"text":"Aplazar las mejoras","effects":{"mood":-3}}]})
	if int(s.era)>=9 and _built_count("power",int(s.house))>0:
		options.append({"key":"network","title":"Una red que necesita cuidados","speaker":"Los ingenieros","body":"Mantener la infraestructura cuesta madera y trabajo. La red puede repararse ahora o seguir dependiendo del mantenimiento cotidiano.","choices":[{"text":"Reparar la red · 15 maderas","effects":{"wood":-15,"restore_utility":40,"knowledge":10}},{"text":"Mantener el servicio con los equipos actuales","effects":{"legitimacy":-1}}]})
	if int(s.era)>=9 and Civ.has_tech(self,int(s.house),"computing"):
		options.append({"key":"archive","title":"La memoria del poblado","speaker":"La casa del saber","body":"Los investigadores quieren compartir sus archivos con los jóvenes. El proyecto consume recursos, pero permite conservar y enseñar lo aprendido por generaciones anteriores.","choices":[{"text":"Abrir los archivos · 10 alimentos","effects":{"food":-10,"knowledge":35,"mood":3}},{"text":"Reservar los recursos para otras necesidades","effects":{"legitimacy":-1}}]})
	options.append({"key":"justice","title":"Un conflicto junto a la hoguera","speaker":subject.get("name","El consejo"),"body":"Dos familias discuten por la madera que alguien dejó secando. Una asegura haberla recogido; la otra la necesita para proteger a sus hijos del frío.","choices":[{"text":"Escucharlas y compensar con madera del almacén","effects":{"wood":-8,"legitimacy":7,"mood":5}},{"text":"Dar la razón a quien la recogió","effects":{"legitimacy":2,"mood":-3}},{"text":"Requisar la madera para el clan","effects":{"wood":7,"legitimacy":-8,"mood":-6}}]})
	s.pending=options[rng.randi_range(0,options.size()-1)]
	s.next_event=s.month+5+rng.randi_range(0,4)

func choice_error(choice: int) -> String:
	if s.pending.is_empty() or choice<0 or choice>=s.pending.choices.size():return "Decisión no válida."
	var effects=s.pending.choices[choice].effects
	for key in ECON_KEYS:
		if float(effects.get(key,0))<0 and float(s.resources[key])< -float(effects[key]):
			return "Faltan %d de %s." % [ceili(-float(effects[key])-float(s.resources[key])),{"food":"comida","wood":"madera","stone":"piedra","knowledge":"saber"}[key]]
	return ""

func choice_summary(choice: int) -> String:
	var effects=s.pending.choices[choice].effects
	var labels={"food":"comida","wood":"madera","stone":"piedra","knowledge":"saber","legitimacy":"autoridad","mood":"ánimo","opinion":"opinión","grievance":"agravio","wisdom":"diplomacia","martial":"combate","personal_grievance":"descontento","fire_relief":"extinción","restore_utility":"infraestructura","public_health":"salud"}
	var parts=[]
	for key in effects:
		if labels.has(key):parts.append("%+d %s" % [int(effects[key]),labels[key]])
	return " · ".join(parts)

func resolve_choice(choice: int) -> String:
	if not can_govern():return "Ya no decides en el consejo: debes recuperar la autoridad."
	if s.pending.is_empty():return "El consejo no tiene asuntos pendientes."
	if choice<0 or choice>=s.pending.choices.size():return "Decisión no válida."
	var error=choice_error(choice)
	if not error.is_empty():return error
	var event=s.pending
	var decision=event.choices[choice]
	var effects=decision.effects
	for key in ["food","wood","stone","knowledge"]:
		if effects.has(key):s.resources[key]=maxf(0,s.resources[key]+effects[key])
	s.legitimacy=clampf(s.legitimacy+effects.get("legitimacy",0),0,100)
	if effects.has("fire_relief"):
		for fire in s.society.fires.duplicate():
			if fire.house==s.house:
				fire.heat=maxf(0,float(fire.heat)-float(effects.fire_relief))
				if fire.heat<=0:s.society.fires.erase(fire)
	if effects.has("restore_utility"):s.families[int(s.house)-1]["utility"]=minf(100,float(s.families[int(s.house)-1].get("utility",0))+float(effects.restore_utility))
	for a in s.agents:
		if a.house!=s.house:continue
		if a.health>0:a.health=minf(100,a.health+float(effects.get("public_health",0)))
		a.mood=clampf(a.mood+effects.get("mood",0),0,100)
		if a.id==s.player:continue
		var reaction=Mind.policy_reaction(a,float(effects.get("mood",0)),float(effects.get("legitimacy",0)))
		Mind.adjust_grievance(a,-reaction,int(s.month))
		if absf(reaction)>=5:
			remember(a,("Aprobó: " if reaction>0 else "Rechazó: ")+str(decision.text)+".")
	if event.has("house"):
		var rel=relation(int(event.house));rel.opinion=clampf(rel.opinion+effects.get("opinion",0),-100,100);rel.grievance+=effects.get("grievance",0)
		if effects.get("trade",0)>0 and rel.status=="peace":rel.status="trade"
		if effects.get("grievance",0)>0:rel.grievance=minf(100,float(rel.grievance))
	if event.has("subject"):
		var a=person(int(event.subject))
		if not a.is_empty():
			a.skills[2]+=effects.get("martial",0);a.skills[3]+=effects.get("wisdom",0)
			Mind.adjust_grievance(a,float(effects.get("personal_grievance",0)),int(s.month))
			remember(a,"El consejo decidió: "+decision.text+".",5 if float(effects.get("personal_grievance",0))<=0 else -5)
	log_event(event.title+": "+decision.text+".","decision")
	s.pending={}
	return "Tu decisión pasa a formar parte de la historia."

func log_event(text: String, kind: String = "life"):
	s.events.push_front({"month":s.month,"text":text,"kind":kind})
	if s.events.size()>160:s.events.resize(160)

func _init_economy():
	if not s.has("economy"):
		s.economy={"auto_jobs":false,"history":[],"previous":s.resources.duplicate(true),"last_auto":-12}
	if not s.has("rival_stocks"):s.rival_stocks={}
	if not s.has("bonds"):s.bonds={}
	for rel in s.relations:
		_rival_stock(int(rel.house))
		if not rel.has("strategy"):
			rel["strategy"]=ClanMind.fresh(int(s.month))
			if rel.status=="war":rel.strategy.war_since=int(s.month)

func _rival_stock(house: int) -> Dictionary:
	var key=str(house)
	if not s.rival_stocks.has(key):s.rival_stocks[key]={"food":65.0,"wood":35.0,"stone":15.0,"knowledge":0.0}
	return s.rival_stocks[key]

# A transient partition of living residents, preserving simulation order.
func _living_residents_by_house() -> Dictionary:
	var groups={}
	for a in s.agents:
		if a.health<=0:continue
		var house=int(a.house)
		if not groups.has(house):groups[house]=[]
		groups[house].append(a)
	return groups

func _rival_month():
	# Rival residents bring goods to their own stockpiles. Their councils invest locally.
	var groups=_living_residents_by_house()
	for rel in s.relations:
		var house=int(rel.house)
		var stock=_rival_stock(house)
		var residents=groups.get(house,[])
		var population=residents.size()
		if population==0:continue
		var workers=[]
		for a in residents:
			if a.age>=16 and a.role not in ["Guardián","Gobernante"] and not Planet.away(self,int(a.id)):workers.append(a)
		_assign_rival_service(house,workers)
		if s.month%12==0 and rel.status!="war":_rival_birth(house,population,stock,residents)
		# A small background harvest represents domestic plots outside the visible fields.
		stock.food+=float(workers.size())*0.7*float(s.region.fertility)
		if s.month%6!=0 or rel.status=="war" or s.buildings.size()>=165:continue
		var unfinished=false
		for b in s.buildings:
			if b.house==house and b.progress<1:unfinished=true;break
		if unfinished or workers.is_empty():continue
		var kind=_rival_build_priority(house,population,stock)
		if kind.is_empty():continue
		var cost=Catalog.building(kind).cost
		if stock.wood<cost[0] or stock.stone<cost[1]:continue
		var center=home(house)
		var built=false
		for dy in range(-5,6):
			if built:break
			for dx in range(-5,6):
				var cell=Vector2i(center)+Vector2i(dx,dy)
				if not _inside(cell.x,cell.y) or int(s.terrain[cell.y*W+cell.x])!=0:continue
				var plot_error=Land.error(self,Vector2(cell),kind) if kind in Land.RURAL else Land.overlap_error(self,kind,Vector2(cell))
				if not plot_error.is_empty():continue
				var free=true
				for b in s.buildings:
					if Vector2(b.x,b.y).distance_to(Vector2(cell))<3.0:free=false;break
				if not free:continue
				stock.wood-=cost[0];stock.stone-=cost[1]
				generate_building(kind,cell.x,cell.y,house)
				s.buildings.back().progress=0.12
				for worker in workers:
					if worker.role in ["Recolector","Leñador","Cantero","Agricultor","Constructor"]:worker.role="Constructor";worker.next_think=0;break
				log_event(s.families[house-1].name+" comienza una obra propia.","world")
				built=true;break

func _rival_birth(house: int,population: int,stock: Dictionary,residents: Array=[]):
	if population>=8+_built_count("tent",house)*8 or s.agents.size()>=90 or stock.food<35:return
	# The indexed loop visits only the original residents; the birth ends it.
	var candidates=s.agents if residents.is_empty() else residents
	for i in range(candidates.size()):
		var a=candidates[i]
		if a.house!=house or a.health<=0 or a.age<19 or a.age>48 or a.partner<=a.id or Planet.away(self,int(a.id)):continue
		var b=person(int(a.partner))
		if b.is_empty() or b.health<=0 or b.house!=house or b.age<19 or b.age>48 or Planet.away(self,int(b.id)) or s.month-maxi(int(a.last_birth),int(b.last_birth))<36:continue
		if rng.randf()>0.40:continue
		var child=_person(house,0,"Aprendiz",home(house))
		child.parents=[a.id,b.id];child.generation=maxi(int(a.generation),int(b.generation))+1
		child.royal=a.royal or b.royal
		a.children.append(child.id);b.children.append(child.id);a.last_birth=s.month;b.last_birth=s.month
		stock.food-=6;s.stats.births+=1
		remember(a,"Nació "+child.name+".",8);remember(b,"Nació "+child.name+".",8)
		log_event("Nace "+child.name+" en "+s.families[house-1].name+".","family")
		break

func _record_economy():
	var delta={}
	for key in ECON_KEYS:delta[key]=float(s.resources[key])-float(s.economy.previous.get(key,0))
	s.economy.history.push_front({"month":int(s.month),"delta":delta,"stock":s.resources.duplicate(true)})
	if s.economy.history.size()>24:s.economy.history.resize(24)
	s.economy.previous=s.resources.duplicate(true)

func toggle_auto_jobs() -> String:
	if not can_govern():return "Solo el gobierno puede delegar oficios."
	s.economy.auto_jobs=not bool(s.economy.auto_jobs)
	return "El consejo ajustará los oficios cada tres meses si escasean recursos." if s.economy.auto_jobs else "Los oficios vuelven a gestionarse manualmente."

func _auto_jobs():
	if int(s.month)-int(s.economy.last_auto)<3:return
	var jobs={}
	var candidate={}
	for a in s.agents:
		if a.house!=s.house or a.id==s.player or a.age<16 or a.health<=0 or a.role not in CIVIL_JOBS or Planet.away(self,int(a.id)):continue
		jobs[a.role]=int(jobs.get(a.role,0))+1
	var target=""
	if s.resources.food<maxf(35.0,_population_of(int(s.house))*3.0):target="Agricultor" if _built_count("farm",int(s.house))>0 else "Recolector"
	elif s.resources.wood<20:target="Leñador"
	elif s.resources.stone<12:target="Cantero"
	else:
		for b in s.buildings:
			if b.house==s.house and b.progress<1:target="Constructor";break
	if target.is_empty() or int(jobs.get(target,0))>=3:return
	for a in s.agents:
		if a.house!=s.house or a.id==s.player or a.age<16 or a.health<=0 or a.role not in CIVIL_JOBS or a.role==target or Planet.away(self,int(a.id)):continue
		if int(jobs.get(a.role,0))>1:candidate=a;break
	if candidate.is_empty():return
	assign_job(int(candidate.id),target)
	s.economy.last_auto=s.month
	log_event("El consejo reasigna a "+candidate.name+" como "+target.to_lower()+" por necesidad del poblado.","building")

func validate(raw) -> bool:
	if not raw is Dictionary or raw.get("format","")!="genesis-linajes" or raw.get("version",0)!=1:return false
	for key in ["terrain","agents","buildings","families","relations","events","memorial"]:
		if not raw.has(key) or not raw[key] is Array:return false
	if raw.terrain.size()!=W*H or raw.agents.size()>160 or raw.buildings.size()>180 or raw.families.size()>30 or raw.events.size()>160:return false
	if not raw.has_all(["resources","region","stats","pending","legitimacy","clan"]) or not raw.resources is Dictionary or not raw.region is Dictionary:return false
	if not raw.region.has_all(["name","biome","fertility","winter","lon","lat"]):return false
	for key in ["fertility","winter","lon","lat"]:
		if not Checks.number(raw.region[key]):return false
	if not raw.region.name is String or not raw.region.biome is String:return false
	if not Checks.number(raw.get("legitimacy")) or raw.legitimacy<0 or raw.legitimacy>100 or not raw.get("clan") is String or raw.clan.length()>50:return false
	if raw.region.fertility<=0 or raw.region.fertility>5 or raw.region.winter<0 or absf(raw.region.lon)>180 or absf(raw.region.lat)>90:return false
	for module in [["manual_action",Manual],["calendar",Clock],["dialogue",Dialogue],["planet",Planet],["fauna",Fauna]]:
		if raw.has(module[0]) and not module[1].valid(raw[module[0]]):return false
	if raw.has("research") and not Research.valid(raw.research,raw.families.size()):return false
	if raw.has("last_work_message") and (not raw.last_work_message is String or raw.last_work_message.length()>400):return false
	if raw.has("onboarding_seen") and not raw.onboarding_seen is bool:return false
	for field in ["next_council_day","saved_at","support","personal_food","last_job","last_training","last_tax_change","milestones","objective","tax_level","campaign_target","last_arrival"]:
		if raw.has(field) and not Checks.number(raw[field]):return false
	if raw.has("tax_level") and (not Checks.integer(raw.tax_level) or raw.tax_level<0 or raw.tax_level>2):return false
	if raw.has("objective") and (not Checks.integer(raw.objective) or raw.objective<0 or raw.objective>4):return false
	if raw.has("exiled") and not raw.exiled is bool:return false
	if raw.has("war_order") and raw.war_order not in ["Avanzar","Defender","Retirada"]:return false
	if raw.has("rng") and not ((raw.rng is String and raw.rng.is_valid_int()) or Checks.number(raw.rng)):return false
	if raw.has("completed_objectives"):
		if not raw.completed_objectives is Array or raw.completed_objectives.size()>5:return false
		var seen={}
		for objective in raw.completed_objectives:
			if not Checks.integer(objective) or objective<0 or objective>4 or seen.has(objective):return false
			seen[objective]=true
	if raw.pending is Dictionary and not raw.pending.is_empty():
		if not raw.pending.has_all(["title","speaker","body","choices"]) or not raw.pending.choices is Array or raw.pending.choices.is_empty() or raw.pending.choices.size()>8:return false
		for field in ["title","speaker","body"]:
			if not raw.pending[field] is String:return false
		for field in ["house","subject"]:
			if raw.pending.has(field) and not Checks.integer(raw.pending[field]):return false
		if raw.pending.has("house") and (raw.pending.house<1 or raw.pending.house>raw.families.size()):return false
		for choice in raw.pending.choices:
			if not choice is Dictionary or not choice.get("text") is String or not choice.get("effects") is Dictionary:return false
			for value in choice.effects.values():
				if not Checks.number(value):return false
	if raw.has("guide_flags") and (not Checks.number(raw.guide_flags) or raw.guide_flags!=int(raw.guide_flags) or raw.guide_flags<0 or raw.guide_flags>GUIDE_ALL):return false
	if raw.has("guide_lessons") and (not Checks.integer(raw.guide_lessons) or raw.guide_lessons<0 or raw.guide_lessons>1023):return false
	if raw.has("tutorial") and not raw.tutorial is bool:return false
	if raw.has("bonds"):
		if not raw.bonds is Dictionary or raw.bonds.size()>2400:return false
		for key in raw.bonds:
			if not key is String or key.split(":").size()!=2 or not Checks.number(raw.bonds[key]) or absf(float(raw.bonds[key]))>100:return false
	if raw.has("economy"):
		var eco=raw.economy
		if not eco is Dictionary or not eco.has_all(["auto_jobs","history","previous","last_auto"]):return false
		if not eco.history is Array or eco.history.size()>24 or not _stock_valid(eco.previous) or not eco.auto_jobs is bool or not Checks.number(eco.last_auto):return false
		for item in eco.history:
			if not item is Dictionary or not Checks.number(item.get("month")) or not _stock_valid(item.get("stock")) or not _stock_valid(item.get("delta"),true):return false
	if raw.has("rival_stocks"):
		if not raw.rival_stocks is Dictionary or raw.rival_stocks.size()>30:return false
		for stock in raw.rival_stocks.values():
			if not _stock_valid(stock):return false
	for key in ["seed","month","chapter","difficulty","player","house","next_id","next_building","heir","era","next_event","last_coup"]:
		if not raw.has(key) or not Checks.integer(raw[key]):return false
	if raw.month<0 or raw.chapter<1 or (raw.difficulty<0 or raw.difficulty>2):return false
	if int(raw.house)<1 or int(raw.house)>raw.families.size() or int(raw.era)<0 or int(raw.era)>Civ.max_era(raw):return false
	if raw.relations.is_empty() or raw.relations.size()>30 or raw.memorial.size()>80 or not raw.get("stats",{}) is Dictionary or not raw.get("pending",{}) is Dictionary:return false
	for key in ["births","deaths","decisions","succession","battles"]:
		if not Checks.integer(raw.stats.get(key)) or raw.stats[key]<0:return false
	if not raw.get("social",{}) is Dictionary or not raw.get("requests",{}) is Dictionary:return false
	if raw.get("social",{}).size()>25600 or raw.get("requests",{}).size()>160:return false
	for key in raw.get("requests",{}):
		var req=raw.requests[key]
		if not req is Dictionary or req.get("resource","") not in ["food","wood","stone"]:return false
		if not Checks.number(req.get("amount")) or float(req.amount)<=0:return false
		if not Checks.number(req.get("deadline")):return false
		if req.has("giver") and not Checks.number(req.giver):return false
	for i in range(raw.families.size()):
		var family=raw.families[i]
		if not family is Dictionary or not family.has_all(["id","name","leader","color","status"]):return false
		if not Checks.integer(family.id) or family.id!=i+1 or not Checks.integer(family.leader) or family.leader<0 or not family.name is String or not family.color is String:return false
	for b in raw.buildings:
		if not b is Dictionary or not b.has_all(["id","kind","x","y","house","progress"]):return false
		if not Checks.integer(b.x) or not Checks.integer(b.y):return false
		if not Checks.integer(b.house) or not Checks.integer(b.id):return false
		if not _inside(int(b.x),int(b.y)) or int(b.house)<1 or int(b.house)>raw.families.size():return false
		if b.kind not in ["hearth","camp","tent","farm","store","woodcamp","quarry","barracks","watchtower","road"] and not Civ.BUILDINGS.has(b.kind):return false
		if b.has("integrity") and (not Checks.number(b.integrity) or b.integrity<0 or b.integrity>100):return false
		if not Checks.number(b.progress) or float(b.progress)<0 or float(b.progress)>1:return false
	for rel in raw.relations:
		if not rel is Dictionary or not rel.has_all(["house","status","opinion","grievance","tribute","captured"]):return false
		if not Checks.integer(rel.house) or not Checks.number(rel.opinion) or not Checks.number(rel.grievance) or not Checks.number(rel.tribute):return false
		if rel.has("siege") and (not Checks.number(rel.siege) or rel.siege<0 or rel.siege>100):return false
		if rel.has("strategy") and not ClanMind.valid(rel.strategy):return false
		if int(rel.house)<1 or int(rel.house)>raw.families.size() or rel.status not in ["peace","war","trade","vassal"]:return false
	for key in ["food","wood","stone","knowledge"]:
		if not raw.resources.has(key) or not (raw.resources[key] is int or raw.resources[key] is float) or not is_finite(float(raw.resources[key])) or float(raw.resources[key])<0:return false
	for tile in raw.terrain:
		if not Checks.integer(tile) or int(tile)<0 or int(tile)>3:return false
	var ids={}
	for a in raw.agents:
		if not a is Dictionary:return false
		for key in ["id","name","house","age","look","x","y","health","hunger","energy","mood","loyalty","traits","skills","parents","children","partner","royal","generation","task","reason","target","path","pi","carry","work","memories","next_think","thoughts","friend","last_birth","last_talk","raid","role"]:
			if not a.has(key):return false
		if not Checks.integer(a.id) or not Checks.integer(a.house):return false
		if int(a.house)<1 or int(a.house)>raw.families.size():return false
		if ids.has(int(a.id)) or int(a.id)<=0 or not a.name is String or a.name.length()>50:return false
		ids[int(a.id)]=true
		for key in ["x","y","health","hunger","energy","mood","loyalty","age"]:
			if not (a[key] is int or a[key] is float) or not is_finite(float(a[key])):return false
		if a.x<0 or a.x>=W or a.y<0 or a.y>=H or a.age<0 or a.health<0 or a.health>100:return false
		for field in ["hunger","energy","mood","loyalty"]:
			if a[field]<0 or a[field]>100:return false
		for field in ["work_period","rest_period","meal_day","last_praise_day"]:
			if a.has(field) and (not Checks.integer(a[field]) or a[field]< -1):return false
		if a.has("unit") and a.unit not in ["guard","spearman","archer"]:return false
		if not a.royal is bool:return false
		if not a.look is Dictionary or not a.traits is Array or a.traits.size()!=4 or not a.skills is Array or a.skills.size()!=4:return false
		if a.has("mind") and not Mind.valid(a.mind):return false
		for field in ["parents","children","target","path","memories","thoughts"]:
			if not a[field] is Array:return false
		if a.target.size()!=2 or a.path.size()>W*H or a.memories.size()>6 or a.thoughts.size()>3:return false
		for value in a.target:
			if not Checks.number(value):return false
		for point in a.path:
			if not point is Array or point.size()!=2:return false
			if not Checks.number(point[0]) or not Checks.number(point[1]):return false
		for field in ["parents","children"]:
			for link in a[field]:
				if not Checks.integer(link):return false
		for key in ["gender","eyes","accessory"]:
			if a.look.has(key) and (not Checks.integer(a.look[key]) or a.look[key]<0 or a.look[key]>(5 if key=="accessory" else 3)):return false
		if a.has("former_role") and not a.former_role is String:return false
		if not a.role is String or not a.task is String or not a.reason is String or not Checks.number(a.work):return false
		for key in ["last_manual_work","last_rest","last_meal","morale","equipment","ambition","bond","last_support","last_request"]:
			if a.has(key) and not Checks.number(a[key]):return false
		if not a.carry is Dictionary or not a.carry.has_all(["food","wood","stone"]):return false
		for key in ["food","wood","stone"]:
			if not Checks.number(a.carry[key]) or a.carry[key]<0:return false
		for value in a.traits+a.skills:
			if not Checks.number(value):return false
		for key in ["generation","partner","pi","friend","last_birth","last_talk","raid"]:
			if not Checks.integer(a[key]):return false
		if not Checks.number(a.next_think) or a.pi<0 or a.pi>a.path.size():return false
		for memory in a.memories:
			if not memory is Dictionary or not Checks.number(memory.get("month")) or not memory.get("text") is String:return false
		for thought in a.thoughts:
			if not thought is Dictionary or not thought.get("task") is String or not Checks.number(thought.get("value")):return false
		for key in ["skin","hair","style","beard","cloth"]:
			if not Checks.integer(a.look.get(key)) or a.look[key]<0 or a.look[key]>6:return false
	for link in raw.get("social",{}).values():
		if not Checks.number(link):return false
	for e in raw.events:
		if not e is Dictionary or not Checks.number(e.get("month")) or not e.get("text") is String or not e.get("kind") is String:return false
	for dead in raw.memorial:
		if not dead is Dictionary or not dead.get("name") is String or not Checks.number(dead.get("age")):return false
	if not ids.has(int(raw.get("player",0))):return false
	if raw.has("manual_action") and not raw.manual_action.is_empty() and not ids.has(int(raw.manual_action.actor)):return false
	if raw.has("dialogue"):
		for field in ["orders","gifts"]:
			for id in raw.dialogue.get(field,{}):
				if not ids.has(int(id)):return false
	if raw.has("planet"):
		var travelers={}
		for mission in raw.planet.missions:
			for id in mission.people:
				if not ids.has(int(id)) or travelers.has(int(id)) or int(id)==int(raw.player):return false
				travelers[int(id)]=true
	if raw.has("civilization") and not Civ.valid(raw.civilization):return false
	if raw.has("crafting"):
		if not Craft.valid(raw.crafting,raw.families.size()):return false
		for key in raw.crafting.jobs:
			if not ids.has(int(key)):return false
	if raw.has("society"):
		if not Society.valid(raw.society):return false
		for fire in raw.society.fires:
			if fire.house<1 or fire.house>raw.families.size():return false
		for case in raw.society.cases:
			if case.house<1 or case.house>raw.families.size():return false
	if raw.has("frontiers") and not Frontiers.valid(raw.frontiers,raw.families.size()):return false
	if raw.has("game_over") and not raw.game_over is bool:return false
	if raw.has("game_over_reason") and (not raw.game_over_reason is String or raw.game_over_reason.length()>1000):return false
	if raw.has("regent") and not Checks.integer(raw.regent):return false
	for family in raw.families:
		if family.has("era") and (not Checks.integer(family.era) or family.era<0 or family.era>Civ.max_era(raw)):return false
		if family.has("utility") and (not Checks.number(family.utility) or family.utility<0 or family.utility>100):return false
		if family.has("technologies") and not Civ.tech_valid(family.technologies):return false
		if family.has("research_spent") and (not Checks.number(family.research_spent) or family.research_spent<0):return false
	for id in ids:
		if int(raw.next_id)<=int(id):return false
	var building_ids={}
	for b in raw.buildings:
		if int(b.id)<=0 or int(raw.next_building)<=int(b.id) or building_ids.has(int(b.id)):return false
		building_ids[int(b.id)]=true
	if raw.has("ruler") and (not Checks.integer(raw.ruler) or not ids.has(int(raw.ruler))):return false
	if raw.has("districts") and not Districts.valid(raw.districts,raw):return false
	if raw.has("month_progress") and (not Checks.number(raw.month_progress) or raw.month_progress<0 or raw.month_progress>=20):return false
	return true

func _stock_valid(value, signed: bool = false) -> bool:
	if not value is Dictionary:return false
	for key in ECON_KEYS:
		if not value.has(key) or not Checks.number(value[key]) or (not signed and value[key]<0):return false
	return true

func restore(raw) -> bool:
	if not validate(raw):return false
	s=raw.duplicate(true)
	Civ.migrate(s)
	s["game_over"]=bool(s.get("game_over",false));s["game_over_reason"]=str(s.get("game_over_reason",""));s["regent"]=int(s.get("regent",0))
	# JSON numbers arrive as floats. Restore counters before modulo and indexing.
	for key in ["version","seed","month","chapter","difficulty","player","house","next_id","next_building","heir","era","next_event","last_coup"]:s[key]=int(s[key])
	s["guide_flags"]=int(s.get("guide_flags",0))
	s["guide_lessons"]=int(s.get("guide_lessons",0))
	s["tutorial"]=bool(s.get("tutorial",true))
	s["onboarding_seen"]=bool(s.get("onboarding_seen",true))
	s["exiled"]=bool(s.get("exiled",false))
	s["support"]=float(s.get("support",0))
	s["ruler"]=int(s.get("ruler",s.player))
	s["war_order"]=str(s.get("war_order","Avanzar"))
	s["milestones"]=int(s.get("milestones",0))
	s["tax_level"]=int(s.get("tax_level",1))
	s["last_tax_change"]=int(s.get("last_tax_change",-12))
	s["personal_food"]=float(s.get("personal_food",0))
	s["last_job"]=int(s.get("last_job",-1))
	s["objective"]=int(s.get("objective",posmod(int(s.seed),5)))
	s["campaign_target"]=int(s.get("campaign_target",0))
	s["last_training"]=int(s.get("last_training",-12))
	s["completed_objectives"]=[] if not s.get("completed_objectives",[]) is Array else s.get("completed_objectives",[])
	for i in range(s.completed_objectives.size()):s.completed_objectives[i]=int(s.completed_objectives[i])
	s["social"]=s.get("social",{})
	s["requests"]=s.get("requests",{})
	for b in s.buildings:
		for key in ["id","house","x","y"]:b[key]=int(b[key])
	for family in s.families:
		for key in ["id","leader"]:family[key]=int(family[key])
	for rel in s.relations:rel.house=int(rel.house)
	for a in s.agents:
		for key in ["id","house","generation","partner","pi","friend","last_birth","last_talk","raid"]:a[key]=int(a[key])
		a["morale"]=float(a.get("morale",80))
		a["equipment"]=int(a.get("equipment",0))
		a["former_role"]=str(a.get("former_role","Recolector"))
		a["ambition"]=float(a.get("ambition",0.5))
		a["bond"]=float(a.get("bond",50))
		a["last_support"]=int(a.get("last_support",-99))
		a["last_request"]=int(a.get("last_request",-12))
		for field in ["parents","children"]:
			for i in range(a[field].size()):a[field][i]=int(a[field][i])
		Mind.ensure(a,int(s.month))
	rng.state=int(s.get("rng",s.seed))
	movement_time=0;combat_clock=0;spatial_active=false;spatial.clear();step_people.clear()
	_init_economy()
	_rebuild_nav()
	Civ.ensure(self);Craft.ensure(self);Society.ensure(self);Frontiers.ensure(self);Clock.ensure(self);Dialogue.ensure(self);Planet.ensure(self);Fauna.ensure(self);Research.ensure(self)
	Districts.ensure(self);Caravan.ensure(self);district_nav_key="";visit_layout_key="";visit_layout_cache={}
	# Legacy turns had no author ID. Attribute them to the player in the loaded save.
	for key in s.dialogue.threads:
		var resident=person(int(key))
		for turn in s.dialogue.threads[key]:
			turn.actor=int(turn.get("actor",s.player))
			if not turn.has("speaker"):turn.speaker=str(player().name if turn.who=="player" else resident.get("name","Habitante")).left(120)
	for order in s.dialogue.orders.values():order.until=int(order.until)
	for key in s.dialogue.gifts:s.dialogue.gifts[key]=int(s.dialogue.gifts[key])
	# Restore integer identities in lazy foreign censuses, without generating new residents.
	for region in s.planet.regions.values():
		for clan in region.clans:
			if clan.has("settlement"):Planet.Settlement.restore_types(clan.settlement,int(s.planet.last_day))
	_rebuild_roads()
	for mission in s.planet.missions:
		mission.people=mission.people.map(func(id):return int(id))
	for a in s.agents:
		if int(a.raid)>0 and Frontiers.status(self,int(a.house),int(a.raid))!="war":a.raid=0
		var abroad=Districts.outside(self) and (int(a.id)==int(s.player) or Caravan.away(self,int(a.id)))
		var pos=Districts.safe_point(self,Vector2(a.x,a.y)) if abroad else _safe_spawn(Vector2(a.x,a.y))
		a.x=pos.x;a.y=pos.y;a.path=[];a.pi=0;a.next_think=0
	return true


# Local counts are rebuilt only when a council chooses its next structure.
func _completed_building_counts(house: int) -> Dictionary:
	var counts={}
	for b in s.buildings:
		if int(b.house)==house and float(b.progress)>=1:
			counts[b.kind]=int(counts.get(b.kind,0))+1
	return counts

func _rival_build_priority(house: int, population: int, stock: Dictionary) -> String:
	var candidates=[]
	var counts=_completed_building_counts(house)
	var era=Civ.era_for(self,house)
	for kind in ["loom","dyeworks","archery_range","stone_store"]:
		if Civ.building_error(self,kind,house).is_empty() and int(counts.get(kind,0))==0:candidates.append(kind)
	if int(counts.get("toolbench",0))==0:candidates.append("toolbench")
	if stock.food<population*3 and int(counts.get("hunter_lodge",0))==0:candidates.append("hunter_lodge")
	if era>=2:
		if int(counts.get("pottery_kiln",0))==0:candidates.append("pottery_kiln")
		if int(counts.get("granary",0))==0:candidates.append("granary")
	if era>=3 and int(counts.get("smelter",0))==0:candidates.append("smelter")
	if era>=4 and int(counts.get("forge",0))==0:candidates.append("forge")
	for fire in s.society.fires:
		if fire.house==house and int(counts.get("firepost",0))==0:candidates.append("firepost");break
	for case in s.society.cases:
		if case.house==house and case.status=="open" and era>=6 and int(counts.get("prison",0))==0:candidates.append("prison");break
	if era>=2 and (int(counts.get("farm",0))==0 or (stock.food<population*3 and int(counts.get("farm",0))<3)):candidates.push_front("farm")
	if population>=7+int(counts.get("tent",0))*8:candidates.append("tent")
	if int(counts.get("woodcamp",0))==0:candidates.append("woodcamp")
	if int(counts.get("quarry",0))==0:candidates.append("quarry")
	if int(counts.get("store",0))==0 and stock.food>population*5:candidates.append("store")
	if int(counts.get("watchtower",0))==0 and float(relation(house).get("grievance",0))>=20:candidates.append("watchtower")
	if era>=2 and int(counts.get("infirmary",0))==0:candidates.append("infirmary")
	if era>=6 and int(counts.get("school",0))==0:candidates.append("school")
	if era>=9 and int(counts.get("power",0))==0:candidates.append("power")
	if era>=8 and int(counts.get("laboratory",0))==0:candidates.append("laboratory")
	for kind in candidates:
		var cost=Catalog.building(kind).cost
		if stock.wood>=cost[0] and stock.stone>=cost[1] and Civ.building_error(self,kind,house).is_empty():return kind
	return ""

func clan_report(house: int) -> Dictionary:
	var rel=relation(house)
	if rel.is_empty():return {}
	var stock=_rival_stock(house)
	var population=0
	var guards=0
	var power=0.0
	var field=0
	var bold=0.5
	for a in s.agents:
		if a.house!=house or a.health<=0:continue
		population+=1
		if a.role=="Gobernante":bold=float(a.traits[0])
		if a.role=="Guardián" and a.age>=16:
			guards+=1
			power+=(4.0+float(a.skills[2])*1.7+float(a.get("equipment",0))*2.5)*float(a.get("morale",75))/100.0
			if int(a.raid)>0:field+=1
	return {"population":population,"guards":guards,"power":power*Civ.military(self,house),"field":field,"bold":bold,"food":float(stock.food),"opponent":float(army_report().power),"intent":str(rel.strategy.intent),"reason":str(rel.strategy.reason),"peace_offer":bool(rel.strategy.peace_offer),"truce_until":int(rel.strategy.truce_until)}

func _recall_rival(house: int,target: int=0):
	for a in s.agents:
		if a.house==house and int(a.raid)>0 and (target==0 or int(a.raid)==target):a.raid=0;a.next_think=0;a.path=[];a.pi=0

func _mobilize_rival(house: int):
	var rel=relation(house)
	if rel.is_empty() or rel.status!="war":return
	var stock=_rival_stock(house)
	var report=clan_report(house)
	if report.field>0 or report.guards<2:return
	var reserve=maxf(18.0,float(report.population)*3.0)
	if stock.food<reserve+12:return
	var available=[]
	for a in s.agents:
		if a.house==house and a.role=="Guardián" and a.age>=16 and a.health>50 and a.morale>=55 and not Planet.away(self,int(a.id)) and not is_detained(int(a.id)):available.append(a)
	if available.size()<2:return
	var count=mini(3,available.size())
	if stock.food<reserve+count*4:return
	stock.food-=count*4
	for i in range(count):available[i].raid=int(s.house);available[i].next_think=0
	log_event(s.families[house-1].name+" envía una partida de guerreros hacia nuestra frontera.","war")

func _update_clan_councils():
	for rel in s.relations:
		var house=int(rel.house)
		var report=clan_report(house)
		var strategy=rel.strategy
		if rel.status=="war" and report.guards<2 and not strategy.peace_offer and int(s.month)-int(strategy.last_action)>=3:
			if _rival_recruit(house,report):
				strategy.last_action=int(s.month);report=clan_report(house)
		var plan=ClanMind.decide(report,rel,int(s.month),int(s.difficulty))
		strategy.intent=plan.intent;strategy.reason=plan.reason
		if report.population==0:
			_recall_rival(house)
			if rel.status=="war":
				rel.status="peace";rel.siege=0.0;strategy.war_since=-1;strategy.peace_offer=false
				for a in s.agents:
					if a.house==s.house and int(a.raid)==house:a.raid=0;a.next_think=0
				if int(s.campaign_target)==house:s.campaign_target=0;s.war_order="Defender"
			continue
		if plan.intent=="peace":
			_recall_rival(house)
			if not strategy.peace_offer:
				strategy.peace_offer=true
				log_event(s.families[house-1].name+" ofrece una tregua para evitar más pérdidas.","diplomacy")
			continue
		if plan.intent=="defend":_recall_rival(house)
		if int(s.month)-int(strategy.last_action)<3:continue
		if plan.intent=="raid" and not strategy.peace_offer:
			if rel.status=="peace" and can_govern():
				rel.status="war";rel.siege=0.0;strategy.war_since=int(s.month);s.stats.battles+=1
				log_event(s.families[house-1].name+" declara la guerra tras acumular agravios.","war")
			if rel.status=="war":_mobilize_rival(house);strategy.last_action=int(s.month)
		elif plan.intent=="defend" and rel.status=="war":
			if _rival_recruit(house,report):strategy.last_action=int(s.month)
		elif plan.intent=="trade" and rel.status=="peace":
			# The player chooses whether to accept the proposed regular exchange.
			strategy.last_action=int(s.month)
		elif plan.intent=="recover":
			# Reassign one adult, not the entire economy; utility AI can still override for survival.
			for a in s.agents:
				if a.house==house and a.health>0 and a.age>=16 and a.role in ["Leñador","Cantero","Sabio"]:
					a.role="Recolector";a.next_think=0;strategy.last_action=int(s.month);break

func diplomatic_gift(house: int) -> String:
	if not can_govern():return "Solo el gobierno puede enviar una delegación."
	var rel=relation(house)
	if rel.is_empty() or rel.status=="war" or rel.captured:return "No puedes enviar un regalo en estas condiciones."
	if int(s.month)-int(rel.strategy.last_gift)<6:return "Ya enviaste un regalo recientemente."
	if s.resources.food<10:return "La delegación necesita 10 alimentos."
	if _population_of(house)==0:return "No quedan habitantes para recibir la delegación."
	s.resources.food-=10;_rival_stock(house).food+=10
	rel.opinion=minf(100,float(rel.opinion)+15);rel.grievance=maxf(0,float(rel.grievance)-12);rel.strategy.last_gift=int(s.month)
	log_event("Una delegación lleva provisiones a "+s.families[house-1].name+".","diplomacy")
	return "Regalo entregado. El consejo vecino recuerda tu gesto."

func _rival_recruit(house: int, report: Dictionary) -> bool:
	# Keep at least three civilians; recruitment never creates a person or free supplies.
	if report.guards>=maxi(2,int(report.population/3)) or report.population-report.guards<4:return false
	var stock=_rival_stock(house)
	if stock.food<maxf(18.0,report.population*3.0)+7 or stock.wood<5:return false
	var candidate={}
	var best=-1.0
	for a in s.agents:
		if a.house!=house or a.health<70 or a.age<18 or a.age>55 or a.role not in CIVIL_JOBS:continue
		var score=float(a.traits[0])*3.0+float(a.skills[2])
		if score>best:best=score;candidate=a
	if candidate.is_empty():return false
	stock.food-=7;stock.wood-=5
	candidate.former_role=candidate.role;candidate.role="Guardián";candidate.raid=0;candidate.next_think=0
	remember(candidate,"Se incorporó a la guardia para proteger a su comunidad.",2)
	log_event(s.families[house-1].name+" recluta a "+candidate.name+" para defender sus tierras.","war")
	return true

func incoming_raiders() -> int:
	var count=0
	for a in s.agents:
		if a.house!=s.house and a.health>0 and int(a.raid)==int(s.house) and relation(int(a.house)).get("status","")=="war":count+=1
	return count


func _consider_arrivals():
	# Small settlements can exhaust their pool of unrelated adults within a generation.
	if int(s.month)<36 or int(s.month)-int(s.get("last_arrival",0))<36 or s.agents.size()>=90:return
	var population=_population_of(int(s.house))
	if population>=8+_built_count("tent",int(s.house))*8 or s.resources.food<maxf(75.0,population*3.0) or incoming_raiders()>0:return
	var isolated={}
	for a in s.agents:
		if a.house!=s.house or a.health<=0 or a.age<17 or a.age>42 or a.partner!=0:continue
		var possible=false
		for b in s.agents:
			if b.house==a.house and b.id!=a.id and b.health>0 and b.age>=18 and b.age<50 and b.partner==0 and absf(a.age-b.age)<=18 and not _close_kin(a,b):possible=true;break
		if not possible:isolated=a;break
	if isolated.is_empty():return
	var arrival=_person(int(s.house),clampf(float(isolated.age)+rng.randf_range(-3,3),18,35),"Recolector",home(int(s.house))+Vector2(-2,2))
	s.resources.food-=8;s["last_arrival"]=int(s.month)
	remember(arrival,"Fue recibido junto a la hoguera y encontró un lugar donde empezar.",5)
	log_event(arrival.name+" llega al poblado en busca de un nuevo hogar. Compartimos ocho alimentos para recibirle.","life")


func construction_refund(id: int) -> Dictionary:
	for b in s.buildings:
		if int(b.id)!=id:continue
		if b.house!=s.house or b.progress>=1:return {}
		var cost=Catalog.building(str(b.kind)).get("cost",[])
		if cost.is_empty():return {}
		var fraction=(1.0-float(b.progress))*0.75
		return {"wood":floori(cost[0]*fraction),"stone":floori(cost[1]*fraction)}
	return {}

func cancel_construction(id: int) -> String:
	if not can_govern():return "Solo el gobierno puede cancelar obras."
	var refund=construction_refund(id)
	if refund.is_empty():return "Esa obra ya no se puede cancelar."
	for b in s.buildings:
		if int(b.id)!=id:continue
		s.resources.wood+=refund.wood;s.resources.stone+=refund.stone
		_remove_structure(b)
		for a in s.agents:
			if a.house==s.house and a.task=="Construir":a.path=[];a.pi=0;a.next_think=0
		log_event("Se cancela una obra y se recuperan %d maderas y %d piedras." % [refund.wood,refund.stone],"building")
		return "Obra cancelada. Materiales recuperados: %d madera y %d piedra." % [refund.wood,refund.stone]
	return "No se encuentra la obra."


func _nearest_threat(a: Dictionary, radius: float) -> Dictionary:
	var result={}
	var distance=radius*radius
	for other in _nearby(Vector2(a.x,a.y),radius):
		if other.id==a.id or not _enemies(a,other):continue
		var d=Vector2(a.x,a.y).distance_squared_to(Vector2(other.x,other.y))
		if d<distance:distance=d;result=other
	return result

func _refuge(a: Dictionary, threat: Dictionary, hearth: Vector2) -> Vector2:
	var origin=Vector2(a.x,a.y)
	var enemy=Vector2(threat.x,threat.y)
	var best=origin
	var best_score=-INF
	var candidates=[]
	var origin_cell=Vector2i(origin.floor())
	var danger_distance=minf(2.5,origin.distance_to(enemy)-0.2)
	if origin.distance_to(hearth)<8:candidates.append(hearth)
	for offset in [Vector2(-4,0),Vector2(4,0),Vector2(0,-4),Vector2(0,4),Vector2(-3,-3),Vector2(3,-3),Vector2(-3,3),Vector2(3,3)]:candidates.append((origin+offset).floor()+Vector2(0.5,0.5))
	for candidate in candidates:
		if not walkable(candidate):continue
		# Route cost is non-negative: a candidate that cannot beat the
		# current safe score even before that cost needs no A* search.
		var optimistic_score=candidate.distance_to(enemy)*4-candidate.distance_to(hearth)*0.15
		if optimistic_score<=best_score:continue
		var route=nav.get_id_path(origin_cell,Vector2i(candidate.floor()))
		if route.is_empty():continue
		var safe=true
		for point in route:
			if (Vector2(point)+Vector2(0.5,0.5)).distance_to(enemy)<danger_distance:safe=false;break
		if not safe:continue
		var score=optimistic_score-route.size()*0.2
		if score>best_score:best_score=score;best=candidate
	return best


func stock_for(house: int) -> Dictionary:
	if house==int(s.house) or (bool(s.exiled) and house==int(player().house)):return s.resources
	return _rival_stock(house)

func set_research_focus(focus: String) -> String:
	if not can_govern() or focus not in Civ.FOCUSES:return "No puedes cambiar esa prioridad."
	s.civilization.focus=focus
	for a in s.agents:
		if a.house==s.house:a.next_think=0
	return "Prioridad del consejo actualizada."

func renounce_crown() -> String:
	if not can_govern():return "Ya vives fuera del gobierno."
	if not _government_slot_available():return "No hay una casa disponible para el relevo del gobierno."
	var successor={}
	for a in s.agents:
		if a.house==s.house and a.id!=s.player and a.age>=18 and a.health>0 and not a.royal:successor=a;break
	if successor.is_empty():return "No hay un adulto disponible para asumir el consejo."
	successor.house=_new_government_house(successor,"a1b3a5")
	_depose(successor)
	log_event(player().name+" decide continuar su vida como ciudadano. Conserva su familia y puede reunir apoyos para volver.","politics")
	return "Ahora vives como ciudadano."


func is_detained(id: int) -> bool:return not Society.detained(self,id).is_empty()


func _assign_rival_service(house: int,workers: Array):
	if workers.size()<2:return
	var family=s.families[house-1]
	if int(s.month)-int(family.get("last_service",-3))<3:return
	var role=""
	for fire in s.society.fires:
		if fire.house==house:role="Bombero";break
	if role.is_empty():
		for case in s.society.cases:
			if case.house==house and case.status=="open":role="Vigilante";break
	if role.is_empty() and _built_count("toolbench",house)>0:
		var ore=Craft.desired_ore(self,house)
		if Civ.era_for(self,house)>=3 and _built_count("smelter",house)>0 and not ore.is_empty() and Craft.amount(self,house,ore)<4:role="Minero"
		elif Civ.era_for(self,house)>=2 and _built_count("farm",house)>0 and Craft.amount(self,house,"grain")<3:role="Agricultor"
		else:role="Artesano"
	if role.is_empty() and _built_count("school",house)>0:role="Maestro"
	if role.is_empty() and _built_count("laboratory",house)>0:role="Investigador"
	if role.is_empty():return
	for a in workers:
		if a.role==role:return
	for a in workers:
		if a.role in ["Leñador","Cantero","Sabio","Constructor","Recolector","Artesano","Minero","Agricultor"] and not s.crafting.jobs.has(str(int(a.id))):
			a.role=role;a.next_think=0;family["last_service"]=int(s.month);return


func _reusable_government_house() -> int:
	for family in s.families:
		if int(family.id)<4 or int(family.id)==int(s.house) or _population_of(int(family.id))>0:continue
		var occupied=false
		for b in s.buildings:
			if b.house==family.id:occupied=true;break
		if not occupied:return int(family.id)
	return 0

func _government_slot_available() -> bool:return s.families.size()<30 or _reusable_government_house()>0

func _new_government_house(leader: Dictionary,color: String) -> int:
	var id=_reusable_government_house()
	if id==0:id=s.families.size()+1
	var family={"id":id,"name":"Casa de "+leader.name,"color":color,"leader":leader.id,"status":"player","era":int(s.era)}
	if id>s.families.size():s.families.append(family)
	else:s.families[id-1]=family
	Civ.ensure(self);Craft.ensure(self)
	return id


func _transfer_institutions(old_house: int,new_house: int):
	_transfer_crafting(old_house,new_house)
	for fire in s.society.fires:
		if int(fire.house)==old_house:fire.house=new_house
	for case in s.society.cases:
		if int(case.house)==old_house and case.status!="closed":case.house=new_house
	s.civilization.wildlife[str(new_house)]=float(s.civilization.wildlife.get(str(old_house),100))
	s.families[new_house-1]["utility"]=float(s.families[old_house-1].get("utility",0))


func era_for(house: int) -> int:return Civ.era_for(self,house)
func building_label(kind: String,house: int) -> String:return Civ.building_name(kind,Civ.era_for(self,house))


func _transfer_crafting(old_house: int,new_house: int):
	Craft.ensure(self)
	for key in s.crafting.jobs.keys():
		if int(s.crafting.jobs[key].house)==old_house:Craft.cancel(self,int(key))
	var source=Craft.stock(self,old_house);var target=Craft.stock(self,new_house)
	for resource in Catalog.MATERIALS:target[resource]=float(source[resource]);source[resource]=0.0
	var old_key=str(old_house);var new_key=str(new_house)
	if s.research.jobs.has(old_key):s.research.jobs[new_key]=s.research.jobs[old_key];s.research.jobs.erase(old_key)
	if s.crafting.priority.has(old_key):s.crafting.priority[new_key]=s.crafting.priority[old_key];s.crafting.priority.erase(old_key)


func set_recipe_priority(id: String) -> String:
	if not can_govern():return "No controlas el taller del poblado."
	if not Catalog.RECIPES.has(id) or int(s.era)<int(Catalog.RECIPES[id].era):return "Esa receta todavía no está disponible."
	s.crafting.priority[str(int(s.house))]=id
	for a in s.agents:
		if a.house==s.house and a.role in ["Artesano","Pastor"]:a.next_think=0
	return "El taller priorizará "+Catalog.RECIPES[id].name.to_lower()+" cuando tenga materiales."

func clear_recipe_priority() -> String:
	if not can_govern():return "No controlas el taller del poblado."
	s.crafting.priority.erase(str(int(s.house)))
	return "Los artesanos elegirán según las necesidades del poblado."


func day_tick():
	if s.is_empty() or bool(s.get("game_over",false)):return
	for a in s.agents:
		if a.health<=0:continue
		if (a.id==s.player and Districts.outside(self)) or Caravan.away(self,int(a.id)):Districts.feed(self,a);continue
		if Planet.away(self,int(a.id)):
			Planet.feed_traveler(self,a);continue
		a.hunger=minf(100,float(a.hunger)+6)
		if a.id==s.player and a.hunger>40:
			if can_govern() and s.resources.food>=1:s.resources.food-=1;a.hunger=maxf(0,a.hunger-18)
			elif not can_govern() and s.personal_food>=1:s.personal_food-=1;a.hunger=maxf(0,a.hunger-18)
		if a.hunger>90:a.health=maxf(0,a.health-2)
	Planet.day_tick(self)
	Research.plan_neighbors(self)
	if can_govern() and s.pending.is_empty() and Clock.day(self)>=int(s.get("next_council_day",1)):
		_create_dilemma();s.next_council_day=Clock.day(self)+rng.randi_range(3,6)

func chat(id: int,text: String) -> Dictionary:
	Clock.ensure(self)
	return Dialogue.send(self,id,text)

# The detailed settlement keeps its navigation and economy while the traveller's
# viewport uses the current comarca. Physical UI actions all use these accessors.
func visible_terrain() -> Array:return Districts.terrain(self)
func visible_buildings() -> Array:return Districts.buildings(self)
func visible_fauna() -> Dictionary:return Districts.fauna(self)
func visible_agents() -> Array:return Districts.agents(self)
func player_nav() -> AStarGrid2D:return Districts.navigation(self)
func player_walkable(point: Vector2) -> bool:return Districts.walkable(self,point)
func player_road(point: Vector2) -> bool:return not Districts.outside(self) and is_road(point)

func _advance_construction(site: Dictionary,amount: float):
	var previous=float(site.progress);site.progress=minf(1.0,previous+maxf(0,amount))
	if previous<1 and site.progress>=1 and site.kind=="wall":
		_rebuild_nav()
		for citizen in s.agents:
			# Home walls cannot move people on the terrain of another comarca.
			if Districts.outside(self) and (int(citizen.id)==int(s.player) or Caravan.away(self,int(citizen.id))):continue
			var position=_safe_spawn(Vector2(citizen.x,citizen.y));citizen.x=position.x;citizen.y=position.y;citizen.path=[];citizen.pi=0;citizen.next_think=0

func _remove_structure(site: Dictionary):
	var house=int(site.house)
	var herd=Craft.herd_count(self,house) if site.kind=="livestock_pen" else 0
	s.buildings.erase(site)
	if site.kind=="livestock_pen":Craft.set_herd(self,house,mini(herd,Craft.herd_capacity(self,house)))
	if site.kind=="wall":_rebuild_nav()

func attack_range(a: Dictionary) -> float:
	return 6.0 if a.get("unit","guard")=="archer" else 2.3 if a.get("unit","guard")=="spearman" else 1.8

func in_attack_range(a: Dictionary,b: Dictionary) -> bool:
	var start=Vector2(a.x,a.y);var end=Vector2(b.x,b.y)
	# Invalid coordinates must not index terrain or create a valid attack.
	if not start.is_finite() or not end.is_finite():return false
	if not _inside(floori(start.x),floori(start.y)) or not _inside(floori(end.x),floori(end.y)):return false
	var distance=start.distance_to(end)
	if distance>attack_range(a):return false
	if a.get("unit","guard")=="archer":
		# Preserve the original half-tile sampling and water exception.
		var samples=ceili(distance*2)
		for i in range(1,samples):
			var p=start.lerp(end,float(i)/samples)
			if not walkable(p) and int(s.terrain[int(p.y)*W+int(p.x)])!=3:return false
	return true

func specialize(id: int,unit: String) -> String:
	if not can_govern():return "Necesitas gobernar para formar tropas."
	return _equip_guard(id,unit,int(s.house))

func _equip_guard(id: int,unit: String,house: int) -> String:
	var a=person(id)
	if a.is_empty() or a.house!=house or a.role!="Guardián" or a.age<16 or a.health<=0 or int(a.raid)>0 or Planet.away(self,id):return "Elige un guardián adulto disponible."
	if unit not in ["spearman","archer"]:return "Especialidad desconocida."
	if a.get("unit","guard")==unit:return "Ya tiene esa especialidad."
	var technology="bowmaking" if unit=="archer" else "spear_drill"
	if not Civ.has_tech(self,house,technology):return "Investiga "+Catalog.TECHS[technology].name+"."
	if unit=="archer" and _built_count("archery_range",house)==0:return "Construye un campo de arquería."
	var material="bows" if unit=="archer" else "weapons"
	var stock=stock_for(house)
	if Craft.amount(self,house,material)<1 or stock.food<2:return "Necesitas una pieza de "+Craft.material_label(material).to_lower()+" y dos alimentos."
	Craft.add(self,house,material,-1);stock.food-=2;a.unit=unit;a.equipment=maxi(1,int(a.equipment));a.next_think=0
	return a.name+" se forma como "+("arquero" if unit=="archer" else "lancero")+"."
