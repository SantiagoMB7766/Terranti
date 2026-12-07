extends RefCounted
const Clock=preload("res://scripts/game_clock.gd")
const Craft=preload("res://scripts/crafting.gd")
const Checks=preload("res://scripts/state_checks.gd")
const Land=preload("res://scripts/land_use.gd")
const DURATIONS={"food":4.0,"wood":6.0,"stone":8.0,"fish":6.0,"farm":6.0}
const TASKS={"food":"Recolectar","wood":"Cortar madera","stone":"Extraer piedra","fish":"Pescar","farm":"Cultivar"}
const RESOURCE_TILES={"food":0,"wood":1,"stone":2,"fish":3}
const CARDINAL=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]

static func resource_near(sim,tiles: Array,position: Vector2,kind: int) -> bool:
	var cell=Vector2i(position.floor())
	for dy in range(-2,3):
		for dx in range(-2,3):
			var x=cell.x+dx;var y=cell.y+dy
			if sim._inside(x,y) and int(tiles[y*sim.W+x])==kind and Vector2(x+0.5,y+0.5).distance_squared_to(position)<=2.6*2.6:return true
	return false

# One bounded BFS over the actual player map. Cardinal reachability is
# equivalent to the no-corner-cutting A* graph; the chosen cell minimizes
# cardinal steps to a legal work position. A* still builds the walk route.
static func resource_target(sim,job: String) -> Vector2:
	if not RESOURCE_TILES.has(job) or not availability(sim).is_empty():return Vector2(-1,-1)
	var p=sim.player()
	if job=="fish" and float(sim.s.crafting.fish.get(str(int(p.house)),100))<4:return Vector2(-1,-1)
	var tiles=sim.visible_terrain();var kind=int(RESOURCE_TILES[job])
	return nearest_walkable(sim,func(cell):return resource_near(sim,tiles,Vector2(cell)+Vector2(0.5,0.5),kind))

# A single bounded traversal for any set of acceptable action cells.
static func nearest_walkable(sim,accepts: Callable) -> Vector2:
	var p=sim.player()
	if p.is_empty():return Vector2(-1,-1)
	var start=Vector2i(Vector2(p.x,p.y).floor());var grid=sim.player_nav()
	if not sim._inside(start.x,start.y) or grid.is_point_solid(start):return Vector2(-1,-1)
	var width=int(sim.W);var size=width*int(sim.H)
	var queue=PackedInt32Array();queue.resize(size)
	var seen=PackedByteArray();seen.resize(size)
	var initial=start.y*width+start.x
	queue[0]=initial;seen[initial]=1
	var head=0;var tail=1
	while head<tail:
		var index=int(queue[head]);head+=1
		var cell=Vector2i(index%width,int(index/width))
		if accepts.call(cell):return Vector2(cell)+Vector2(0.5,0.5)
		for offset in CARDINAL:
			var next=cell+offset
			if not sim._inside(next.x,next.y):continue
			var other=next.y*width+next.x
			if seen[other] or grid.is_point_solid(next):continue
			seen[other]=1;queue[tail]=other;tail+=1
	return Vector2(-1,-1)

# One traversal finds a reachable exit rather than running A* for each
# of the 44/64 border cells. The final movement still uses the normal A*.
static func border_target(sim,direction: Vector2i) -> Vector2:
	if direction not in CARDINAL:return Vector2(-1,-1)
	var horizontal=direction.x!=0
	var edge=(0 if direction.x<0 else int(sim.W)-1) if horizontal else (0 if direction.y<0 else int(sim.H)-1)
	return nearest_walkable(sim,func(cell):return int(cell.x if horizontal else cell.y)==edge)

static func valid(v) -> bool:
	if not v is Dictionary:return false
	if v.is_empty():return true
	if not DURATIONS.has(str(v.get("job",""))) or not Checks.integer(v.get("actor")) or v.actor<1:return false
	if not Checks.number(v.get("progress")) or not Checks.number(v.get("duration")) or v.duration!=DURATIONS[v.job] or v.progress<0 or v.progress>=v.duration:return false
	if not v.get("start") is Array or v.start.size()!=2:return false
	return Checks.number(v.start[0]) and Checks.number(v.start[1]) and v.start[0]>=0 and v.start[0]<64 and v.start[1]>=0 and v.start[1]<44

static func availability(sim) -> String:
	if sim.Districts.Visit.active(sim):return "No puedes extraer recursos de un asentamiento extranjero. Comercia con sus habitantes."
	var a=sim.player()
	if a.is_empty() or a.health<=0:return "No puedes trabajar ahora."
	if sim.Districts.outside(sim) and sim.Districts.bag_size(sim)>=sim.Caravan.capacity(sim.s.districts):return "La mochila está llena. Regresa al poblado para entregar los materiales."
	if int(a.get("work_period",-1))==Clock.work_period(sim):return "Ya has trabajado este turno. El siguiente empieza en seis horas del mundo."
	if a.energy<15:return "Necesitas descansar antes de trabajar."
	return ""

static func error(sim,job: String) -> String:
	var available=availability(sim)
	if not available.is_empty():return available
	if not DURATIONS.has(job):return "Oficio desconocido."
	var a=sim.player()
	if job=="farm":
		if sim.Districts.outside(sim) or a.age<16 or sim.era_for(int(a.house))<2:return "El cultivo personal requiere un adulto y la agricultura desbloqueada en el poblado."
		if Land.working_field(sim,a).is_empty():return "Acércate a un campo de cultivo terminado de tu clan."
		return ""
	var tile=int(RESOURCE_TILES[job])
	if job=="fish" and float(sim.s.crafting.fish.get(str(int(a.house)),100))<4:return "Quedan pocos peces. Deja que el agua se recupere."
	if resource_near(sim,sim.visible_terrain(),Vector2(a.x,a.y),tile):return ""
	return "Acércate al agua para pescar." if job=="fish" else "Acércate a un lugar con "+("árboles" if job=="wood" else "piedra" if job=="stone" else "pastos")+" para trabajar."

static func apply(sim,job: String) -> String:
	var message=error(sim,job)
	if not message.is_empty():return message
	var a=sim.player();a.work_period=Clock.work_period(sim);a.last_manual_work=sim.s.month;sim.s.last_job=sim.s.month
	if job=="farm":
		var field=Land.working_field(sim,a)
		var season=0.65 if posmod(int(sim.s.month),12)>=9 else 1.0
		var factor=float(Land.bonuses(sim,field).factor)*season
		var food=roundi((4+mini(4,int(a.skills[0])))*factor)
		var grain=2.0*factor
		sim.guide_mark(sim.GUIDE_WORK);a.energy=maxf(0,float(a.energy)-12);a.skills[0]=minf(20,float(a.skills[0])+0.18)
		if sim.can_govern():
			if Craft.amount(sim,int(a.house),"tools")>=1:food+=1;Craft.add(sim,int(a.house),"tools",-0.05)
			Craft.add(sim,int(a.house),"food",food);Craft.add(sim,int(a.house),"grain",grain)
			return "Cosechas %d alimentos y %.1f de grano para el clan." % [food,grain]
		sim.s.personal_food=float(sim.s.get("personal_food",0))+food;sim.s.support=minf(100,float(sim.s.get("support",0))+1)
		return "Has trabajado para subsistir. Provisiones personales: %d." % int(sim.s.personal_food)
	if job=="fish":
		var key=str(int(a.house));sim.s.crafting.fish[key]=maxf(0,float(sim.s.crafting.fish.get(key,100))-4);job="food"
	sim.guide_mark(sim.GUIDE_WORK);a.energy=maxf(0,float(a.energy)-12)
	var skill=0 if job=="food" else 1
	var amount=4+mini(4,int(a.skills[skill]));a.skills[skill]=minf(20,float(a.skills[skill])+0.18)
	if sim.Districts.outside(sim):
		var bag=sim.s.districts.bag
		if bag.tools>=0.05:amount+=1;bag.tools-=0.05
		return sim.Districts.gather(sim,job,amount)
	if sim.can_govern():
		if Craft.amount(sim,int(a.house),"tools")>=1:amount+=1;Craft.add(sim,int(a.house),"tools",-0.05)
		sim.s.resources[job]+=amount
		if job=="stone":Craft.add(sim,int(a.house),"flint",1)
		return "Aportas %d unidades al almacén de tu clan." % amount
	sim.s.personal_food=float(sim.s.get("personal_food",0))+(6 if job=="food" else 4);sim.s.support=minf(100,float(sim.s.get("support",0))+1)
	return "Has trabajado para subsistir. Provisiones personales: %d." % int(sim.s.personal_food)

static func start(sim,job: String) -> String:
	if not sim.s.get("manual_action",{}).is_empty():return "Termina tu trabajo actual o muévete para interrumpirlo."
	var message=error(sim,job)
	if not message.is_empty():return message
	var a=sim.player();sim.s.manual_action={"actor":int(a.id),"job":job,"duration":DURATIONS[job],"progress":0.0,"start":[a.x,a.y]}
	a.task=TASKS[job];return "Empiezas a trabajar. Mantente junto al recurso; moverte interrumpe la tarea."

static func tick(sim,dt: float):
	var action=sim.s.get("manual_action",{})
	if action.is_empty():return
	var p=sim.player()
	if p.is_empty() or int(p.id)!=int(action.actor) or p.health<=0 or Vector2(p.x,p.y).distance_to(Vector2(action.start[0],action.start[1]))>0.5:
		cancel(sim);return
	action.progress+=maxf(0,dt)
	if action.progress>=action.duration:
		sim.s.manual_action={};var result=apply(sim,str(action.job));p.task="Observar";sim.s.last_work_message=result

static func cancel(sim):
	var action=sim.s.get("manual_action",{})
	var actor=sim.person(int(action.get("actor",sim.s.player)))
	if not actor.is_empty() and actor.task in TASKS.values():actor.task="Observar"
	sim.s.manual_action={}

static func tool(sim,a: Dictionary) -> String:
	if int(a.id)==int(sim.s.player):
		var action=sim.s.get("manual_action",{})
		return str(action.get("job","")) if int(action.get("actor",0))==int(a.id) else ""
	if int(a.pi)<a.path.size():return ""
	if a.task=="Construir":
		for site in sim.s.buildings:
			if site.house==a.house and site.progress<1 and Vector2(a.x,a.y).distance_to(Vector2(site.x+0.5,site.y+1.5))<2.5:return "hammer"
		return ""
	if a.task=="Cultivar":return "farm" if not Land.working_field(sim,a).is_empty() else ""
	return {"Cortar madera":"wood","Extraer piedra":"stone","Construir":"hammer","Pescar":"fish"}.get(str(a.task),"")
