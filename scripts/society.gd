extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Craft=preload("res://scripts/crafting.gd")
const Civ=preload("res://scripts/civilization.gd")
const SERVICE_TASKS=["Cazar","Apagar","Investigar caso","Cuidar","Enseñar","Fabricar","Mantener","Reclusión","Ronda"]

static func ensure(sim):
	if not sim.s.has("society"):sim.s.society={"fires":[],"cases":[],"next_case":1,"last_crime":-12}

static func valid(value) -> bool:
	if not value is Dictionary or not value.has_all(["fires","cases","next_case","last_crime"]):return false
	if not value.fires is Array or value.fires.size()>16 or not value.cases is Array or value.cases.size()>48:return false
	if not Checks.integer(value.next_case) or value.next_case<1 or not Checks.integer(value.last_crime):return false
	var ids={};var buildings={}
	for fire in value.fires:
		if not fire is Dictionary or not fire.has_all(["building","house","heat","age"]):return false
		for key in ["building","house","age"]:
			if not Checks.integer(fire[key]) or fire[key]<0:return false
		if not Checks.number(fire.heat) or fire.heat<0 or fire.heat>100 or buildings.has(int(fire.building)):return false
		buildings[int(fire.building)]=true
	for case in value.cases:
		if not case is Dictionary or not case.has_all(["id","house","suspect","victim","kind","evidence","status","remaining","month","prison"]):return false
		for key in ["id","house","suspect","victim","remaining","month","prison"]:
			if not Checks.integer(case[key]) or case[key]<0:return false
		if ids.has(int(case.id)) or case.id>=value.next_case:return false
		ids[int(case.id)]=true
		if case.kind not in ["theft","assault"] or case.status not in ["open","custody","closed"]:return false
		if not Checks.number(case.evidence) or case.evidence<0 or case.evidence>100 or case.remaining>12:return false
	return true

static func building(sim,id: int) -> Dictionary:
	for b in sim.s.buildings:
		if int(b.id)==id:return b
	return {}
static func detained(sim,id: int) -> Dictionary:
	for case in sim.s.society.cases:
		if case.status=="custody" and int(case.suspect)==id:return case
	return {}
static func find_case(sim,id: int) -> Dictionary:
	for case in sim.s.society.cases:
		if int(case.id)==id:return case
	return {}

static func ignite(sim,id: int) -> bool:
	ensure(sim)
	var b=building(sim,id)
	if b.is_empty() or b.kind in ["hearth","camp","road"] or b.progress<1 or sim.s.society.fires.size()>=16:return false
	for fire in sim.s.society.fires:
		if int(fire.building)==id:return false
	sim.s.society.fires.append({"building":id,"house":int(b.house),"heat":35.0,"age":0})
	for a in sim.s.agents:
		if a.house==b.house:a.next_think=0
	sim.log_event("¡Fuego en "+Civ.building_name(b.kind,Civ.era_for(sim,int(b.house)))+"! Hace falta una brigada cerca del edificio.","fire")
	return true

static func report_crime(sim,suspect: int,victim: int,kind: String="theft",apply_harm: bool=true) -> Dictionary:
	ensure(sim)
	var a=sim.person(suspect);var b=sim.person(victim)
	if sim.Planet.away(sim,suspect) or sim.Planet.away(sim,victim):return {}
	if a.is_empty() or b.is_empty() or a.health<=0 or b.health<=0 or a.age<16 or a.house!=b.house or a.id==b.id or kind not in ["theft","assault"]:return {}
	for case in sim.s.society.cases:
		if case.status!="closed" and int(case.suspect)==suspect:return {}
	var cases=sim.s.society.cases
	if cases.size()>=48:
		for old in cases:
			if old.status=="closed":cases.erase(old);break
	if cases.size()>=48:return {}
	var case={"id":int(sim.s.society.next_case),"house":int(a.house),"suspect":suspect,"victim":victim,"kind":kind,"evidence":15.0,"status":"open","remaining":0,"month":int(sim.s.month),"prison":0}
	sim.s.society.next_case+=1;cases.append(case)
	if kind=="theft":
		var stock=sim.stock_for(int(a.house));var taken=minf(2,stock.food);stock.food-=taken;a.carry.food+=taken
	elif apply_harm:b.health=maxf(1,float(b.health)-8)
	sim._bond_change(suspect,victim,-10)
	sim.remember(b,"Denunció un incidente relacionado con "+a.name+".",-5)
	sim.log_event(b.name+" denuncia "+("un hurto" if kind=="theft" else "una agresión")+". La ronda debe investigar antes de atribuir responsabilidades.","justice")
	return case

static func prison_capacity(sim,house: int) -> int:
	return sim._built_count("prison",house)*(4+sim._built_count("watchhouse",house)*2)

static func decide_case(sim,id: int,decision: String) -> String:
	var case=find_case(sim,id)
	if not sim.can_govern() or case.is_empty() or case.house!=sim.s.house or case.status!="open":return "No puedes resolver ese expediente."
	var a=sim.person(int(case.suspect))
	if a.is_empty():case.status="closed";return "El expediente se archiva por ausencia de la persona investigada."
	if decision=="mediate":
		if sim.s.resources.food<2:return "La mediación requiere dos alimentos para reparar el daño."
		sim.s.resources.food-=2;case.status="closed";a.mood=minf(100,a.mood+5)
		sim._bond_change(int(case.suspect),int(case.victim),8)
	elif decision=="release":
		case.status="closed"
	elif decision=="sentence":
		if sim.Planet.away(sim,int(a.id)):return "La persona investigada debe regresar antes de cumplir custodia."
		if case.evidence<70:return "Faltan pruebas: la investigación debe alcanzar 70."
		var used=0
		for item in sim.s.society.cases:
			if item.house==case.house and item.status=="custody":used+=1
		if used>=prison_capacity(sim,int(case.house)):return "No hay plazas de custodia. Construye un recinto y espera a que termine la obra."
		var jail={}
		for b in sim.s.buildings:
			if b.house==case.house and b.kind=="prison" and b.progress>=1:jail=b;break
		if jail.is_empty():return "Hace falta un recinto de custodia terminado."
		case.status="custody";case.remaining=3;case.prison=int(jail.id);a.raid=0;a.path=[];a.pi=0;a.next_think=0
		sim.remember(a,"Recibió una sentencia de tres meses tras una investigación.",-8)
	else:return "Decisión desconocida."
	sim.log_event("Se resuelve el expediente %d: %s." % [id,{"mediate":"mediación y reparación","release":"archivo","sentence":"tres meses de custodia"}[decision]],"justice")
	return "Resolución anotada."

static func options(sim,a: Dictionary) -> Array:
	var out=[]
	var house=int(a.house);var h=sim.home(house)
	var jail=detained(sim,int(a.id))
	if not jail.is_empty():
		var site=building(sim,int(jail.prison))
		if not site.is_empty():out.append({"task":"Reclusión","value":1000.0,"why":"Cumple una sentencia con plazo de salida.","pos":Vector2(site.x+0.5,site.y+0.5)})
		return out
	if a.age<16:return out
	for fire in sim.s.society.fires:
		if fire.house!=house:continue
		var site=building(sim,int(fire.building))
		if site.is_empty():continue
		var distance=Vector2(a.x,a.y).distance_to(Vector2(site.x,site.y))
		if a.role=="Bombero" or (distance<5 and a.traits[2]>0.6):
			out.append({"task":"Apagar","value":145.0 if a.role=="Bombero" else 105.0,"why":"Protege una construcción que está ardiendo.","pos":Vector2(site.x+0.5,site.y+0.5)})
			break
	if a.role=="Vigilante":
		for case in sim.s.society.cases:
			if case.house!=house or case.status!="open" or case.evidence>=100:continue
			var suspect=sim.person(int(case.suspect))
			if suspect.is_empty() or sim.Planet.away(sim,int(suspect.id)):continue
			out.append({"task":"Investigar caso","value":92.0,"why":"Recoge pruebas del expediente %d." % int(case.id),"pos":Vector2(suspect.x,suspect.y)})
			break
		out.append({"task":"Ronda","value":62.0,"why":"Vigila los caminos del poblado.","pos":sim._safe_spawn(h+Vector2(sim.rng.randf_range(-4,4),sim.rng.randf_range(-4,4)))})
	if a.role=="Sanador" and sim.stock_for(house).food>=1:
		var patient={};var health=90.0
		for b in sim.s.agents:
			if sim.Planet.away(sim,int(b.id)):continue
			if b.house==house and b.health>0 and b.health<health:patient=b;health=float(b.health)
		if not patient.is_empty():out.append({"task":"Cuidar","value":95.0,"why":"Busca a "+patient.name+" para atender sus heridas.","pos":Vector2(patient.x,patient.y)})
	if a.role=="Cazador" and float(sim.s.civilization.wildlife.get(str(house),100))>=10:
		var resource=sim._resource(a,1)
		if resource.x>=0:out.append({"task":"Cazar","value":78.0,"why":"Busca alimento y evita agotar la fauna local.","pos":resource})
	for role in ["Bombero","Sanador","Maestro","Ingeniero","Investigador"]:
		if a.role!=role:continue
		if role=="Ingeniero" and sim.stock_for(house).wood<2:continue
		var task={"Bombero":"Ronda","Sanador":"Ronda","Maestro":"Enseñar","Ingeniero":"Mantener","Investigador":"Investigar"}[role]
		var kind={"Bombero":"firepost","Sanador":"infirmary","Maestro":"school","Ingeniero":"power","Investigador":"laboratory"}[role]
		var target=h
		for b in sim.s.buildings:
			if b.house==house and b.kind==kind and b.progress>=1:target=Vector2(b.x+0.5,b.y+0.5);break
		if role in ["Ingeniero","Investigador","Maestro"] and target==h:continue
		out.append({"task":task,"value":75.0,"why":"Trabaja en el servicio de su comunidad.","pos":target})
	return out

static func work(sim,a: Dictionary,dt: float) -> bool:
	if a.task in ["Fabricar","Cuidar rebaño"]:
		Craft.work(sim,a,dt);return true
	if a.task=="Extraer mineral":
		var ore=Craft.desired_ore(sim,int(a.house))
		if ore.is_empty():a.next_think=0;return true
		Craft.add(sim,int(a.house),ore,dt*0.16);a.energy=maxf(0,a.energy-dt*0.2);return true
	if a.task=="Recoger fibras":
		Craft.add(sim,int(a.house),"fiber",dt*0.18);a.energy=maxf(0,a.energy-dt*0.15);return true
	if a.task=="Recoger arcilla":
		Craft.add(sim,int(a.house),"clay",dt*0.20);a.energy=maxf(0,a.energy-dt*0.15);return true
	if a.task=="Pescar":
		var key=str(int(a.house));var reserve=float(sim.s.crafting.fish.get(key,100));var amount=minf(reserve,dt*0.22)
		sim.s.crafting.fish[key]=maxf(0,reserve-amount);a.carry.food+=amount*Civ.production(sim,int(a.house))*(1+sim._built_count("fishing_camp",int(a.house))*0.25);a.energy=maxf(0,a.energy-dt*0.15)
		if a.carry.food>=4 or reserve<10:a.next_think=0
		return true
	if a.task not in SERVICE_TASKS:return false
	var stock=sim.stock_for(int(a.house))
	var pos=Vector2(a.x,a.y)
	match a.task:
		"Apagar":
			for fire in sim.s.society.fires:
				var b=building(sim,int(fire.building))
				if not b.is_empty() and b.house==a.house and pos.distance_to(Vector2(b.x+0.5,b.y+0.5))<3:
					var rate=2.8 if a.role=="Bombero" else 0.8
					fire.heat=maxf(0,float(fire.heat)-dt*rate*(1+sim._built_count("firepost",int(a.house))*0.25))
					if fire.heat<=0:sim.s.society.fires.erase(fire);sim.log_event("La brigada apaga un incendio antes de perder el edificio.","fire");a.next_think=0
					break
		"Investigar caso":
			for case in sim.s.society.cases:
				var suspect=sim.person(int(case.suspect))
				if case.status=="open" and case.house==a.house and not suspect.is_empty() and not sim.Planet.away(sim,int(suspect.id)) and pos.distance_to(Vector2(suspect.x,suspect.y))<3:
					case.evidence=minf(100,case.evidence+dt*(2+sim._built_count("watchhouse",int(a.house))))
					break
		"Cuidar":
			if stock.food<=0:return true
			for b in sim.s.agents:
				if sim.Planet.away(sim,int(b.id)):continue
				if b.house==a.house and b.health>0 and b.health<95 and pos.distance_to(Vector2(b.x,b.y))<3:
					var cost=minf(stock.food,dt*0.035);stock.food-=cost
					b.health=minf(100,b.health+cost*8*(1+sim._built_count("infirmary",int(a.house))*0.5)*(1.4 if Civ.has_tech(sim,int(a.house),"medicine") else 1.0));break
		"Cazar":
			var key=str(int(a.house));var wildlife=float(sim.s.civilization.wildlife.get(key,100))
			var amount=minf(wildlife,dt*0.22*(1+sim._built_count("hunter_lodge",int(a.house))*0.25))
			sim.s.civilization.wildlife[key]=maxf(0,wildlife-amount);a.carry.food+=amount*Civ.production(sim,int(a.house));Craft.add(sim,int(a.house),"hides",amount*0.25)
			if wildlife<10:a.next_think=0
		"Enseñar":stock.knowledge+=dt*0.07*Civ.research(sim,int(a.house))
		"Mantener":
			var cost=minf(stock.wood,dt*0.035);stock.wood-=cost;stock.knowledge+=cost*2
			sim.s.families[int(a.house)-1]["utility"]=minf(100,float(sim.s.families[int(a.house)-1].get("utility",0))+cost*20)
			for b in sim.s.buildings:
				if b.house==a.house and pos.distance_to(Vector2(b.x,b.y))<5:b["integrity"]=minf(100,float(b.get("integrity",100))+cost*8)
		"Reclusión":a.energy=minf(100,a.energy+dt*2)
	a.energy=maxf(0,a.energy-dt*0.12)
	return true

static func month(sim):
	ensure(sim)
	for case in sim.s.society.cases:
		var a=sim.person(int(case.suspect))
		if a.is_empty() or a.health<=0:case.status="closed";continue
		if int(case.house)!=int(sim.s.house) and case.status=="open" and case.evidence>=70 and not sim.Planet.away(sim,int(a.id)):
			var used=0
			for item in sim.s.society.cases:
				if item.house==case.house and item.status=="custody":used+=1
			if used<prison_capacity(sim,int(case.house)):
				for jail in sim.s.buildings:
					if jail.house==case.house and jail.kind=="prison" and jail.progress>=1:
						case.status="custody";case.remaining=4;case.prison=int(jail.id);a.raid=0;a.next_think=0;break
			elif sim.stock_for(int(case.house)).food>=2:
				sim.stock_for(int(case.house)).food-=2;case.status="closed"
		if case.status=="custody":
			var stock=sim.stock_for(int(case.house))
			if stock.food>=1:stock.food-=1;a.hunger=maxf(0,a.hunger-15)
			case.remaining=maxi(0,int(case.remaining)-1)
			if case.remaining==0 or building(sim,int(case.prison)).is_empty():
				case.status="closed";a.next_think=0;a.path=[];a.pi=0
				sim.remember(a,"Cumplió su sentencia y recuperó la libertad.",5)
		elif case.status=="open" and int(sim.s.month)-int(case.month)>24:case.status="closed"
	for fire in sim.s.society.fires.duplicate():
		var b=building(sim,int(fire.building))
		if b.is_empty():sim.s.society.fires.erase(fire);continue
		fire.age+=1;fire.heat=minf(100,fire.heat+12)
		b["integrity"]=maxf(0,float(b.get("integrity",100))-fire.heat*0.30)
		if b.integrity<=0:
			sim.log_event("Un incendio destruye "+Civ.building_name(b.kind,Civ.era_for(sim,int(b.house)))+".","fire")
			sim._remove_structure(b);sim.s.society.fires.erase(fire)
	if int(sim.s.month)<24:return
	if sim.s.society.fires.size()<4 and sim.rng.randf()<(0.015 if int(sim.s.difficulty)==0 else 0.035):
		var candidates=[]
		for b in sim.s.buildings:
			if b.progress>=1 and b.kind not in ["road","camp","hearth"]:candidates.append(b)
		if not candidates.is_empty():ignite(sim,int(candidates[sim.rng.randi_range(0,candidates.size()-1)].id))
	if int(sim.s.month)-int(sim.s.society.last_crime)<6:return
	for a in sim.s.agents:
		if a.id==sim.s.player or a.royal or a.age<16 or a.health<=0 or not detained(sim,int(a.id)).is_empty():continue
		var grievance=float(a.get("mind",{}).get("grievance",0))
		if (a.hunger>75 or grievance>60) and sim.rng.randf()<0.10:
			for b in sim.s.agents:
				if b.id!=a.id and b.house==a.house and b.health>0:
					if not report_crime(sim,int(a.id),int(b.id)).is_empty():sim.s.society.last_crime=int(sim.s.month)
					return
