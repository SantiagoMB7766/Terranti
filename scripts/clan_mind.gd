extends RefCounted
# Strategic utility AI. Evaluated monthly, never per frame. No network or model weights.
const INTENTS = ["recover","prosper","trade","defend","raid","peace","tribute","quiet"]
const LABELS = {"recover":"Recuperar reservas","prosper":"Desarrollar el poblado","trade":"Mantener intercambios","defend":"Proteger a sus familias","raid":"Preparar una ofensiva","peace":"Buscar una tregua","tribute":"Sostener el tributo","quiet":"Observar la frontera"}

static func fresh(month: int) -> Dictionary:
	return {"intent":"quiet","reason":"El consejo observa a sus vecinos.","last_action":month-12,"truce_until":0,"last_gift":-12,"war_since":-1,"peace_offer":false}

static func valid(value) -> bool:
	if not value is Dictionary or not value.has_all(["intent","reason","last_action","truce_until","last_gift","war_since","peace_offer"]):return false
	if value.intent not in INTENTS or not value.reason is String or value.reason.length()>250 or not value.peace_offer is bool:return false
	for k in ["last_action","truce_until","last_gift","war_since"]:
		var v=value[k]
		if not (v is int or v is float) or not is_finite(float(v)) or float(v)!=floorf(float(v)):return false
	return value.truce_until>=0 and value.war_since>=-1

static func label(intent: String) -> String:
	return str(LABELS.get(intent,"Observar la frontera"))

static func decide(report: Dictionary, rel: Dictionary, month: int, difficulty: int) -> Dictionary:
	var food=float(report.food)
	var population=int(report.population)
	var guards=int(report.guards)
	var power=float(report.power)
	var opponent=float(report.opponent)
	var bold=float(report.bold)
	var threshold=maxf(18.0,population*3.0)
	var strategy=rel.strategy
	if population==0:return {"intent":"quiet","reason":"No quedan habitantes vivos."}
	if rel.status=="vassal":return {"intent":"tribute","reason":"El consejo debe sostener a su gente y pagar tributo."}
	if rel.status=="war":
		if food<threshold or guards<2 or (strategy.war_since>=0 and month-int(strategy.war_since)>=12 and power<opponent*0.8):
			return {"intent":"peace","reason":"Las reservas o las fuerzas no permiten sostener la guerra."}
		if power>opponent*1.15 and food>=threshold+12 and guards>=2:
			return {"intent":"raid","reason":"Tiene tropas y provisiones para presionar la frontera."}
		return {"intent":"defend","reason":"Prefiere conservar sus fuerzas y proteger el poblado."}
	if food<threshold:return {"intent":"recover","reason":"La comida escasea; prefiere asegurar la próxima cosecha."}
	if rel.status=="trade":return {"intent":"trade","reason":"Los intercambios regulares favorecen su economía."}
	# Aggression is earned by hostility, not a random monthly roll.
	if difficulty>0 and month>=18 and month>=int(strategy.truce_until) and float(rel.opinion)<=-35 and float(rel.grievance)>=25 and guards>=2 and power>=opponent*(1.35-bold*0.25) and food>=threshold+20:
		return {"intent":"raid","reason":"Recuerda agravios y cree que dispone de superioridad militar."}
	if float(rel.opinion)>=45:return {"intent":"trade","reason":"Confía en los vecinos y busca intercambios mutuamente útiles."}
	return {"intent":"prosper","reason":"Concentra sus recursos en ampliar y proteger su asentamiento."}
