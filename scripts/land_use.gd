extends RefCounted
# One definition for the rural footprint, placement preview and production bonuses.
static func footprint(cell: Vector2) -> Rect2i:
	return Rect2i(Vector2i(cell.floor())-Vector2i(1,1),Vector2i(3,2))

static func error(sim,cell: Vector2) -> String:
	for y in range(footprint(cell).position.y,footprint(cell).end.y):
		for x in range(footprint(cell).position.x,footprint(cell).end.x):
			if not sim._inside(x,y) or int(sim.s.terrain[y*sim.W+x]) !=0:return "El cultivo necesita una parcela de 3 × 2 casillas sin árboles, agua ni roca."
	for building in sim.s.buildings:
		var size_value=Vector2i(1,1) if building.kind in ["road","wall","gate"] else Vector2i(3,2)
		var start=Vector2i(building.x,building.y) if size_value==Vector2i(1,1) else Vector2i(building.x-1,building.y-1)
		if footprint(cell).intersects(Rect2i(start,size_value)):return "La parcela se superpone a un camino o una construcción."
	return ""

static func bonuses(sim,site: Dictionary) -> Dictionary:
	var water=false;var store=false
	for y in range(maxi(0,int(site.y)-3),mini(sim.H,int(site.y)+3)):
		for x in range(maxi(0,int(site.x)-3),mini(sim.W,int(site.x)+4)):
			if int(sim.s.terrain[y*sim.W+x])==3:water=true
	for building in sim.s.buildings:
		if building.kind=="granary" and building.house==site.house and building.progress>=1 and Vector2(building.x,building.y).distance_to(Vector2(site.x,site.y))<=7:store=true
	return {"water":water,"granary":store,"factor":1.0+(0.2 if water else 0.0)+(0.15 if store else 0.0)}

static func working_field(sim,a: Dictionary) -> Dictionary:
	for site in sim.s.buildings:
		if site.kind=="farm" and site.house==a.house and site.progress>=1 and Vector2(a.x,a.y).distance_to(Vector2(site.x+0.5,site.y+0.5))<=3:return site
	return {}
