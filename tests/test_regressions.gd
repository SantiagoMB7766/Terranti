extends SceneTree

const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0

func _initialize():
	call_deferred("run")

func check(condition: bool, title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:
		failures+=1
		printerr("FAIL: "+title)

func run():
	var sim=Sim.new()
	var look={"skin":1,"hair":0,"style":0,"beard":0,"cloth":0,"gender":1,"eyes":1,"accessory":2}
	sim.create("Prueba","Eira",look,-3.7,40.4,1,4242)
	check(sim.validate(sim.s),"Fresh world validates")
	check(sim.player().look.gender==1,"Founder appearance")
	var resident={}
	for a in sim.s.agents:
		if a.house==sim.s.house and a.id!=sim.s.player and a.age>=18 and a.role!="Guardián" and not a.royal:
			resident=a;break
	if resident.is_empty():
		check(false,"Resident exists")
	else:
		var id=int(resident.id)
		var player=sim.player()
		resident.x=player.x+1;resident.y=player.y
		sim.talk(id)
		var first=sim.relationship(id)
		check(first>0,"Conversation increases trust")
		sim.talk(id)
		check(sim.relationship(id)==first,"Conversation cannot be farmed in same month")
		var former=resident.role
		sim.assign_job(id,"Cantero" if former!="Cantero" else "Leñador")
		check(resident.role!=former,"Civil job assignment")
		sim.ask_request(id)
		check(not sim.request_description(id).is_empty(),"Request is created")
		sim.s.resources.food=500;sim.s.resources.wood=500;sim.s.resources.stone=500
		var request=sim.s.requests[str(id)].duplicate()
		var before=float(sim.s.resources[request.resource])
		sim.fulfill_request(id)
		check(sim.request_description(id).is_empty() and sim.relationship(id)>first,"Fulfilling request changes trust and clears it")
		check(is_equal_approx(float(sim.s.resources[request.resource]),before-float(request.amount)),"Request debits resources once")
		sim.fulfill_request(id)
		check(is_equal_approx(float(sim.s.resources[request.resource]),before-float(request.amount)),"Duplicate fulfillment cannot debit twice")
		sim.s.month+=6
		sim.ask_request(id)
		var trust=sim.relationship(id)
		sim.s.month+=6;sim._expire_requests()
		check(sim.relationship(id)<trust and sim.request_description(id).is_empty(),"An expired promise lowers trust")
	var buildings=sim.s.buildings.size()
	var wood=float(sim.s.resources.wood)
	check(not sim.placement_error("tent",Vector2(20,23)).is_empty(),"Building preview rejects occupied cell")
	sim.build("tent",Vector2(20,23))
	check(sim.s.buildings.size()==buildings and sim.s.resources.wood==wood,"Invalid construction spends nothing")
	var initial=sim.s.milestones
	sim.s.objective=0
	sim.generate_building("tent",10,25,int(sim.s.house));sim.generate_building("tent",11,25,int(sim.s.house))
	sim._check_objective()
	check(sim.s.milestones==initial+1,"Settlement goal awards a milestone")
	sim.s.objective=0;sim._check_objective()
	check(sim.s.milestones==initial+1,"Same settlement goal cannot reward twice")
	# Recruit enough living adult soldiers for a campaign.
	for a in sim.s.agents:
		if sim.army_report().soldiers>=3:break
		if a.house==sim.s.house and a.age>=16 and a.id!=sim.s.player and a.role!="Guardián":sim.recruit(int(a.id))
	sim.train_army()
	var after_training=float(sim.s.resources.food)
	sim.train_army()
	check(sim.s.resources.food==after_training,"Training cooldown does not spend resources")
	sim.declare_war(2);sim.declare_war(3)
	check(sim.s.campaign_target==3,"Latest campaign selects its enemy")
	sim.war_command("Avanzar",2)
	check(sim.s.campaign_target==2,"Explicit campaign target")
	sim.peace(3)
	check(sim.s.campaign_target==2 and sim.relation(2).status=="war","Peace with one clan preserves another campaign")
	sim.war_command("Retirada")
	check(sim.s.campaign_target==0 and sim.army_report().field==0,"Withdrawal clears deployment")
	var copy=Sim.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(sim.s))),"State survives JSON roundtrip")
	check(copy.s.completed_objectives.has(0),"Objective history survives save")
	if not resident.is_empty():check(is_equal_approx(copy.relationship(int(resident.id)),sim.relationship(int(resident.id))),"Trust survives save")
	var bad=sim.s.duplicate(true);bad.buildings[0].x=-10
	check(not sim.validate(bad),"Out-of-map building rejected")
	bad=sim.s.duplicate(true);bad.requests={"1":{"resource":"invalid","amount":2,"deadline":10}}
	check(not sim.validate(bad),"Malformed resource request rejected")
	# The test has its own user://tests location; it does not access the player's slots.
	var path="user://tests/terranti_03_regression.json"
	check(Save.save_state(sim,path),"Write test save")
	sim.s.resources.wood+=1
	check(Save.save_state(sim,path),"Write backup")
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file!=null:
		file.store_string("invalid-json");file.close()
		check(Save.load_state(copy,path),"Recover valid backup from corrupt primary")
		check(Save.save_state(copy,path),"Save recovered game")
		var backup=Save._read_json(path+".bak")
		check(copy.validate(backup),"Corrupt primary did not replace valid backup")
	else:check(false,"Could not create corrupt save fixture")
	print("TERRANTI_REGRESSIONS_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
