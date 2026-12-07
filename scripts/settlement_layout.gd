extends RefCounted
# Derived spatial representation, not a second economy or a new population.
# Identical atlas state produces identical terrain, buildings and resident spots.
const W=64
const H=44
const SPOTS=300

static func build(seed_value: int,region: String,index: int,clan: Dictionary) -> Dictionary:
	var seed_key=seed_value^int(region.hash())^(index*73856093)
	var random=RandomNumberGenerator.new();random.seed=seed_key
	var noise=FastNoiseLite.new();noise.seed=int(seed_key%2147483647);noise.frequency=0.11
	var terrain=[]
	for y in range(H):
		for x in range(W):
			# Keep the entire village footprint clear; foliage and rocks remain around it.
			var value=noise.get_noise_2d(x,y)
			var tile=0 if x>=2 and x<=61 and y>=4 and y<=41 else (1 if value>0.08 else 2 if value< -0.3 else 0)
			terrain.append(tile)
	var sites=[]
	for y in range(5):
		for x in range(10):sites.append(Vector2i(5+x*6,5+y*7))
	# Shuffle with our own RNG so looking at a village cannot change game outcomes.
	for i in range(sites.size()-1,0,-1):
		var j=random.randi_range(0,i);var previous=sites[i];sites[i]=sites[j];sites[j]=previous
	var buildings=[];var population=int(clan.population)
	if population>0:
		for i in range(ceili(float(population)/5.0)):
			buildings.append({"kind":"tent","cell":sites[i]})
		buildings.append({"kind":"hearth","cell":Vector2i(26,40)})
		buildings.append({"kind":"store","cell":Vector2i(33,40)})
		if int(clan.era)>=2:buildings.append({"kind":"farm","cell":Vector2i(43,40)})
		if int(clan.fort)>0:buildings.append({"kind":"watchtower","cell":Vector2i(19,40)})
	var residents=[];var occupied={}
	var offset=random.randi_range(0,SPOTS-1)
	for person in clan.get("settlement",{}).get("people",[]):
		# 137 is coprime to 300. Initial residents get unique places, and
		# after demographic changes collisions are resolved in census order.
		var slot=posmod(int(person[0])*137+offset,SPOTS)
		while occupied.has(slot):slot=(slot+1)%SPOTS
		occupied[slot]=true
		residents.append({"person":person.duplicate(),"cell":Vector2i(2+slot%60,8+floori(float(slot)/60.0)*7)})
	return {"terrain":terrain,"buildings":buildings,"residents":residents,"era":int(clan.era)}
