extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Catalog=preload("res://scripts/history_catalog.gd")
const CARDINAL=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const HERD_PER_PEN=8
const MAX_HERD=1280
const BREEDING_RESERVE=2

static func ensure(sim):
	if not sim.s.has("crafting"):sim.s.crafting={"schema":1,"stocks":{},"jobs":{},"priority":{},"fish":{}}
	if int(sim.s.crafting.get("schema",0))==0:
		for inventory in sim.s.crafting.stocks.values():
			for resource in Catalog.MATERIALS:
				if not inventory.has(resource):inventory[resource]=0.0
		sim.s.crafting.schema=1
	for family in sim.s.families:
		var key=str(int(family.id))
		if not sim.s.crafting.stocks.has(key):
			var inventory={}
			for resource in Catalog.MATERIALS:inventory[resource]=0.0
			inventory.flint=6.0;inventory.hides=3.0
			sim.s.crafting.stocks[key]=inventory
		if not sim.s.crafting.fish.has(key):sim.s.crafting.fish[key]=100.0

static func valid(value,families: int) -> bool:
	if not value is Dictionary or not value.has_all(["stocks","jobs","priority","fish"]):return false
	for key in ["stocks","jobs","priority","fish"]:
		if not value[key] is Dictionary:return false
	if value.stocks.size()>30 or value.jobs.size()>160 or value.priority.size()>30 or value.fish.size()>30:return false
	if value.has("schema") and value.schema!=1:return false
	var materials=Catalog.MATERIALS.keys() if value.has("schema") else Catalog.LEGACY_MATERIALS
	for key in value.stocks:
		if not Checks.id_key(key) or int(key)>families:return false
		var stock=value.stocks[key]
		if not stock is Dictionary or stock.size()!=materials.size():return false
		for resource in materials:
			if not stock.has(resource) or not Checks.number(stock[resource]) or stock[resource]<0 or stock[resource]>1000000000:return false
	for key in value.jobs:
		var job=value.jobs[key]
		if not Checks.id_key(key) or not job is Dictionary:return false
		if not job.has_all(["recipe","progress","house"]) or not Catalog.RECIPES.has(job.recipe):return false
		if not Checks.integer(job.house) or job.house<1 or job.house>families:return false
		if not Checks.number(job.progress) or job.progress<0 or job.progress>=float(Catalog.RECIPES[job.recipe].seconds):return false
	for key in value.priority:
		if not Checks.id_key(key) or int(key)>families or not Catalog.RECIPES.has(value.priority[key]):return false
	for key in value.fish:
		if not Checks.id_key(key) or int(key)>families or not Checks.number(value.fish[key]) or value.fish[key]<0 or value.fish[key]>100:return false
	var herds=value.get("herds",{})
	if not herds is Dictionary or herds.size()>families:return false
	for key in herds:
		if not Checks.id_key(key) or int(key)>families or not Checks.integer(herds[key]) or herds[key]<0 or herds[key]>MAX_HERD:return false
	return true

static func stock(sim,house: int) -> Dictionary:
	var key=str(house)
	if not sim.s.crafting.stocks.has(key):
		var inventory={}
		for resource in Catalog.MATERIALS:inventory[resource]=0.0
		sim.s.crafting.stocks[key]=inventory
	return sim.s.crafting.stocks[key]
static func amount(sim,house: int,key: String) -> float:
	return float(sim.stock_for(house).get(key,0)) if key in ["food","wood","stone","knowledge"] else float(stock(sim,house).get(key,0))
static func add(sim,house: int,key: String,value: float):
	var target=sim.stock_for(house) if key in ["food","wood","stone","knowledge"] else stock(sim,house)
	target[key]=clampf(float(target.get(key,0))+value,0,1000000000)

# Optional save field: old completed pens start with four breeding animals.
# Reads are pure; only a livestock transaction or monthly update records them.
static func herd_capacity(sim,house: int) -> int:
	return mini(MAX_HERD,HERD_PER_PEN*sim._built_count("livestock_pen",house))

static func herd_count(sim,house: int) -> int:
	var capacity=herd_capacity(sim,house)
	return clampi(int(sim.s.crafting.get("herds",{}).get(str(house),4)),0,capacity)

static func set_herd(sim,house: int,count: int):
	if not sim.s.crafting.has("herds"):sim.s.crafting.herds={}
	sim.s.crafting.herds[str(house)]=clampi(count,0,MAX_HERD)

# Partition the aggregate herd over finished pens in stable building order.
# This is a derived render view, not another animal population or save field.
static func herd_distribution(sim,buildings: Array) -> Dictionary:
	var distribution={};var remaining={}
	var recorded=sim.s.crafting.get("herds",{})
	for site in buildings:
		if site.kind!="livestock_pen" or float(site.progress)<1.0:continue
		var house=int(site.house)
		if not remaining.has(house):remaining[house]=clampi(int(recorded.get(str(house),4)),0,MAX_HERD)
		var count=mini(HERD_PER_PEN,int(remaining[house]))
		distribution[int(site.id)]=count
		remaining[house]-=count
	return distribution

static func herd_feed(count: int) -> int:
	return ceili(count/4.0)

static func herd_available(sim,house: int) -> int:
	var pending=0
	for job in sim.s.crafting.jobs.values():
		if int(job.house)==house and job.recipe=="tend_herd":pending+=1
	return maxi(0,herd_count(sim,house)-pending-BREEDING_RESERVE)

static func herd_report(sim,house: int) -> Dictionary:
	var count=herd_count(sim,house)
	return {"count":count,"capacity":herd_capacity(sim,house),"feed":herd_feed(count),"available":herd_available(sim,house)}

# Allocate one surplus animal outside the breeding herd. The existing
# caravan vehicle records the draft animal and its travel feed separately.
static func allocate_draft_animal(sim,house: int) -> bool:
	if herd_available(sim,house)<1:return false
	set_herd(sim,house,herd_count(sim,house)-1)
	return true

static func herd_month(sim,house: int):
	var capacity=herd_capacity(sim,house)
	if capacity==0 and not sim.s.crafting.get("herds",{}).has(str(house)):return
	var count=herd_count(sim,house)
	var needed=herd_feed(count)
	var paid=mini(needed,floori(amount(sim,house,"grain")))
	if paid>0:add(sim,house,"grain",-paid)
	if paid<needed:count=maxi(0,count-2*(needed-paid))
	elif count>=BREEDING_RESERVE:count=mini(capacity,count+maxi(1,floori(count/4.0)))
	set_herd(sim,house,count)

static func herd_restock_error(sim,house: int) -> String:
	if not sim.can_govern() or house!=int(sim.s.house) or sim.Districts.outside(sim):return "Debes gobernar desde tu poblado para ampliar el rebaño."
	if sim.era_for(house)<2 or herd_capacity(sim,house)-herd_count(sim,house)<2:return "Necesitas espacio para dos animales en un cercado terminado."
	if amount(sim,house,"grain")<6 or amount(sim,house,"food")<4:return "Necesitas 6 de grano y 4 alimentos para incorporar ganado."
	return ""

static func restock_herd(sim,house: int) -> String:
	var reason=herd_restock_error(sim,house)
	if not reason.is_empty():return reason
	var count=herd_count(sim,house)
	add(sim,house,"grain",-6);add(sim,house,"food",-4);set_herd(sim,house,count+2)
	return "Incorporas dos animales al rebaño."

# Called before ownership of the physical pens changes.
static func transfer_herd(sim,old_house: int,new_house: int):
	if old_house==new_house:return
	if herd_capacity(sim,old_house)==0 and not sim.s.crafting.get("herds",{}).has(str(old_house)):return
	var count=herd_count(sim,old_house)+herd_count(sim,new_house)
	set_herd(sim,old_house,0);set_herd(sim,new_house,count)

static func error(sim,house: int,id: String) -> String:
	if not Catalog.RECIPES.has(id):return "Receta desconocida."
	var recipe=Catalog.RECIPES[id]
	if recipe.has("tech") and not sim.Civ.has_tech(sim,house,recipe.tech):return "Investiga "+Catalog.TECHS[recipe.tech].name+"."
	if sim.era_for(house)<int(recipe.era):return "Se abre en "+Catalog.ERAS[int(recipe.era)]+"."
	if sim._built_count(recipe.building,house)==0:return "Necesita "+sim.building_label(recipe.building,house)+" terminado."
	if id=="tend_herd" and herd_available(sim,house)<1:return "El rebaño necesita conservar dos animales para reproducirse."
	for key in recipe.inputs:
		if amount(sim,house,key)<float(recipe.inputs[key]):return "Falta "+material_label(key)+"."
	return ""

static func material_label(key: String) -> String:return str(Catalog.MATERIALS.get(key,{"food":"comida","wood":"madera","stone":"piedra","knowledge":"conocimiento"}.get(key,key)))
static func format_values(values: Dictionary) -> String:
	var parts=[]
	for key in values:parts.append("%d %s" % [int(values[key]),material_label(key)])
	return " · ".join(parts)

static func begin(sim,a: Dictionary,id: String) -> bool:
	var key=str(int(a.id));var house=int(a.house)
	if sim.s.crafting.jobs.has(key) or not error(sim,house,id).is_empty():return false
	var recipe=Catalog.RECIPES[id]
	if a.role!=str(recipe.get("role","Artesano")) or a.health<=0 or a.age<16:return false
	for resource in recipe.inputs:add(sim,house,resource,-float(recipe.inputs[resource]))
	sim.s.crafting.jobs[key]={"recipe":id,"progress":0.0,"house":house}
	return true

static func cancel(sim,id: int):
	var key=str(id)
	if not sim.s.crafting.jobs.has(key):return
	var job=sim.s.crafting.jobs[key];var recipe=Catalog.RECIPES[job.recipe]
	var fraction=1.0-float(job.progress)/float(recipe.seconds)
	for resource in recipe.inputs:add(sim,int(job.house),resource,floorf(float(recipe.inputs[resource])*fraction))
	sim.s.crafting.jobs.erase(key)

static func work(sim,a: Dictionary,dt: float):
	var key=str(int(a.id))
	if not sim.s.crafting.jobs.has(key):
		var recipe=select_recipe(sim,a)
		if recipe.is_empty():return
		var site=worksite(sim,int(a.house),Catalog.RECIPES[recipe].building)
		if site.x<0 or Vector2(a.x,a.y).distance_to(site)>2.8 or not begin(sim,a,recipe):return
	var job=sim.s.crafting.jobs[key];var recipe=Catalog.RECIPES[job.recipe]
	if job.recipe=="tend_herd" and herd_count(sim,int(job.house))<=BREEDING_RESERVE:
		cancel(sim,int(a.id));a.next_think=0;return
	var site=worksite(sim,int(job.house),recipe.building)
	if site.x<0 or Vector2(a.x,a.y).distance_to(site)>2.8:return
	job.progress+=maxf(0,dt)*(1+minf(0.25,float(a.skills[1])*0.015))
	a.energy=maxf(0,a.energy-dt*0.15)
	if job.progress>=float(recipe.seconds):
		if job.recipe=="tend_herd":set_herd(sim,int(job.house),herd_count(sim,int(job.house))-1)
		for resource in recipe.outputs:add(sim,int(job.house),resource,float(recipe.outputs[resource]))
		sim.s.crafting.jobs.erase(key);a.skills[1]=minf(20,a.skills[1]+0.12);a.next_think=0

static func worksite(sim,house: int,kind: String) -> Vector2:
	for b in sim.s.buildings:
		if b.house==house and b.kind==kind and b.progress>=1:return Vector2(b.x+0.5,b.y+0.5)
	return Vector2(-1,-1)

static func select_recipe(sim,a: Dictionary) -> String:
	var key=str(int(a.id));var house=int(a.house)
	if sim.s.crafting.jobs.has(key):return str(sim.s.crafting.jobs[key].recipe)
	var ordered=[]
	var population=sim._population_of(house)
	var era=sim.era_for(house)
	var priority=str(sim.s.crafting.priority.get(str(house),""))
	if not priority.is_empty():ordered.append(priority)
	if a.role=="Pastor":ordered.append("tend_herd")
	else:
		if sim.stock_for(house).food<population*3:ordered.append("grain_rations")
		if amount(sim,house,"tools")<maxf(3,population*0.6):ordered.append_array(["iron_tools","bronze_tools","copper_tools","refined_tools","flint_tools"])
		if amount(sim,house,"weapons")<3:ordered.append_array(["iron_equipment","bronze_equipment","stone_spears"])
		if amount(sim,house,"pottery")<4:ordered.append("pottery")
		ordered.append_array(["weave","pigments","dye_cloth","bows","iron","bronze","copper","charcoal","grain_rations"])
	for id in ordered:
		var recipe=Catalog.RECIPES[id]
		if str(recipe.get("role","Artesano"))!=a.role or era<int(recipe.era):continue
		if not error(sim,house,id).is_empty():continue
		var useful=false
		for resource in recipe.outputs:
			if amount(sim,house,resource)<(population*5.0 if resource=="food" else 12.0):useful=true
		if useful:return id
	return ""

static func desired_ore(sim,house: int) -> String:
	for pair in [["iron_ore",5],["copper_ore",3],["tin_ore",4]]:
		if sim.era_for(house)>=int(pair[1]) and amount(sim,house,pair[0])<9:return pair[0]
	return ""

static func options(sim,a: Dictionary) -> Array:
	var out=[];var house=int(a.house)
	if a.age<16:return out
	if a.role in ["Artesano","Pastor"]:
		var id=select_recipe(sim,a)
		if not id.is_empty():
			var recipe=Catalog.RECIPES[id]
			out.append({"task":"Fabricar" if a.role=="Artesano" else "Cuidar rebaño","value":84.0,"why":"Prepara "+recipe.name.to_lower()+" con materiales del poblado.","pos":worksite(sim,house,recipe.building)})
		elif a.role=="Artesano":
			var resource="wood" if amount(sim,house,"wood")<6 else "flint" if amount(sim,house,"flint")<4 else "clay" if amount(sim,house,"clay")<6 else "fiber" if sim.Civ.has_tech(sim,house,"weaving") and amount(sim,house,"fiber")<8 else ""
			if resource.is_empty():return out
			var target=sim._resource(a,1) if resource in ["wood","fiber"] else sim._resource(a,2) if resource=="flint" else water_access(sim,Vector2(a.x,a.y))
			if target.x>=0 and (resource!="clay" or sim.era_for(house)>=2):out.append({"task":{"wood":"Cortar madera","flint":"Extraer piedra","clay":"Recoger arcilla","fiber":"Recoger fibras"}[resource],"value":76.0,"why":"Busca "+material_label(resource).to_lower()+" para que el taller pueda continuar.","pos":target})
	if a.role=="Minero" and not desired_ore(sim,house).is_empty():
		var target=sim._resource(a,2)
		if target.x>=0:out.append({"task":"Extraer mineral","value":80.0,"why":"Extrae "+material_label(desired_ore(sim,house)).to_lower()+" para la fundición.","pos":target})
	if a.role=="Pescador" and float(sim.s.crafting.fish.get(str(house),100))>=10:
		var target=water_access(sim,Vector2(a.x,a.y))
		if target.x>=0:out.append({"task":"Pescar","value":80.0,"why":"Aprovecha el agua sin agotar sus reservas de peces.","pos":target})
	return out

# Multi-source breadth-first search: every walkable shore is a source.
# The resulting table points to the nearest reachable shore in cardinal
# steps. Cardinal connectivity is exact for no-corner-cutting diagonal A*.
# Build once, lazily, after a navigation change; no persistent save data.
static func _build_water_access(sim):
	var width=int(sim.W);var height=int(sim.H);var size=width*height
	var nearest=PackedInt32Array();nearest.resize(size);nearest.fill(-1)
	var queue=PackedInt32Array();queue.resize(size)
	var tail=0;var head=0
	for y in range(height):
		for x in range(width):
			var cell=Vector2i(x,y)
			if sim.nav.is_point_solid(cell):continue
			for offset in CARDINAL:
				var neighbor=cell+offset
				if not sim._inside(neighbor.x,neighbor.y):continue
				if int(sim.s.terrain[neighbor.y*width+neighbor.x])!=3:continue
				var index=y*width+x
				nearest[index]=index;queue[tail]=index;tail+=1
				break
	while head<tail:
		var index=int(queue[head]);head+=1
		var cell=Vector2i(index%width,int(index/width))
		for offset in CARDINAL:
			var neighbor=cell+offset
			if not sim._inside(neighbor.x,neighbor.y):continue
			var other=neighbor.y*width+neighbor.x
			if nearest[other]>=0 or sim.nav.is_point_solid(neighbor):continue
			nearest[other]=nearest[index];queue[tail]=other;tail+=1
	sim.water_access_cells=nearest

static func water_access(sim,origin: Vector2) -> Vector2:
	if not sim.walkable(origin):return Vector2(-1,-1)
	if sim.water_access_cells.is_empty():_build_water_access(sim)
	var width=int(sim.W)
	var index=int(sim.water_access_cells[int(origin.y)*width+int(origin.x)])
	if index<0:return Vector2(-1,-1)
	return Vector2(index%width+0.5,int(index/width)+0.5)

static func month(sim):
	for key in sim.s.crafting.jobs.keys():
		var a=sim.person(int(key))
		if a.is_empty() or a.health<=0 or a.role not in ["Artesano","Pastor"] or int(a.house)!=int(sim.s.crafting.jobs[key].house):cancel(sim,int(key))
	for family in sim.s.families:
		var house=int(family.id);var inventory=stock(sim,house)
		inventory.tools=maxf(0,float(inventory.tools)-sim._population_of(house)*0.025)
		sim.s.crafting.fish[str(house)]=minf(100,float(sim.s.crafting.fish.get(str(house),100))+4)
		herd_month(sim,house)
