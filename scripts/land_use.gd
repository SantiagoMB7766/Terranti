extends RefCounted
# One definition for the rural footprint, placement preview and production bonuses.
static func footprint(cell: Vector2) -> Rect2i:
	return Rect2i(Vector2i(cell.floor())-Vector2i(1,1),Vector2i(3,2))

const RURAL=["farm","livestock_pen"]

static func structure_footprint(kind: String,cell: Vector2) -> Rect2i:
	if kind in ["road","wall","gate"]:return Rect2i(Vector2i(cell.floor()),Vector2i.ONE)
	return footprint(cell)

# Test both directions: new plots against all structures and every later
# structure against existing plots (including unfinished buildings).
static func overlap_error(sim,kind: String,cell: Vector2) -> String:
	var candidate=structure_footprint(kind,cell)
	for building in sim.s.buildings:
		if kind not in RURAL and building.kind not in RURAL:continue
		if candidate.intersects(structure_footprint(str(building.kind),Vector2(building.x,building.y))):
			return "La parcela se superpone a un camino o una construcción."
	return ""

static func error(sim,cell: Vector2,kind: String="farm") -> String:
	var area=footprint(cell)
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			if not sim._inside(x,y) or int(sim.s.terrain[y*sim.W+x])!=0:
				return "El cercado necesita una parcela de 3 × 2 casillas sin árboles, agua ni roca." if kind=="livestock_pen" else "El cultivo necesita una parcela de 3 × 2 casillas sin árboles, agua ni roca."
	return overlap_error(sim,kind,cell)

static func bonuses(sim,site: Dictionary) -> Dictionary:
	var water=false;var store=false
	for y in range(maxi(0,int(site.y)-3),mini(sim.H,int(site.y)+3)):
		for x in range(maxi(0,int(site.x)-3),mini(sim.W,int(site.x)+4)):
			if int(sim.s.terrain[y*sim.W+x])==3:water=true;break
		if water:break
	var center=Vector2(site.x,site.y)
	for building in sim.s.buildings:
		if building.kind=="granary" and building.house==site.house and building.progress>=1 and Vector2(building.x,building.y).distance_squared_to(center)<=49:store=true;break
	return {"water":water,"granary":store,"factor":1.0+(0.2 if water else 0.0)+(0.15 if store else 0.0)}

static func working_field(sim,a: Dictionary) -> Dictionary:
	var origin=Vector2(a.x,a.y)
	for site in sim.s.buildings:
		if site.kind=="farm" and site.house==a.house and site.progress>=1 and origin.distance_squared_to(Vector2(site.x+0.5,site.y+0.5))<=9:return site
	return {}
