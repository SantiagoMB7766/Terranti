extends SceneTree

const Sim = preload("res://scripts/simulation.gd")
const Save = preload("res://scripts/save_store.gd")
var checks=0
var failures=0

func _initialize():call_deferred("run")

func check(condition: bool, title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)

func run():
	var sim=Sim.new()
	var look={"skin":1,"hair":0,"style":0,"beard":0,"cloth":0,"gender":0}
	sim.create("Casa de Prueba","Aren",look,-3.7,40.4,1,40004)
	check(sim.validate(sim.s),"Initial state is valid")
	var hero=sim.player()
	var stock=sim._rival_stock(2)
	var rival={}
	var citizen={}
	for a in sim.s.agents:
		if a.house==2 and rival.is_empty():rival=a
		if a.house==sim.s.house and a.id!=hero.id and a.age>=16 and citizen.is_empty():citizen=a
	check(not rival.is_empty() and not citizen.is_empty(),"Independent residents exist")
	if not rival.is_empty():
		var food=float(stock.food)
		var own=float(sim.s.resources.food)
		rival.task="Entregar";rival.carry.food=4
		sim._work(rival,0.1)
		check(is_equal_approx(stock.food,food+4) and sim.s.resources.food==own,"Rival production belongs to rival stock")
	if not citizen.is_empty():
		citizen.x=hero.x+1;citizen.y=hero.y
		var trust=sim.relationship(int(citizen.id))
		var food=float(sim.s.resources.food)
		sim.share_meal(int(citizen.id));sim.share_meal(int(citizen.id))
		check(is_equal_approx(sim.s.resources.food,food-3) and sim.relationship(int(citizen.id))==trust+7,"Meal has a cost, social effect and cooldown")
		hero.energy=30
		sim.rest_player();var rested=float(hero.energy);sim.rest_player()
		check(rested==65 and hero.energy==rested,"Rest is limited to once per month")
	var initial=sim.s.economy.previous.duplicate(true)
	sim.s.resources.wood+=12
	sim._record_economy()
	check(is_equal_approx(sim.s.economy.history[0].delta.wood,sim.s.resources.wood-initial.wood),"Ledger records net stock change")
	for i in range(30):sim._record_economy()
	check(sim.s.economy.history.size()==24,"Ledger history is bounded")
	sim.s.era=2;sim.generate_building("farm",13,23,int(sim.s.house))
	# Force an oversupplied profession; the council must never turn a guardian into a civilian.
	var civilians=[]
	for a in sim.s.agents:
		if a.house==sim.s.house and a.age>=16 and a.id!=hero.id and a.role!="Guardián":a.role="Leñador";civilians.append(a)
	sim.s.resources.food=10
	sim.toggle_auto_jobs();sim._auto_jobs()
	var farmers=0
	for a in civilians:
		if a.role=="Agricultor":farmers+=1
	check(farmers==1,"Council can resolve a food shortage by changing one profession")
	sim._auto_jobs()
	var farmers_after=0
	for a in civilians:
		if a.role=="Agricultor":farmers_after+=1
	check(farmers_after==farmers,"Automatic job assignment has a cooldown")
	# Siege cannot complete on the first tick; retreat clears it.
	sim.s.resources.food=500;sim.s.resources.wood=500
	for a in civilians:
		if sim.army_report().soldiers>=2:break
		sim.recruit(int(a.id))
	sim.declare_war(2)
	var camp=sim.home(2)
	for a in sim.s.agents:
		if a.house==2 and a.role=="Guardián":a.morale=0
		if a.house==sim.s.house and a.role=="Guardián":a.x=camp.x;a.y=camp.y;a.morale=95
	sim._update_sieges(0.7)
	check(sim.relation(2).get("siege",0)>0 and sim.relation(2).status=="war","Occupation progresses without instant conquest")
	sim.war_command("Retirada")
	check(sim.relation(2).get("siege",0)==0,"Retreat clears occupation")
	sim.war_command("Avanzar",2)
	for i in range(250):sim._update_sieges(0.7)
	check(sim.relation(2).status=="vassal","Sustained occupation completes conquest")
	var copy=Sim.new()
	var legacy=sim.s.duplicate(true);legacy.erase("economy");legacy.erase("rival_stocks")
	check(copy.restore(JSON.parse_string(JSON.stringify(legacy))),"Legacy save migrates")
	check(copy.s.has("economy") and copy.s.has("rival_stocks"),"Migration initializes new systems")
	var broken=sim.s.duplicate(true);broken.economy.history=[{"month":0,"delta":{},"stock":{}}]
	check(not sim.validate(broken),"Malformed nested ledger rejected")
	broken=sim.s.duplicate(true);broken.agents[0].skills[0]="invalid"
	check(not sim.validate(broken),"Malformed skill rejected")
	# Test paths are separate from the player's slots and unique per test run.
	var path="user://tests/alpha04_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	sim.s.month_progress=7.5
	check(Save.save_state(sim,path),"Write primary")
	sim.s.resources.wood+=1;check(Save.save_state(sim,path),"Write first backup")
	sim.s.resources.wood+=1;check(Save.save_state(sim,path),"Rotate second backup")
	check(Save._valid_file(sim,path+".bak2"),"Second backup is valid")
	for suffix in ["",".bak"]:
		var file=FileAccess.open(path+suffix,FileAccess.WRITE)
		if file!=null:file.store_string("broken");file.close()
	check(Save.load_state(copy,path),"Recover second backup when newer saves are corrupt")
	check(is_equal_approx(float(copy.s.month_progress),7.5),"Fractional month is restored")
	var temp_path=path+"_interrupted"
	check(Save.save_state(sim,temp_path+".tmp"),"Create a temporary-only save fixture")
	check(Save.exists_path(temp_path) and Save.load_state(copy,temp_path),"Discover and restore temporary-only save")
	check(Save.save_state(copy,temp_path) and Save._valid_file(copy,temp_path+".bak2"),"Preserve sole recoverable save before rewriting")
	for name in [path,temp_path]:
		for suffix in ["",".tmp",".bak",".bak2",".bak.tmp",".bak2.tmp"]:
			if FileAccess.file_exists(name+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(name+suffix))
	print("TERRANTI_ALPHA04_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
