extends SceneTree

const Sim = preload("res://scripts/simulation.gd")
const Geo = preload("res://scripts/geography.gd")
const Portrait = preload("res://scripts/portrait.gd")
const Save = preload("res://scripts/save_store.gd")
var failed=0
var checks=0

func _initialize():call_deferred("run")

func check(condition: bool, title: String):
	checks+=1
	if not condition:failed+=1;printerr("FAIL: "+title)
	else:print("PASS: "+title)

func run():
	var start=Time.get_ticks_msec()
	check(Geo.is_land(-3.7,40.4),"Madrid is on geographic land")
	check(Geo.is_land(31.2,29.9),"Nile start is on geographic land")
	check(Geo.is_land(112.4,34.6),"China start is on geographic land")
	check(not Geo.is_land(0,0),"Ocean cannot be selected as a home")
	var look={"skin":3,"hair":2,"style":3,"beard":2,"cloth":4}
	var sim=Sim.new();sim.create("Casa del Roble","Santi",look,-3.7,40.4,1,724187)
	check(sim.player().name=="Santi" and sim.s.clan=="Casa del Roble","Only founder and clan receive player names")
	check(sim.player().look==look,"Founder appearance is retained")
	var female_look={"skin":2,"hair":3,"style":1,"beard":0,"cloth":2,"gender":1,"eyes":1,"accessory":2}
	var female=Sim.new();female.create("Casa de la Costa","Eira",female_look,-3.7,40.4,1,990)
	check(int(female.player().look.get("gender",0))==1 and female.player().name=="Eira","Female founder creation retains gender and name")
	check(Portrait.texture(female.player().look,true)!=null,"Female and accessory pixel portrait can be generated")
	check(female.validate(female.s),"New appearance fields remain save-compatible")
	check(not sim.objective_description().is_empty(),"A new game gets a replayable settlement objective")
	check(Save.slot_path(1).ends_with("dynasty.json") and Save.slot_path(3).ends_with("dynasty_3.json"),"Multiple save slots retain legacy slot one")
	check(sim.s.agents.size()>=25 and sim.validate(sim.s),"A valid autonomous population is created")
	check(sim.s.region.name=="Iberia","Selected geographic origin is retained")
	var p=sim.player();var old=Vector2(p.x,p.y)
	sim.move_player(Vector2(1,0),0.3)
	check(Vector2(p.x,p.y).distance_to(old)>0.1,"Player walks in the local world")
	var route=sim.nav.get_id_path(Vector2i(20,23),Vector2i(53,33))
	check(not route.is_empty(),"Both riverbanks are reachable through the crossing")
	var initial_population=sim.s.agents.size()
	for i in range(2304):
		sim.advance_movement(0.25)
		if i%32==31:sim.month()
	check(sim.s.stats.decisions>300,"Inhabitants make individual decisions")
	var tasks={}
	for a in sim.s.agents:tasks[a.task]=true
	check(tasks.size()>=4,"Needs and occupations lead to different behavior")
	check(sim.validate(sim.s),"Simulation remains valid after six years")
	check(not sim.eligible_heirs().is_empty(),"A child grows into an eligible adult")
	var founder=int(sim.s.player);var target=sim.eligible_heirs()[0]
	var inherited_name=target.name;var inherited_look=target.look.duplicate(true)
	sim.s.resources.food=100
	var result=sim.abdicate()
	check(sim.s.player!=founder and sim.player().name==inherited_name,"Succession changes control to a generated heir")
	check(sim.player().look==inherited_look,"Heir identity is inherited without a creator")
	check(sim.s.stats.succession==1 and sim.s.chapter==2,"Dynastic history records the succession")
	check(sim.s.region.lon==-3.7 and sim.s.region.lat==40.4,"Succession preserves the geographic world")
	var path="user://tests/lineage.json"
	check(Save.save_state(sim,path),"Save is written and validated")
	sim.s.resources.wood+=5
	check(Save.save_state(sim,path),"A second save preserves a backup")
	var restored=Sim.new()
	check(Save.load_state(restored,path),"A saved dynasty can be restored")
	check(restored.s.player==sim.s.player and restored.player().name==sim.player().name,"Restore preserves player identity")
	var saved_month=int(restored.s.month)
	for i in range(416):
		restored.advance_movement(0.25)
		if i%32==31:restored.month()
	check(int(restored.s.month)==saved_month+13 and restored.validate(restored.s),"A loaded save keeps running through another year")
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string("broken");file.close()
	check(Save.load_state(restored,path),"Damaged primary save recovers its backup")
	var malformed=sim.s.duplicate(true);malformed.agents[0].x=-1
	check(not sim.validate(malformed),"Invalid positions are rejected")
	malformed=sim.s.duplicate(true);malformed.terrain.resize(2)
	check(not sim.validate(malformed),"Invalid geography is rejected")
	var war=Sim.new();war.create("Prueba","Ari",look,-3.7,40.4,1,42)
	war.s.resources.food=500
	for a in war.s.agents:
		if war.army_report().soldiers>=2:break
		if a.house==war.s.house and a.id!=war.s.player and a.age>=16 and a.role!="Guardián":war.recruit(int(a.id))
	war.declare_war(2)
	check(war.relation(2).status=="war","War changes diplomatic state")
	var opponent={}
	for a in war.s.agents:
		if a.house==2 and a.role=="Guardián":opponent=a;break
	var hero=war.player();opponent.x=hero.x+1;opponent.y=hero.y
	war.attack()
	check(opponent.health<100,"Player combat damages a real opposing agent")
	war.peace(2)
	check(war.relation(2).status=="peace","Peace ends the war")
	war.s.resources.food=500
	war.trade(2)
	check(war.relation(2).status=="trade","Trade agreements can be signed")
	var recruitable={}
	for a in war.s.agents:
		if a.house==war.s.house and a.role!="Guardián" and a.age>=18 and a.id!=war.s.player:
			recruitable=a;break
	if not recruitable.is_empty():
		var former_role=recruitable.role
		war.recruit(int(recruitable.id))
		check(recruitable.role=="Guardián" and recruitable.former_role==former_role,"Recruitment converts a worker into an individual soldier")
		war.generate_building("barracks",25,28,int(war.s.house))
		var skill_before=float(recruitable.skills[2]);var gear_before=int(recruitable.equipment)
		war.train_army()
		check(recruitable.skills[2]>skill_before and int(recruitable.equipment)>=gear_before,"Training improves permanent individual military experience")
		war.war_command("Defender")
		check(war.s.war_order=="Defender" and int(recruitable.raid)==0,"Defensive orders recall active soldiers")
		war.dismiss(int(recruitable.id))
		check(recruitable.role==former_role,"Demobilized soldiers return to their original occupations")
	check(war.set_tax(2).begins_with("Nueva política"),"Rulers can enact an demanding economic policy")
	war._create_dilemma();war.resolve_choice(0)
	check(war.s.pending.is_empty() and war.s.events[0].kind=="decision","Dilemmas apply consequences and enter history")
	var before=war.s.buildings.size()
	war.s.resources.wood=500;war.s.resources.stone=500
	war.s.era=2
	war.build("farm",Vector2(13,23))
	check(war.s.buildings.size()==before+1,"Building orders create actual construction sites")
	check(Portrait.texture(look,true)!=null,"Procedural pixel portrait is generated")
	var family=Sim.new();family.create("Continuidad","Fundador",look,-3.7,40.4,1,9917)
	for i in range(2304):
		family.advance_movement(0.25)
		if i%32==31:family.month()
	family.abdicate()
	var second_ruler=int(family.s.player)
	# Continuity requires enough housing for the growing population.
	for x in [8,10,12]:family.generate_building("tent",x,30,int(family.s.house))
	for i in range(11520):
		family.advance_movement(0.25)
		if i%32==31:family.month()
		if family.s.month%24==0:family.s.resources.food=maxf(150,family.s.resources.food)
	var third_generation=false
	for child in family.s.agents:
		if child.parents.has(second_ruler) and child.generation>=3:third_generation=true
	check(third_generation,"A successor forms a household and produces a third generation")
	check(family.validate(family.s),"The world remains valid after thirty-six years")
	var old_house=int(family.s.house)
	var old_player_id=int(family.s.player)
	family.s.legitimacy=0
	var challenger={}
	for a in family.s.agents:
		if a.house==old_house and not a.royal and a.age>20:challenger=a;break
	if not challenger.is_empty():challenger.traits[0]=0.99
	family.month()
	check(not challenger.is_empty() and family.s.house!=old_house,"Low legitimacy can transfer rule to another generated family")
	check(family.s.player==old_player_id and family.s.get("exiled",false) and not family.can_govern(),"Deposed players stay in control of their original citizen")
	check(family.validate(family.s),"A change of family retains a valid playable world")
	if family.s.get("exiled",false):
		var civilian={}
		for a in family.s.agents:
			if a.age>=16 and a.id!=old_player_id and a.id!=family.s.ruler and a.house==family.s.house:
				civilian=a;break
		if not civilian.is_empty():
			civilian.x=family.player().x+1;civilian.y=family.player().y
			var supports_before=float(family.s.support)
			family.gather_support(int(civilian.id))
			check(float(family.s.support)>supports_before,"The deposed ruler can convince citizens")
		family.s.support=75
		var center=family.home(int(family.s.house))
		family.player().x=center.x;family.player().y=center.y
		family.restore_throne()
		check(family.can_govern() and family.s.player==old_player_id,"The old ruler can recover their throne")
		check(family.validate(family.s),"Recovery of the throne preserves a valid world")
	# A coup must remain playable even when its original citizen or the usurper dies.
	var exile=Sim.new();exile.create("Casa de Haya","Nael",look,-3.7,40.4,1,4242)
	var ambitious={}
	for resident in exile.s.agents:
		if resident.house==exile.s.house and resident.id!=exile.s.player and not resident.royal and resident.age>20:ambitious=resident;break
	if not ambitious.is_empty():ambitious.traits[0]=0.99
	exile.s.legitimacy=0;exile.month()
	check(exile.s.exiled,"Forced coup permits citizen mode")
	if exile.s.exiled:
		var old_citizen=int(exile.s.player)
		var usurper=int(exile.s.ruler)
		exile.player().health=0;exile._cleanup()
		check(exile.s.exiled and int(exile.s.player)!=old_citizen and exile.validate(exile.s),"Death in exile continues through a citizen heir")
		var incumbent=exile.person(usurper)
		if not incumbent.is_empty():
			incumbent.health=0;exile._cleanup()
			check(int(exile.s.ruler)!=usurper and exile.validate(exile.s),"Death of a usurper appoints a new ruler")
	var protected=war.player()
	war.generate_building("watchtower",int(protected.x),int(protected.y),int(protected.house))
	check(war._defense_factor(protected)<1,"A finished watchtower reduces nearby combat damage")
	var report={"passed":failed==0,"checks":checks,"failed":failed,"elapsed_ms":Time.get_ticks_msec()-start,"months_simulated":sim.s.month,"long_world_months":family.s.month,"third_generation":third_generation,"people":sim.s.agents.size(),"initial_people":initial_population}
	var report_file=FileAccess.open("res://build/test-results.json",FileAccess.WRITE)
	if report_file:report_file.store_string(JSON.stringify(report,"  "));report_file.close()
	print(JSON.stringify(report))
	quit(1 if failed else 0)
