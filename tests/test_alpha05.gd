extends SceneTree

const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0

func _initialize():call_deferred("run")

func check(condition: bool,title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)

func run():
	var sim=Sim.new()
	sim.create("Robles","Ari",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,50005)
	check(sim.validate(sim.s),"Fresh state validates")
	var hero=sim.player()
	var all_safe=true
	for a in sim.s.agents:
		if not sim.walkable(Vector2(a.x,a.y)):all_safe=false
	check(all_safe,"Initial residents spawn on walkable terrain")
	var start_food=float(sim.s.resources.food)
	var start_energy=float(hero.energy)
	sim.citizen_work("food")
	check(sim.s.resources.food>start_food and hero.energy<start_energy,"Player produces food at a cost")
	var earned=float(sim.s.resources.food)
	sim.citizen_work("food")
	check(sim.s.resources.food==earned,"Manual work cannot be repeated in same month")
	check(not sim._go(hero,Vector2(-3,-3)),"Out-of-map destination is rejected")
	var resident={}
	for a in sim.s.agents:
		if a.house==sim.s.house and not a.royal and a.age>=18:resident=a;break
	check(not resident.is_empty(),"Adult resident exists")
	if not resident.is_empty():
		for y in range(Sim.H):
			for x in range(Sim.W):sim.nav.set_point_solid(Vector2i(x,y),true)
		resident.task="Cortar madera";resident.path=[];resident.pi=0
		sim._decide(resident)
		check(resident.task=="Observar" and resident.path.is_empty(),"Unreachable tasks are cancelled")
		sim._rebuild_nav()
	if not resident.is_empty():
		resident.x=hero.x+1;resident.y=hero.y
		var old_bond=sim.social_bond(int(hero.id),int(resident.id))
		sim.talk(int(resident.id))
		check(sim.social_bond(int(hero.id),int(resident.id))>old_bond,"Conversation contributes to social network")
		check(sim.social_bond(int(hero.id),int(resident.id))==sim.social_bond(int(resident.id),int(hero.id)),"Affinity is reciprocal")
		check(sim.propose_household(int(resident.id)).begins_with("Alguno"),"A partnered person cannot form a second household")
		var partner=sim.person(int(hero.partner));partner.partner=0;hero.partner=0
		resident.partner=0;resident.age=30
		sim.s.social["%d:%d" % [int(hero.id),int(resident.id)]]=40.0
		check(sim.propose_household(int(resident.id)).begins_with("Formas") and resident.partner==hero.id and hero.partner==resident.id,"Trusted adults can form a household")
		check(sim._close_kin(hero,sim.person(int(hero.children[0]))),"Parent and child are close kin")
		var copy=Sim.new()
		check(copy.restore(JSON.parse_string(JSON.stringify(sim.s))),"New social data survives serialization")
		check(is_equal_approx(copy.social_bond(int(hero.id),int(resident.id)),sim.social_bond(int(hero.id),int(resident.id))),"Affinity survives reload")
		var bad=sim.s.duplicate(true);bad.bonds={"1:2":"bad"}
		check(not sim.validate(bad),"Invalid bond value is rejected")
		bad=sim.s.duplicate(true);bad.agents[0].path=[["bad",1]]
		check(not sim.validate(bad),"Invalid route coordinates are rejected")
		bad=sim.s.duplicate(true);bad.next_id=1
		check(not sim.validate(bad),"Reused next agent ID is rejected")
	# Independent neighbor birth, with deterministic repeated chances until the first birth.
	var pair=[]
	for a in sim.s.agents:
		if a.house==2 and a.age>=19:pair.append(a)
	if pair.size()>=2:
		pair[0].partner=pair[1].id;pair[1].partner=pair[0].id;pair[0].age=25;pair[1].age=26
		var stock=sim._rival_stock(2);stock.food=100
		var own_food=float(sim.s.resources.food)
		var population=sim.s.agents.size()
		for i in range(30):
			sim._rival_birth(2,6,stock)
			if sim.s.agents.size()>population:break
		check(sim.s.agents.size()==population+1 and stock.food==94 and sim.s.resources.food==own_food,"Rival birth uses rival food only")
	else:check(false,"Two rival adults exist")
	# Staged backup recovery, isolated from actual player slots.
	var path="user://tests/alpha05_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	var restored=Sim.new()
	check(Save.save_state(sim,path+".bak2.tmp"),"Create staged backup fixture")
	check(Save.exists_path(path) and Save.load_state(restored,path),"Recover staged second backup")
	check(Save.save_state(restored,path) and Save._valid_file(restored,path+".bak2"),"Protect sole staged backup before saving")
	for suffix in ["",".tmp",".bak",".bak2",".bak.tmp",".bak2.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("TERRANTI_ALPHA05_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
