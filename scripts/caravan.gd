extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
static func ensure(sim):
	if not sim.s.has("districts"):return
	if not sim.s.districts.has("party"):sim.s.districts.party={}
	if not sim.s.districts.has("vehicle"):sim.s.districts.vehicle="foot"
static func capacity(state: Dictionary) -> float:
	return {"foot":80.0,"cart":120.0,"ox_cart":160.0}.get(str(state.get("vehicle","foot")),80.0)
static func provisions(sim) -> float:
	return 16.0+8.0*sim.s.districts.get("party",{}).size()+(8.0 if sim.s.districts.get("vehicle","foot")=="ox_cart" else 0.0)
static func away(sim,id: int) -> bool:
	return sim.Districts.outside(sim) and sim.s.districts.get("party",{}).has(str(id))
static func invite(sim,id: int) -> String:
	ensure(sim)
	return set_member(sim,id,not sim.s.districts.party.has(str(id)))

static func set_member(sim,id: int,join: bool) -> String:
	ensure(sim)
	if sim.Districts.outside(sim):return "Organiza el grupo antes de salir del poblado."
	var key=str(id);var a=sim.person(id)
	if not join:
		if not sim.s.districts.party.has(key):return "No forma parte del grupo."
		sim.s.districts.party.erase(key);sim.s.dialogue.orders.erase(key)
		if not a.is_empty():a.next_think=0
		return "Deja el grupo y vuelve a sus tareas."
	if sim.s.districts.party.has(key):return "Ya forma parte del grupo."
	if sim.s.districts.party.size()>=3:return "Puedes viajar con hasta tres acompañantes."
	if a.is_empty() or id==int(sim.s.player) or a.age<16 or a.health<30 or a.house!=sim.player().house or sim.is_detained(id) or sim.Planet.away(sim,id) or a.raid>0 or sim.relationship(id)<0:return "Elige un adulto de tu clan que esté disponible y confíe en ti."
	sim.s.districts.party[key]={"home":[a.x,a.y]};sim.s.dialogue.orders.erase(key);a.next_think=0
	return "Se une al grupo. Espera a que se acerque antes de partir."
static func ready(sim) -> String:
	ensure(sim)
	for key in sim.s.districts.party:
		var a=sim.person(int(key));var p=sim.player()
		if a.is_empty() or a.health<30 or a.age<16 or a.house!=sim.player().house or sim.relationship(int(key))<0 or sim.Planet.away(sim,int(key)) or sim.is_detained(int(key)) or a.raid>0:return "Un acompañante ya no está disponible. Revisa el grupo."
		if Vector2(a.x,a.y).distance_to(Vector2(p.x,p.y))>5:return "Espera a que se acerquen tus acompañantes."
	return ""
static func depart(sim):
	for key in sim.s.districts.party:
		var a=sim.person(int(key));sim.s.districts.party[key].home=[a.x,a.y];a.path=[];a.pi=0
# Reuse the ordinary agent path while abroad. Routes are recalculated at most
# twice per second per traveller, not on every rendered frame.
static func tick(sim,dt: float):
	if not sim.Districts.outside(sim) or (sim.Districts.Visit.active(sim) and not sim.Districts.Visit.arrived(sim)):return
	var p=sim.player();var index=0
	var grid=sim.Districts.navigation(sim)
	for key in sim.s.districts.get("party",{}):
		var a=sim.person(int(key))
		if a.is_empty() or a.health<=0:continue
		var goal=sim.Districts.safe_point(sim,Vector2(p.x,p.y)+Vector2(-1-index%2,1+floori(index/2.0)))
		index+=1
		var destination=Vector2i(goal.floor())
		var position=Vector2(a.x,a.y)
		if sim.movement_time>=float(a.next_think):
			a.next_think=sim.movement_time+0.5
			if Vector2i(a.target[0],a.target[1])!=destination or (int(a.pi)>=a.path.size() and position.distance_to(Vector2(destination)+Vector2(0.5,0.5))>0.04):
				var route=grid.get_id_path(Vector2i(position.floor()),destination)
				a.path=[];a.pi=0;a.target=[destination.x+0.5,destination.y+0.5]
				for cell in route:a.path.append([cell.x+0.5,cell.y+0.5])
		if int(a.pi)<a.path.size():
			var waypoint=Vector2(a.path[a.pi][0],a.path[a.pi][1])
			var point=position.move_toward(waypoint,dt*4.2)
			if sim.Districts.walkable(sim,point):
				a.x=point.x;a.y=point.y
				if point.distance_to(waypoint)<0.04:a.pi+=1
			else:a.path=[];a.pi=0
		a.task="Acompañar"
static func arrive(sim,home: bool=false):
	for key in sim.s.districts.get("party",{}):
		var a=sim.person(int(key))
		if a.is_empty():continue
		var saved=sim.s.districts.party[key].home
		var point=sim._safe_spawn(Vector2(saved[0],saved[1])) if home else sim.Districts.safe_point(sim,Vector2(sim.player().x,sim.player().y)+Vector2(1,1))
		a.x=point.x;a.y=point.y;a.path=[];a.pi=0;a.next_think=0;a.task="Observar"
static func upgrade(sim,mode: String) -> String:
	ensure(sim)
	if sim.Districts.outside(sim) or not sim.can_govern():return "Prepara el transporte en el poblado mientras gobiernas."
	var old=str(sim.s.districts.vehicle)
	if mode not in ["cart","ox_cart"] or mode==old or old=="ox_cart":return "Ese transporte ya está preparado o no es una mejora."
	if int(sim.s.era)<3 or sim._built_count("toolbench",int(sim.s.house))<1:return "La carreta requiere la Edad del Cobre y un banco de talla terminado."
	if mode=="ox_cart" and sim._built_count("livestock_pen",int(sim.s.house))<1:return "Necesitas un cercado de ganado terminado para preparar el buey de tiro."
	var wood=20 if mode=="cart" else 30
	if sim.s.resources.wood<wood or sim.Craft.amount(sim,int(sim.s.house),"tools")<2 or (mode=="ox_cart" and sim.Craft.amount(sim,int(sim.s.house),"grain")<8):return "Necesitas madera, dos herramientas y, para el buey, ocho de grano."
	if mode=="ox_cart" and not sim.Craft.allocate_draft_animal(sim,int(sim.s.house)):return "Necesitas un animal disponible, aparte de los reproductores y los trabajos reservados."
	sim.s.resources.wood-=wood;sim.Craft.add(sim,int(sim.s.house),"tools",-2)
	if mode=="ox_cart":sim.Craft.add(sim,int(sim.s.house),"grain",-8)
	sim.s.districts.vehicle=mode;return "Transporte preparado. La capacidad de la mochila aumenta."
static func valid(state: Dictionary,raw: Dictionary) -> bool:
	if state.get("vehicle","foot") not in ["foot","cart","ox_cart"] or not state.get("party",{}) is Dictionary or state.get("party",{}).size()>3:return false
	for key in state.get("party",{}):
		if not Checks.id_key(key) or int(key)==int(raw.player):return false
		var found=false
		for a in raw.agents:
			if int(a.id)==int(key):found=true
		if not found:return false
		var row=state.party[key]
		if not row is Dictionary or not row.get("home") is Array or row.home.size()!=2:return false
		if not Checks.number(row.home[0]) or not Checks.number(row.home[1]) or row.home[0]<0 or row.home[0]>=64 or row.home[1]<0 or row.home[1]>=44:return false
	return true
