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
		seen[int(person[0])]=int(person[1])
	var parents=value.get("parents",{})
	if not parents is Dictionary or parents.size()>seen.size():return false
	for key in parents:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not seen.has(int(key)):return false
		var child=int(key);var parent=parents[key]
		if not Checks.integer(parent) or not seen.has(int(parent)):return false
		# The age gap also excludes self-links and cycles.
		if seen[child]-seen[int(parent)]<16*YEAR_DAYS:return false
	var partners=value.get("partners",{})
	if not partners is Dictionary or partners.size()>seen.size():return false
	for key in partners:
		if not key is String or not key.is_valid_int() or str(int(key))!=key or not seen.has(int(key)):return false
		var other=partners[key]
		if not Checks.integer(other) or not seen.has(int(other)):return false
		if not Checks.integer(partners.get(str(int(other)))) or int(partners[str(int(other))])!=int(key):return false
		if not compatible_pair(int(key),int(other),seen,parents,int(day)):return false
	return Dialogue.valid(value.get("threads",{}),seen)

# JSON parses numeric fields as floats. Keep identity records canonical on reload.
static func restore_types(census: Dictionary,day: int):
	census.next_id=int(census.next_id)
	for person in census.people:
		person[0]=int(person[0]);person[1]=int(person[1])
	for turns in census.get("threads",{}).values():
		for turn in turns:turn.actor=int(turn.actor)
	ensure_families(census,day)
	for key in census.parents:census.parents[key]=int(census.parents[key])
	ensure_partners(census,day)
	for key in census.partners:census.partners[key]=int(census.partners[key])

# One recorded living parent per child. A missing link means unknown, not
# childless or orphaned. Older saves can acquire a deterministic initial census.
static func ensure_families(census: Dictionary,day: int):
	if census.has("parents"):return
	census.parents={}
	for person in census.people:
		if age(person,day)<16:assign_parent(census,person)

static func assign_parent(census: Dictionary,child: Array):
	var candidates=[]
	for person in census.people:
		var gap=int(child[1])-int(person[1])
		if gap>=18*YEAR_DAYS and gap<=45*YEAR_DAYS:candidates.append(int(person[0]))
	if not candidates.is_empty():
		census.parents[str(int(child[0]))]=candidates[posmod(int(child[0]),candidates.size())]

static func prune_families(census: Dictionary):
	var living={}
	for person in census.people:living[int(person[0])]=true
	for key in census.parents.keys():
		if not living.has(int(key)) or not living.has(int(census.parents[key])):census.parents.erase(key)

	# Remove both directions of links to departed residents.
	for key in census.get("partners",{}).keys():
		if not living.has(int(key)) or not living.has(int(census.partners[key])):census.partners.erase(key)

# Age gap also excludes direct ancestry (a recorded parent is at least 16
# years older). Unknown ancestry stays unknown; exclude recorded siblings.
static func compatible_pair(first: int,second: int,births: Dictionary,parents: Dictionary,day: int) -> bool:
	if first==second or day-int(births[first])<18*YEAR_DAYS or day-int(births[second])<18*YEAR_DAYS:return false
	if absi(int(births[first])-int(births[second]))>15*YEAR_DAYS:return false
	var parent=int(parents.get(str(first),0))
	return parent==0 or parent!=int(parents.get(str(second),0))

static func ensure_partners(census: Dictionary,day: int):
	if census.has("partners"):return
	census.partners={}
	refresh_partners(census,day)

# Deterministic greedy matching of unmatched adults, bounded by 250 people.
# Run on initialization, population changes and monthly ticks, not on render.
static func refresh_partners(census: Dictionary,day: int):
	var births={}
	var available=[]
	var partners=census.partners
	for person in census.people:
		var id=int(person[0]);births[id]=int(person[1])
		if day-int(person[1])>=18*YEAR_DAYS and not partners.has(str(id)):available.append(id)
	var parents=census.get("parents",{})
	for i in range(available.size()):
		var first=int(available[i])
		if partners.has(str(first)):continue
		for j in range(i+1,available.size()):
			var second=int(available[j])
			if partners.has(str(second)) or not compatible_pair(first,second,births,parents,day):continue
			partners[str(first)]=second;partners[str(second)]=first
			break

# Derived only when inspecting a resident; no second census or per-frame updates.
static func family(census: Dictionary,id: int) -> Dictionary:
	var result={"parent":"","partner":"","children":[],"siblings":[]}
	var partner=int(census.get("partners",{}).get(str(id),0))
	var parents=census.get("parents",{})
	var parent=int(parents.get(str(id),0))
	for person in census.people:
		var other=int(person[0])
		if other==id:continue
		if other==parent:result.parent=person[2]
		if other==partner:result.partner=person[2]
		if int(parents.get(str(other),0))==id:result.children.append(person[2])
		elif parent>0 and int(parents.get(str(other),0))==parent:result.siblings.append(person[2])
	return result

static func reconcile_population(clan: Dictionary,seed_value: int,key: String,day: int,initialize: bool=false):
	if not clan.has("settlement"):
		if not initialize:return
		clan.settlement={"next_id":1,"people":[]}
	else:initialize=false
	var census=clan.settlement
	var population=clampi(int(clan.population),0,MAX_POPULATION)
	if not initialize:ensure_families(census,day)
	if census.people.size()==population:
		ensure_families(census,day)
		ensure_partners(census,day)
		return
	# Separate RNG prevents inspecting a census from changing combat or home AI.
	var random=RandomNumberGenerator.new()
	random.seed=seed_value^int(key.hash())^day^int(census.next_id)
	while census.people.size()>population:
		# The strategic model supplies net population changes, not individual causes.
		census.people.remove_at(random.randi_range(0,census.people.size()-1))
	if not initialize:prune_families(census)
	while census.people.size()<population:
		var born=day-random.randi_range(0,65*YEAR_DAYS) if initialize else day
		var person=[int(census.next_id),born,NAMES[random.randi_range(0,NAMES.size()-1)]]
		census.people.append(person)
		census.next_id=int(census.next_id)+1
		if not initialize:assign_parent(census,person)
	ensure_families(census,day)
	ensure_partners(census,day)
	refresh_partners(census,day)
	Dialogue.prune(census)

static func age(person: Array,day: int) -> int:
	return maxi(0,floori(float(day-int(person[1]))/YEAR_DAYS))

static func identity(region: String,index: int,person: Array) -> String:
	return "%s:%d:%d" % [region,index+1,int(person[0])]
