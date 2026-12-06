extends RefCounted
const BASIC=["Pueblo","Vida","Construir"]
static func stage(sim) -> int:
	return 4 if int(sim.s.get("month",0))>0 or int(sim.s.get("era",0))>0 else sim.guide_count()

static func available(sim,feature: String,advanced: bool=false) -> bool:
	if advanced or feature in BASIC or feature=="Más":return true
	if sim.Districts.outside(sim) and feature in ["Mundo","Comarcas"]:return true
	var progress=stage(sim)
	# The residents list is needed to complete the conversation tutorial itself.
	if feature=="Habitantes":return true
	if feature=="Familia":return progress>=2
	if feature in ["Ejército","Servicios","Vecinos"]:return progress>=4 and int(sim.s.era)>=1
	return progress>=4

static func buildings(sim,advanced: bool=false) -> Array:
	return [] if advanced or stage(sim)>=4 else ["tent","store","toolbench"]
