extends RefCounted
const Catalog=preload("res://scripts/history_catalog.gd")
const Civ=preload("res://scripts/civilization.gd")
const Craft=preload("res://scripts/crafting.gd")
const Checks=preload("res://scripts/state_checks.gd")
const COLORS=["b77958","719478","799caa","a291b1","d4be84","c9cbc1"]
const COLOR_NAMES=["Arcilla","Bosque","Azul","Malva","Ocre","Lino"]

static func ensure(sim):
	if not sim.s.has("research"):sim.s.research={"jobs":{}}

static func duration(key: String) -> float:return 20.0+float(Catalog.TECHS[key].era)*3.0

static func valid(v,families: int) -> bool:
	if not v is Dictionary or not v.get("jobs") is Dictionary or v.jobs.size()>30:return false
	for house in v.jobs:
		var job=v.jobs[house]
		if not house is String or not house.is_valid_int() or int(house)<1 or int(house)>families:return false
		if not job is Dictionary or not Catalog.TECHS.has(str(job.get("key",""))):return false
		if not Checks.number(job.get("progress")) or job.progress<0 or job.progress>=duration(job.key):return false
	return true

static func error(sim,key: String,house: int=0) -> String:
	ensure(sim)
	if house==0:house=int(sim.s.house)
	if sim.s.research.jobs.has(str(house)):return "El consejo ya tiene una investigación en curso."
	return Civ.research_error(sim,key,house)

static func start(sim,key: String,house: int=0) -> String:
	if house==0:
		if not sim.can_govern():return "Necesitas gobernar para decidir la investigación."
		house=int(sim.s.house)
	if house<1 or house>sim.s.families.size():return "Clan desconocido."
	var message=error(sim,key,house)
	if not message.is_empty():return message
	message=Civ.reserve_research(sim,key,house)
	if not message.is_empty():return message
	sim.s.research.jobs[str(house)]={"key":key,"progress":0.0}
	return "Investigación iniciada: "+Catalog.TECHS[key].name+". Los recursos quedan reservados."

static func cancel(sim) -> String:
	ensure(sim)
	if not sim.can_govern():return "No controlas la investigación del poblado."
	var house=int(sim.s.house);var id=str(house)
	if not sim.s.research.jobs.has(id):return "No hay una investigación en curso."
	var job=sim.s.research.jobs[id];var tech=Catalog.TECHS[job.key];var unused=1.0-float(job.progress)/duration(job.key)
	var knowledge=floorf(float(tech.cost)*unused)
	Craft.add(sim,house,"knowledge",knowledge);sim.s.civilization.research_spent=maxf(0,sim.s.civilization.research_spent-knowledge)
	for material in tech.get("stock",{}):Craft.add(sim,house,material,floorf(float(tech.stock[material])*unused))
	sim.s.research.jobs.erase(id)
	return "Investigación cancelada. Se recuperan los recursos todavía no utilizados."

static func tick(sim,dt: float):
	ensure(sim)
	for id in sim.s.research.jobs.keys():
		var house=int(id);var job=sim.s.research.jobs[id];var rate=0.0
		for a in sim.s.agents:
			if a.house!=house or a.health<=0 or a.age<16 or a.energy<15 or a.hunger>=80 or not sim.Society.detained(sim,int(a.id)).is_empty() or sim.Planet.away(sim,int(a.id)):continue
			if a.role in ["Sabio","Maestro","Investigador"]:rate=maxf(rate,1.0+minf(0.5,float(a.skills[3])*0.025))
			elif a.role in ["Gobernante","Consejero"]:rate=maxf(rate,0.4)
		job.progress+=maxf(0,dt)*rate
		if job.progress>=duration(job.key):
			Civ.complete_research(sim,job.key,house);sim.s.research.jobs.erase(id)

static func plan_neighbors(sim):
	ensure(sim)
	for family in sim.s.families:
		var house=int(family.id)
		if house==int(sim.s.house) or sim._population_of(house)==0:continue
		for a in sim.s.agents:
			if a.house==house and a.role=="Guardián":
				var unit="archer" if int(a.id)%3==0 and Civ.has_tech(sim,house,"bowmaking") else "spearman"
				sim._equip_guard(int(a.id),unit,house)
		if sim.s.research.jobs.has(str(house)):continue
		for key in ["fine_tools","spear_drill","weaving","bowmaking","dyeing","masonry","logistics"]:
			if error(sim,key,house).is_empty():start(sim,key,house);break

static func color_banner(sim,index: int) -> String:
	if not sim.can_govern():return "Solo puedes cambiar el estandarte si gobiernas."
	if index<0 or index>=COLORS.size() or not Civ.has_tech(sim,int(sim.s.house),"dyeing"):return "Investiga primero tintes y colores."
	if sim.s.families[int(sim.s.house)-1].color==COLORS[index]:return "El estandarte ya tiene ese color."
	if Craft.amount(sim,int(sim.s.house),"dyed_cloth")<2:return "Necesitas dos telas teñidas."
	Craft.add(sim,int(sim.s.house),"dyed_cloth",-2);sim.s.families[int(sim.s.house)-1].color=COLORS[index]
	return "El clan estrena un estandarte de color "+COLOR_NAMES[index].to_lower()+"."
