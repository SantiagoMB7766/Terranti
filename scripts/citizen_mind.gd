extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
# Utility AI: no model weights, network calls, external services or per-frame training.
# Persistent state is deliberately small and JSON-compatible.
const GOALS = ["security","family","craft","knowledge","community","influence"]
const LABELS = {"security":"vivir con seguridad", "family":"cuidar de su familia", "craft":"dominar su oficio", "knowledge":"aprender y descubrir", "community":"ayudar a la comunidad", "influence":"ganar influencia"}
const JOB_SKILLS = {"Recolectar":0,"Cultivar":0,"Cortar madera":1,"Extraer piedra":1,"Construir":1,"Investigar":3}

static func goal_label(goal: String) -> String:
	return str(LABELS.get(goal,"encontrar su camino"))

static func fresh(a: Dictionary, month: int) -> Dictionary:
	return {"goal":choose_goal(a,0.0,60.0),"since":month,"grievance":0.0,"last_social":-1,"subject":0}

static func ensure(a: Dictionary, month: int) -> Dictionary:
	if not a.has("mind"):a["mind"]=fresh(a,month)
	return a.mind

static func valid(m) -> bool:
	if not m is Dictionary or not m.has_all(["goal","since","grievance","last_social","subject"]):return false
	if m.goal not in GOALS:return false
	for key in ["since","grievance","last_social","subject"]:
		if not Checks.number(m[key]):return false
	for key in ["since","last_social","subject"]:
		if float(m[key])!=floorf(float(m[key])):return false
	return m.grievance>=0 and m.grievance<=100 and m.subject>=0 and m.since>=0 and m.last_social>=-1

static func choose_goal(a: Dictionary, grievance: float, authority: float) -> String:
	# Immediate survival takes precedence at every age.
	if a.hunger>=75 or a.health<55:return "security"
	if a.age<16:return "knowledge"
	# Compare the six utility scores in GOALS order, without allocating a
	# dictionary. Strict comparisons preserve the original tie priority.
	var traits=a.traits;var skills=a.skills
	var best="security"
	var best_score=22.0+(100.0-float(a.health))*0.45+float(a.hunger)*0.23+(1.0-float(traits[0]))*8.0
	var score=20.0+minf(24.0,a.children.size()*8.0)+(12.0 if int(a.partner)>0 else 0.0)+float(traits[2])*12.0
	if score>best_score:best="family";best_score=score
	score=24.0+maxf(float(skills[0]),float(skills[1]))*1.6+float(traits[3])*16.0
	if score>best_score:best="craft";best_score=score
	score=18.0+float(traits[1])*35.0+float(skills[3])*1.4
	if score>best_score:best="knowledge";best_score=score
	score=22.0+float(traits[2])*32.0
	if score>best_score:best="community";best_score=score
	score=12.0+float(a.get("ambition",0.5))*33.0+grievance*0.24+maxf(0.0,50.0-authority)*0.30
	if score>best_score:best="influence"
	return best

static func adjust_grievance(a: Dictionary, delta: float, month: int):
	var m=ensure(a,month)
	m.grievance=clampf(float(m.grievance)+delta,0.0,100.0)

static func monthly(a: Dictionary, month: int, authority: float, tax: int):
	var m=ensure(a,month)
	var delta=-1.5 if a.hunger<45 and a.mood>60 else 0.0
	delta+=maxf(0.0,float(a.hunger)-55.0)*0.10
	delta+=maxf(0.0,55.0-float(a.mood))*0.08
	delta+=maxf(0.0,45.0-authority)*0.04
	if tax==2:delta+=1.0+float(a.traits[1])*1.2
	elif tax==0:delta-=1.0
	m.grievance=clampf(float(m.grievance)+delta,0.0,100.0)
	# Long-term goals normally remain stable for at least six months.
	if month-int(m.since)>=6 or ((a.hunger>=75 or a.health<55) and m.goal!="security"):
		var next=choose_goal(a,float(m.grievance),authority)
		if next!=m.goal:m.goal=next;m.since=month

static func job_score(a: Dictionary, job: Dictionary, stock: Dictionary, population: int) -> float:
	var skill=int(JOB_SKILLS.get(job.task,0))
	var score=24.0+(22.0 if job.role==a.role else 0.0)+float(a.traits[1])*8.0+minf(12.0,float(a.skills[skill])*1.5)
	var threshold=maxf(30.0,population*3.0) if job.resource=="food" else maxf(15.0,population*0.6)
	if job.resource!="knowledge":score+=clampf((threshold-float(stock.get(job.resource,0.0)))/threshold,0.0,1.0)*32.0
	if job.task=="Construir":score+=18.0
	var goal=str(a.get("mind",{}).get("goal","craft"))
	if goal in ["security","family"] and job.resource=="food":score+=10.0
	if goal=="knowledge" and job.task=="Investigar":score+=16.0
	if goal=="craft" and job.role==a.role:score+=9.0
	if goal=="community" and job.task=="Construir":score+=8.0
	# A little continuity prevents frequent oscillation between similar jobs.
	if a.task==job.task:score+=7.0
	return score

static func job_reason(a: Dictionary, job: Dictionary, stock: Dictionary) -> String:
	if job.resource!="knowledge" and float(stock.get(job.resource,0.0))<15.0:return "Intenta cubrir la escasez de su clan."
	if a.role==job.role:return "Quiere mejorar en su oficio y aportar al poblado."
	return "Su objetivo personal y las necesidades del clan orientan su trabajo."

static func social_score(a: Dictionary, bond: float) -> float:
	var goal=str(a.get("mind",{}).get("goal","craft"))
	return 28.0+(100.0-float(a.mood))*0.47+float(a.traits[2])*13.0+maxf(0.0,bond)*0.09+(10.0 if goal in ["family","community"] else 0.0)

static func encounter(a: Dictionary,b: Dictionary) -> float:
	if a.hunger>75 and b.hunger>75:return -3.0-float(a.traits[0])-float(b.traits[0])
	var affinity=2.0+float(a.traits[2])+float(b.traits[2])-absf(float(a.traits[1])-float(b.traits[1]))*1.7
	if a.role==b.role:affinity+=0.75
	if a.mood<30 and b.mood<30:affinity-=3.0
	return affinity

static func challenge_score(a: Dictionary) -> float:
	return float(a.get("ambition",0.5))*32.0+float(a.traits[0])*20.0+(100.0-float(a.loyalty))*0.22+float(a.get("mind",{}).get("grievance",0))*0.32

static func policy_reaction(a: Dictionary, mood: float, legitimacy: float) -> float:
	var weight=0.55+float(a.traits[2])*0.5
	if a.hunger>65:weight+=0.35
	return clampf(mood*weight+legitimacy*0.25,-18.0,18.0)

static func opinion(a: Dictionary, month: int) -> String:
	var mind=ensure(a,month)
	if a.hunger>=75:return "Me preocupa conseguir comida antes de que alguien enferme."
	if a.health<50:return "No tengo fuerzas. Ojalá pudiera recuperarme."
	if float(mind.grievance)>=60:return "He perdido la confianza en quienes gobiernan. No olvido lo que ha pasado."
	if float(mind.grievance)>=25:return "Hay decisiones del consejo que todavía me preocupan."
	if a.age<16:return "Quiero aprender de los mayores. Algún día tendré mi propio oficio."
	match str(mind.goal):
		"family":return "Quiero que mi familia tenga un lugar seguro donde vivir."
		"security":return "Lo primero es tener reservas y un techo cuando llegue el frío."
		"craft":return "Quiero ser cada vez mejor en mi oficio."
		"knowledge":return "Me gustaría descubrir algo que sirva a los que vengan después."
		"community":return "Si nos ayudamos entre todos, este lugar puede prosperar."
		"influence":return "Algún día me gustaría que el consejo escuchara también mi voz."
	return "Aún estoy buscando mi lugar en el clan."
