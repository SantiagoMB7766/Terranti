extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Catalog=preload("res://scripts/history_catalog.gd")
const Craft=preload("res://scripts/crafting.gd")
const ERAS=Catalog.ERAS
const KNOWLEDGE=Catalog.KNOWLEDGE
const YEARS=Catalog.YEARS
const BUILDINGS=Catalog.BUILDINGS
const JOBS=Catalog.JOBS
const FOCUSES=["subsistence","society","warfare"]

static func ensure(sim):
	if not sim.s.has("civilization"):sim.s.civilization={"schema":2,"focus":"subsistence","projects":0,"last_project":-12,"wildlife":{},"achievements":[],"technologies":["stoneworking"],"research_spent":0.0}
	var civ=sim.s.civilization
	if not civ.has("achievements"):civ["achievements"]=[]
	for family in sim.s.families:
		if not family.has("era"):family["era"]=int(sim.s.era) if family.id==sim.s.house else 0
		if not family.has("technologies"):family["technologies"]=[]
		for phase in range(mini(ERAS.size(),era_for(sim,int(family.id))+1)):
			if Catalog.AUTO_TECH[phase] not in family.technologies:family.technologies.append(Catalog.AUTO_TECH[phase])
	for phase in range(mini(ERAS.size(),int(sim.s.era)+1)):
		if Catalog.AUTO_TECH[phase] not in civ.technologies:civ.technologies.append(Catalog.AUTO_TECH[phase])

static func migrate(state: Dictionary):
	var civ=state.get("civilization",{})
	if int(civ.get("schema",0))==2:return
	var old=int(state.era)
	state.era=Catalog.LEGACY_ERAS[clampi(old,0,12)]
	for b in state.get("buildings",[]):
		if b.kind=="farm" and b.house==state.house and float(b.progress)>=1:state.era=maxi(2,int(state.era))
	if not state.has("civilization"):state["civilization"]={"focus":"subsistence","projects":0,"last_project":-12,"wildlife":{},"achievements":[]}
	civ=state.civilization;civ["schema"]=2;civ["technologies"]=legacy_technologies(old);civ["research_spent"]=0.0
	var mapped=[]
	for value in civ.get("achievements",[]):
		var phase=int(Catalog.LEGACY_ERAS[clampi(int(value),0,12)])
		if phase not in mapped:mapped.append(phase)
	civ.achievements=mapped
	for family in state.families:
		var previous=int(family.get("era",old if family.id==state.house else 0))
		family["era"]=Catalog.LEGACY_ERAS[clampi(previous,0,12)]
		for b in state.get("buildings",[]):
			if b.kind=="farm" and b.house==family.id and float(b.progress)>=1:family.era=maxi(2,int(family.era))
		family["technologies"]=legacy_technologies(previous)
	# Retained structures remain usable after migration. No progress or building is deleted.

static func legacy_technologies(old: int) -> Array:
	var phase=int(Catalog.LEGACY_ERAS[clampi(old,0,12)]);var values=[]
	for i in range(phase+1):values.append(Catalog.AUTO_TECH[i])
	if old>=4:values.append("writing")
	if old>=6:values.append("printing")
	if old>=8:values.append("electricity")
	if old>=9:values.append("medicine")
	if old>=10:values.append("computing")
	if old>=11:values.append("rocketry")
	return values

static func schema(value) -> int:
	return int(value.get("schema",0)) if value is Dictionary and Checks.integer(value.get("schema",0)) else -1
static func max_era(raw) -> int:return ERAS.size()-1 if schema(raw.get("civilization",{}))==2 else 12
static func tech_valid(values) -> bool:
	if not values is Array or values.size()>Catalog.TECHS.size():return false
	var seen={}
	for key in values:
		if not key is String or not Catalog.TECHS.has(key) or seen.has(key):return false
		seen[key]=true
	return true
static func valid(value) -> bool:
	if not value is Dictionary or not value.has_all(["focus","projects","last_project","wildlife"]):return false
	if value.focus not in FOCUSES or not value.wildlife is Dictionary or value.wildlife.size()>30:return false
	if value.has("schema") and schema(value)!=2:return false
	for key in ["projects","last_project"]:
		if not Checks.number(value[key]) or float(value[key])!=floorf(value[key]):return false
	if value.projects<0:return false
	if schema(value)==2:
		if not value.has_all(["technologies","research_spent"]) or not tech_valid(value.technologies):return false
		if not Checks.number(value.research_spent) or value.research_spent<0 or value.research_spent>1000000000000:return false
	if value.has("achievements"):
		var limit=ERAS.size() if schema(value)==2 else 13
		if not value.achievements is Array or value.achievements.size()>limit:return false
		var seen={}
		for era in value.achievements:
			if not Checks.number(era) or float(era)!=floorf(era) or era<0 or era>=limit or seen.has(int(era)):return false
			seen[int(era)]=true
	for key in value.wildlife:
		if not key is String or not key.is_valid_int() or not Checks.number(value.wildlife[key]) or value.wildlife[key]<0 or value.wildlife[key]>100:return false
	return true

static func era_for(sim,house: int) -> int:return int(sim.s.era) if house==int(sim.s.house) else int(sim.s.families[house-1].get("era",0))
static func has_tech(sim,house: int,key: String) -> bool:
	var values=sim.s.civilization.technologies if house==int(sim.s.house) else sim.s.families[house-1].get("technologies",[])
	return key in values
static func building_error(sim,kind: String,house: int) -> String:
	var definition=Catalog.building(kind)
	var required=int(definition.get("era",0))
	if era_for(sim,house)<required:return "Se desbloquea en "+ERAS[required]+"."
	var tech=str(definition.get("tech",""))
	if not tech.is_empty() and not has_tech(sim,house,tech):return "Investiga "+Catalog.TECHS[tech].name+"."
	return ""
static func research_error(sim,key: String,house: int=0) -> String:
	if house==0:house=int(sim.s.house)
	if not Catalog.TECHS.has(key):return "Tecnología desconocida."
	if has_tech(sim,house,key):return "Ya se conoce."
	var tech=Catalog.TECHS[key]
	if era_for(sim,house)<int(tech.era):return "Se abre en "+ERAS[int(tech.era)]+"."
	for parent in tech.requires:
		if not has_tech(sim,house,parent):return "Requiere "+Catalog.TECHS[parent].name+"."
	if sim.stock_for(house).knowledge<float(tech.cost):return "Falta conocimiento disponible."
	for material in tech.get("stock",{}):
		if Craft.amount(sim,house,material)<float(tech.stock[material]):return "Falta "+Craft.material_label(material)+"."
	return ""

static func reserve_research(sim,key: String,house: int) -> String:
	var error=research_error(sim,key,house)
	if not error.is_empty():return error
	var tech=Catalog.TECHS[key];sim.stock_for(house).knowledge-=float(tech.cost)
	var civ=sim.s.civilization if house==int(sim.s.house) else sim.s.families[house-1]
	civ["research_spent"]=float(civ.get("research_spent",0))+float(tech.cost)
	for material in tech.get("stock",{}):Craft.add(sim,house,material,-float(tech.stock[material]))
	return ""

static func complete_research(sim,key: String,house: int):
	var civ=sim.s.civilization if house==int(sim.s.house) else sim.s.families[house-1]
	if key not in civ.technologies:civ.technologies.append(key)
	if house==int(sim.s.house):sim.log_event("El poblado incorpora "+Catalog.TECHS[key].name.to_lower()+".","discovery")

static func research_technology(sim,key: String) -> String:
	if not sim.can_govern():return "No puedes decidir la investigación del clan."
	var error=reserve_research(sim,key,int(sim.s.house))
	if not error.is_empty():return error
	complete_research(sim,key,int(sim.s.house))
	return "Tecnología incorporada: "+Catalog.TECHS[key].name+"."

static func knowledge_total(sim) -> float:return float(sim.s.resources.knowledge)+float(sim.s.civilization.research_spent)
static func transition_requirements(sim,house: int) -> Array:
	var era=era_for(sim,house);var out=[]
	if era==2:out=[{"text":"Un cultivo terminado","done":sim._built_count("farm",house)>0},{"text":"Dos recipientes de cerámica","done":Craft.amount(sim,house,"pottery")>=2}]
	elif era==3:out=[{"text":"Dos unidades de cobre","done":Craft.amount(sim,house,"copper")>=2}]
	elif era==4:out=[{"text":"Dos unidades de bronce","done":Craft.amount(sim,house,"bronze")>=2}]
	elif era==5:out=[{"text":"Dos unidades de hierro","done":Craft.amount(sim,house,"iron")>=2},{"text":"Escritura y registros","done":has_tech(sim,house,"writing")}]
	return out

static func month(sim):
	ensure(sim);Craft.month(sim)
	for family in sim.s.families:
		var house=int(family.id);family["utility"]=maxf(0,float(family.get("utility",0))-10)
		if sim._population_of(house)==0:continue
		var era=era_for(sim,house);var stock=sim.stock_for(house)
		var ready=true
		for requirement in transition_requirements(sim,house):
			if not requirement.done:ready=false
		var knowledge=knowledge_total(sim) if house==int(sim.s.house) else float(stock.knowledge)+float(family.get("research_spent",0))
		if era<ERAS.size()-1 and knowledge>=KNOWLEDGE[era] and int(sim.s.month)/12>=YEARS[era] and ready:
			era+=1;family.era=era
			if house==int(sim.s.house):sim.s.era=era
			if Catalog.AUTO_TECH[era] not in family.technologies:family.technologies.append(Catalog.AUTO_TECH[era])
			if house==int(sim.s.house) and Catalog.AUTO_TECH[era] not in sim.s.civilization.technologies:sim.s.civilization.technologies.append(Catalog.AUTO_TECH[era])
			sim.log_event(family.name+" entra en "+ERAS[era]+".","discovery")
		var key=str(house);sim.s.civilization.wildlife[key]=minf(100,float(sim.s.civilization.wildlife.get(key,100))+3)
		if house!=int(sim.s.house):
			for technology in ["writing","printing","electricity","medicine","computing","rocketry"]:
				if _research_neighbor(sim,house,technology):break
	var current=int(sim.s.era);var completed=false
	for value in sim.s.civilization.achievements:
		if int(value)==current:completed=true;break
	if sim.can_govern() and not completed and goal_complete(sim,current):
		sim.s.civilization.achievements.append(current);sim.s.resources.knowledge+=20+current*10;sim.s.legitimacy=minf(100,sim.s.legitimacy+3)
		sim.log_event("Se cumple una meta de la etapa: "+goal(current)+".","objective")
	if current==ERAS.size()-1 and int(sim.s.month)-int(sim.s.civilization.last_project)>=12:
		var cost=2000.0*(1+int(sim.s.civilization.projects)*0.2)
		if sim.s.resources.knowledge>=cost:
			sim.s.resources.knowledge-=cost;sim.s.civilization.research_spent+=cost;sim.s.civilization.projects+=1;sim.s.civilization.last_project=int(sim.s.month)
			sim.log_event("Se completa el proyecto contemporáneo %d. La investigación continúa." % int(sim.s.civilization.projects),"discovery")
static func production(sim,house: int) -> float:
	var tools=Craft.amount(sim,house,"tools")/maxf(1,sim._population_of(house))
	var bonus=era_for(sim,house)*0.045+float(sim.s.families[house-1].get("utility",0))*0.002+minf(0.20,tools*0.20)
	if house==int(sim.s.house):bonus+=minf(0.5,int(sim.s.civilization.projects)*0.005)
	return 1+bonus+(0.10 if has_tech(sim,house,"fine_tools") else 0)
static func research(sim,house: int) -> float:
	return production(sim,house)+sim._built_count("school",house)*0.30+sim._built_count("laboratory",house)*0.60+sim._built_count("spaceport",house)*0.80+(0.25 if has_tech(sim,house,"printing") else 0)+(0.40 if has_tech(sim,house,"computing") else 0)
static func military(sim,house: int) -> float:return 1+era_for(sim,house)*0.10+(0.10 if house==int(sim.s.house) and sim.s.civilization.focus=="warfare" else 0)
static func job_name(role: String,era: int) -> String:
	match role:
		"Gobernante":return "Jefe del clan" if era<6 else "Monarca"
		"Vigilante":return "Ronda del clan" if era<6 else "Alguacil" if era<9 else "Policía"
		"Bombero":return "Portador de agua" if era<6 else "Brigadista" if era<9 else "Bombero"
		"Sanador":return "Cuidador del clan" if era<6 else "Sanador" if era<9 else "Personal sanitario"
		"Artesano":return "Tallador" if era<2 else "Artesano"
		"Sabio":return "Relator del clan" if era<6 else "Estudioso"
		"Maestro":return "Preceptor" if era<8 else "Docente"
		"Guardián":return "Guerrero" if era<6 else "Soldado"
	return role
static func building_name(kind: String,era: int) -> String:
	if kind=="prison":return "Recinto de custodia" if era<7 else "Cárcel"
	if kind=="firepost":return "Reserva de agua" if era<6 else "Casa de brigadas" if era<9 else "Parque de bomberos"
	if kind=="watchhouse":return "Casa de la ronda" if era<9 else "Comisaría"
	if kind=="infirmary":return "Casa de cuidados" if era<9 else "Clínica"
	if kind=="school":return "Casa del saber" if era<8 else "Escuela"
	if kind=="laboratory":return "Gabinete científico" if era<9 else "Laboratorio"
	if kind=="tent":return "Refugio" if era<2 else "Vivienda"
	return str(Catalog.building(kind).get("name",{"hearth":"Hoguera","camp":"Campamento"}.get(kind,kind)))

static func goal(era: int) -> String:
	return ["Organizar la talla y preparar herramientas","Establecer un puesto de pesca","Cultivar y fabricar cerámica","Fundir cobre","Preparar bronce","Preparar hierro y registrar conocimientos","Organizar enseñanza y custodia","Poner un taller en manos de artesanos","Difundir conocimiento con la imprenta","Mantener servicios e investigación contemporáneos"][era]
static func goal_complete(sim,era: int) -> bool:
	var house=int(sim.s.house)
	match era:
		0:return sim._built_count("toolbench",house)>0 and Craft.amount(sim,house,"tools")>=2
		1:return sim._built_count("fishing_camp",house)>0
		2:return sim._built_count("farm",house)>0 and Craft.amount(sim,house,"pottery")>=2
		3:return Craft.amount(sim,house,"copper")>=2
		4:return Craft.amount(sim,house,"bronze")>=2
		5:return Craft.amount(sim,house,"iron")>=2 and has_tech(sim,house,"writing")
		6:return sim._built_count("school",house)>0 and sim._built_count("prison",house)>0
		7:return sim._built_count("workshop",house)>0
		8:return has_tech(sim,house,"printing")
		9:return sim._built_count("power",house)>0 and sim._built_count("laboratory",house)>0
	return false


static func _research_neighbor(sim,house: int,key: String) -> bool:
	if not reserve_research(sim,key,house).is_empty():return false
	complete_research(sim,key,house);return true
