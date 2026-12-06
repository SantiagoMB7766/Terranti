extends RefCounted
# Compact, lazy identity layer for foreign clans. The atlas remains authoritative
# for population and stocks; residents are not added to the home simulation.
const Dialogue=preload("res://scripts/foreign_dialogue.gd")
const Checks=preload("res://scripts/state_checks.gd")
const NAMES=["Ari","Nora","Elio","Lía","Gael","Vera","Milo","Iris","Eira","Teo","Ada","Dara","Ilan","Sira","Nilo","Mara","Aren","Yara","Oren","Aina","Nael","Cira","Duna","Lior","Alda","Taro","Elara"]
const MAX_POPULATION=250
const YEAR_DAYS=360

static func valid(value,population,day) -> bool:
	if not value is Dictionary or not Checks.integer(population) or population<0 or population>MAX_POPULATION:return false
	if not Checks.integer(value.get("next_id")) or value.next_id<1 or value.next_id>1000000000:return false
	if not value.get("people") is Array or value.people.size()!=int(population):return false
	var seen={}
	for person in value.people:
		if not person is Array or person.size()!=3:return false
		if not Checks.integer(person[0]) or person[0]<1 or person[0]>=value.next_id or seen.has(int(person[0])):return false
		if not Checks.integer(person[1]) or person[1]< -100*YEAR_DAYS or person[1]>day:return false
		if not person[2] is String or person[2].is_empty() or person[2].length()>32:return false
		seen[int(person[0])]=true
	return Dialogue.valid(value.get("threads",{}),seen)

# JSON parses numeric fields as floats. Keep identity records canonical on reload.
static func restore_types(census: Dictionary):
	census.next_id=int(census.next_id)
	for person in census.people:
		person[0]=int(person[0]);person[1]=int(person[1])
	for turns in census.get("threads",{}).values():
		for turn in turns:turn.actor=int(turn.actor)

static func reconcile_population(clan: Dictionary,seed_value: int,key: String,day: int,initialize: bool=false):
	if not clan.has("settlement"):
		if not initialize:return
		clan.settlement={"next_id":1,"people":[]}
	else:initialize=false
	var census=clan.settlement
	var population=clampi(int(clan.population),0,MAX_POPULATION)
	if census.people.size()==population:return
	# Separate RNG prevents inspecting a census from changing combat or home AI.
	var random=RandomNumberGenerator.new()
	random.seed=seed_value^int(key.hash())^day^int(census.next_id)
	while census.people.size()>population:
		# The strategic model supplies net population changes, not individual causes.
		census.people.remove_at(random.randi_range(0,census.people.size()-1))
	while census.people.size()<population:
		var born=day-random.randi_range(0,65*YEAR_DAYS) if initialize else day
		census.people.append([int(census.next_id),born,NAMES[random.randi_range(0,NAMES.size()-1)]])
		census.next_id=int(census.next_id)+1
	Dialogue.prune(census)

static func age(person: Array,day: int) -> int:
	return maxi(0,floori(float(day-int(person[1]))/YEAR_DAYS))

static func identity(region: String,index: int,person: Array) -> String:
	return "%s:%d:%d" % [region,index+1,int(person[0])]
