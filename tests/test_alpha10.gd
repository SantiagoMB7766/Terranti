extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func run():
	var sim=Sim.new();sim.create("Encina","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,9917)
	var initial=sim.s.duplicate(true)
	# Every failure must be transactional, including malformed nested state.
	for field in ["tax_level","objective","completed_objectives","exiled","rng","onboarding_seen"]:
		var bad=initial.duplicate(true);bad[field]={"bad":1}
		check(not sim.restore(bad) and sim.s.clan=="Encina","Reject malformed "+field+" without changing the open game")
	for field in ["gender","eyes","accessory"]:
		var bad=initial.duplicate(true);bad.agents[0].look[field]="bad"
		check(not sim.restore(bad),"Reject corrupt appearance "+field)
	var bad=initial.duplicate(true);bad.month=1.5
	check(not sim.validate(bad),"Fractional calendar rejected")
	bad=initial.duplicate(true);bad.economy.auto_jobs=[]
	check(not sim.validate(bad),"Corrupt automatic council setting rejected")
	bad=initial.duplicate(true);bad.pending={"title":[],"speaker":"A","body":"B","choices":[{"text":"C","effects":{}}]}
	check(not sim.validate(bad),"Corrupt council title rejected")
	# Reading JSON must retain integer genealogy for Array.has and kinship checks.
	var restored=Sim.new();restored.restore(JSON.parse_string(JSON.stringify(initial)))
	check(restored.player().children.has(int(initial.heir)),"Child IDs normalize after loading")
	check(restored.person(int(initial.heir)).parents.has(int(initial.player)),"Parent IDs normalize after loading")
	# Unaffordable choices cannot grant authority, delete pending events, or spend part of a cost.
	sim.s.resources.food=0
	sim.s.pending={"title":"Prueba","speaker":"Consejo","body":"...","choices":[{"text":"Repartir","effects":{"food":-12,"legitimacy":8}},{"text":"Esperar","effects":{"legitimacy":-1}}]}
	var legitimacy=sim.s.legitimacy
	check(not sim.choice_error(0).is_empty(),"Missing resources explain why a choice is unavailable")
	sim.resolve_choice(0)
	check(sim.s.legitimacy==legitimacy and not sim.s.pending.is_empty() and sim.s.resources.food==0,"Unpaid choice has no effects")
	sim.resolve_choice(1)
	check(sim.s.pending.is_empty() and sim.s.legitimacy==legitimacy-1,"Affordable alternative resolves normally")
	sim.s.resources.wood=100;sim.s.resources.stone=100
	var site=Vector2(-1,-1)
	for y in range(15,32):
		for x in range(10,34):
			if sim.placement_error("tent",Vector2(x,y)).is_empty():site=Vector2(x,y);break
		if site.x>=0:break
	sim.build("tent",site)
	var id=int(sim.s.buildings.back().id);var count=sim.s.buildings.size();var refund=sim.construction_refund(id)
	var wood=sim.s.resources.wood
	sim.cancel_construction(id)
	check(sim.s.buildings.size()==count-1 and sim.s.resources.wood==wood+refund.wood,"Cancelled construction refunds only recoverable materials")
	wood=sim.s.resources.wood;sim.cancel_construction(id)
	check(sim.s.resources.wood==wood,"Cancelled construction cannot refund twice")
	# Needing new families is an actual condition, not an unconditional population generator.
	sim.restore(initial);sim.s.month=36;sim.s.resources.food=100
	for a in sim.s.agents:
		if a.id!=sim.s.player and a.house==sim.s.house:a.partner=1
	sim.player().partner=0
	var population=sim.s.agents.size()
	sim._consider_arrivals()
	check(sim.s.agents.size()==population+1 and sim.s.resources.food==92,"An isolated adult attracts a newcomer with housing and a real food cost")
	sim._consider_arrivals()
	check(sim.s.agents.size()==population+1,"Arrival cooldown prevents population farming")
	# A brave, wounded civilian should survive rather than charge through a nearby attacker.
	sim.restore(initial)
	var civilian=sim.s.agents[4]
	var enemy=sim.s.agents[17]
	civilian.x=20.5;civilian.y=24.5;civilian.health=15;civilian.energy=80;civilian.hunger=0;civilian.traits[0]=1.0
	enemy.x=21.5;enemy.y=24.5
	sim.relation(int(enemy.house)).status="war"
	sim._decide(civilian)
	check(civilian.task=="Huir","A wounded brave civilian chooses survival over combat")
	var destination=Vector2(civilian.target[0],civilian.target[1])
	check(destination.distance_to(Vector2(enemy.x,enemy.y))>Vector2(civilian.x,civilian.y).distance_to(Vector2(enemy.x,enemy.y)),"Refuge increases separation from the attacker")
	# Manual and automatic saves have independent rotation chains.
	var path="user://tests/alpha10_%d.json" % Time.get_ticks_usec()
	var auto=path.trim_suffix(".json")+"_auto.json"
	sim.restore(initial)
	check(Save.save_state(sim,path),"Write manual save")
	sim.s.month=3
	check(Save.save_state(sim,auto),"Write independent automatic save")
	check(int(Save._read_json(path).month)==0 and int(Save._read_json(auto).month)==3,"Autosave leaves the manual checkpoint unchanged")
	check(Save.summary(sim,path).clan=="Encina" and Save.summary(sim,auto).month==3,"Save browser reads validated clan and date metadata")
	var legacy=initial.duplicate(true);legacy.erase("onboarding_seen");legacy.erase("saved_at")
	check(restored.restore(legacy),"Alpha 0.9 data still loads")
	for base in [path,auto]:
		for suffix in ["",".tmp",".bak",".bak2",".bak.tmp",".bak2.tmp"]:
			if FileAccess.file_exists(base+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(base+suffix))
	print("TERRANTI_ALPHA10_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
