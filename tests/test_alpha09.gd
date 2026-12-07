extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Brain=preload("res://scripts/clan_mind.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(condition: bool,title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)
func run():
	var sim=Sim.new()
	sim.create("Valle","Ari",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,90909)
	var rel=sim.relation(2)
	var stock=sim._rival_stock(2)
	check(Brain.valid(rel.strategy) and sim.validate(sim.s),"New council state validates")
	var report={"food":100.0,"population":6,"guards":3,"power":30.0,"opponent":8.0,"bold":0.8}
	rel.opinion=-70;rel.grievance=50
	check(Brain.decide(report,rel,24,1).intent=="raid","Hostility plus resources creates offensive intent")
	check(Brain.decide(report,rel,24,0).intent!="raid","Peaceful difficulty prevents spontaneous wars")
	rel.strategy.truce_until=36
	check(Brain.decide(report,rel,24,1).intent!="raid","Truce constrains AI")
	rel.strategy.truce_until=0
	report.food=1.0
	check(Brain.decide(report,rel,24,1).intent=="recover","Food scarcity prevents offensive")
	# Check actual diplomatic resource transfers and cooldown.
	var own=float(sim.s.resources.food);var their=float(stock.food)
	sim.diplomatic_gift(2)
	check(sim.s.resources.food==own-10 and stock.food==their+10 and rel.grievance==38,"Gift transfers resources and repairs grievance")
	sim.diplomatic_gift(2)
	check(sim.s.resources.food==own-10,"Gift cooldown prevents repeated bonuses")
	# Make an unambiguous military imbalance, then execute the real council action.
	for a in sim.s.agents:
		if a.house==sim.s.house and a.role=="Guardián":a.role="Recolector"
		if a.house==2 and a.role=="Guardián":a.skills[2]=10.0;a.morale=100.0;a.health=100.0
	sim.s.month=24;stock.food=100;rel.opinion=-70;rel.grievance=60
	sim._update_clan_councils()
	check(rel.status=="war" and sim.incoming_raiders()>=2,"Rival starts and mobilizes a real offensive")
	check(stock.food<100,"Mobilization consumes rival supplies")
	stock.food=0
	sim._update_clan_councils()
	check(rel.strategy.peace_offer and sim.incoming_raiders()==0,"Hungry attackers retreat and offer peace")
	own=float(sim.s.resources.food)
	sim.peace(2)
	check(rel.status=="peace" and rel.strategy.truce_until==36 and sim.s.resources.food==own,"Accepting an offered truce is free")
	sim.s.families[1].era=2
	check(sim._rival_build_priority(2,6,{"food":100,"wood":100,"stone":100})=="farm","Council prioritizes food infrastructure")
	# Compare the per-house partition to independent population scans.
	var grouped=sim._living_residents_by_house()
	var groups_match=true
	for family in sim.s.families:
		var expected=[]
		for resident in sim.s.agents:
			if int(resident.house)==int(family.id) and resident.health>0:expected.append(resident)
		groups_match=groups_match and grouped.get(int(family.id),[])==expected
	check(groups_match,"Clan partitions preserve every living resident and original order")
	var deceased=sim.s.agents.back();var previous_health=deceased.health
	deceased.health=0
	check(not sim._living_residents_by_house().get(int(deceased.house),[]).has(deceased),"Clan partition excludes dead residents")
	deceased.health=previous_health
	var structures=sim._completed_building_counts(2)
	var catalog_match=true
	for kind in sim.building_costs():
		catalog_match=catalog_match and int(structures.get(kind,0))==sim._built_count(kind,2)
	check(catalog_match,"Single-pass completed building counts match individual queries")
	var farms_before=sim._built_count("farm",2)
	sim.generate_building("farm",12,20,2);sim.s.buildings.back().progress=0.25
	check(int(sim._completed_building_counts(2).get("farm",0))==farms_before,"Unfinished buildings do not count as completed infrastructure")
	sim.s.buildings.pop_back()
	# At a non-construction/non-birth month, rival harvest is unchanged.
	sim.s.month=25
	var expected_harvest={}
	for relation in sim.s.relations:
		var house=int(relation.house);var workforce=0
		for resident in sim.s.agents:
			if resident.house==house and resident.health>0 and resident.age>=16 and resident.role not in ["Guardián","Gobernante"] and not sim.Planet.away(sim,int(resident.id)):workforce+=1
		expected_harvest[house]=float(sim._rival_stock(house).food)+float(workforce)*0.7*float(sim.s.region.fertility)
	var local_food=float(sim.s.resources.food)
	sim._rival_month()
	var harvest_matches=true
	for house in expected_harvest:
		harvest_matches=harvest_matches and is_equal_approx(float(sim._rival_stock(house).food),float(expected_harvest[house]))
	check(harvest_matches and sim.s.resources.food==local_food,"Grouped monthly economy preserves rival harvest and local reserves")

	var copy=Sim.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(sim.s))) and copy.relation(2).strategy.truce_until==36,"Strategic memory persists across JSON save")
	var old=sim.s.duplicate(true)
	for relation in old.relations:relation.erase("strategy")
	check(copy.restore(old) and Brain.valid(copy.relation(2).strategy),"Older saves migrate strategic AI")
	var corrupt=sim.s.duplicate(true);corrupt.relations[0].strategy.intent="invalid"
	check(not sim.validate(corrupt),"Invalid strategy rejected")
	print("TERRANTI_ALPHA09_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
