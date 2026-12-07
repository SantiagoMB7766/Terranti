extends SceneTree

const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0

func _initialize():call_deferred("run")

func check(condition: bool, title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)

func run():
	var sim=Sim.new()
	sim.create("Valle","Ari",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,70007)
	check(sim.guide_count()==0 and sim.validate(sim.s),"Fresh guide and valid state")
	var report=sim.settlement_report()
	check(report.residents==16 and report.capacity==24 and report.guards>0,"Initial settlement census")
	var hero=sim.player()
	sim.move_player(Vector2.RIGHT,0.2)
	check((int(sim.s.guide_flags) & Sim.GUIDE_WALK)!=0,"Actual walking advances guide")
	sim.talk(int(hero.id))
	check((int(sim.s.guide_flags) & Sim.GUIDE_TALK)==0,"Cannot complete conversation by talking to self")
	var resident=sim.person(int(hero.partner))
	resident.x=hero.x+0.5;resident.y=hero.y
	sim.talk(int(resident.id))
	check((int(sim.s.guide_flags) & Sim.GUIDE_TALK)!=0,"Real conversation advances guide")
	sim.citizen_work("food")
	check((int(sim.s.guide_flags) & Sim.GUIDE_WORK)!=0,"Successful gathering advances guide")
	var count=sim.guide_count()
	sim.citizen_work("food")
	check(sim.guide_count()==count,"Repeated work cannot add guide progress")
	sim.build("tent",Vector2(-1,-1))
	check((int(sim.s.guide_flags) & Sim.GUIDE_BUILD)==0,"Rejected construction does not advance guide")
	var built=false
	for y in range(16,31):
		for x in range(12,34):
			if sim.placement_error("tent",Vector2(x,y)).is_empty():
				sim.build("tent",Vector2(x,y));built=true;break
		if built:break
	check(built and sim.guide_count()==4,"Valid building completes guide")
	check(sim.settlement_report().works==1,"Construction queue counted")
	sim.s.tutorial=false
	var copy=Sim.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(sim.s))) and copy.guide_count()==4 and not copy.s.tutorial,"Guide survives JSON reload")
	var bad=sim.s.duplicate(true);bad.guide_flags=16
	check(not sim.validate(bad),"Reject invalid guide flags")
	bad=sim.s.duplicate(true);bad.erase("guide_flags")
	check(copy.restore(bad) and copy.guide_count()==0,"Older save without guide is compatible")
	print("TERRANTI_ALPHA07_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
