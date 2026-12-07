extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Planet=preload("res://scripts/planet.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Settlement=preload("res://scripts/foreign_settlement.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func copy(value):return JSON.parse_string(JSON.stringify(value))
func fresh():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173);return sim
func run():
	var sim=fresh();var host=sim.s.planet.regions.PRT.clans[0]
	check(Planet.census(sim,"PRT",0).is_empty() and not host.has("settlement"),"Unknown foreign settlements remain unmaterialized")
	check(Planet.census(sim,sim.s.planet.origin,0).is_empty() and Planet.census(sim,"ATA",0).is_empty(),"Home and Antarctica cannot create duplicate foreign residents")
	sim.s.planet.regions.PRT.known=true
	var rng_before=sim.rng.state;var local_count=sim.s.agents.size();var food=host.food;var stock=sim.s.resources.duplicate(true)
	var census=Planet.census(sim,"PRT",0);var first=census.duplicate(true)
	check(census.people.size()==int(host.population) and census.people.size()>0,"Census uses the existing strategic population")
	check(sim.rng.state==rng_before and sim.s.agents.size()==local_count and host.food==food and sim.s.resources==stock,"Inspecting a settlement consumes no resources, population or local RNG")
	check(Planet.census(sim,"PRT",0)==first,"Reopening preserves identities and names")
	check(not sim.s.planet.regions.PRT.clans[1].has("settlement"),"Other clans stay summarized")
	var other=fresh();other.s.planet.regions.PRT.known=true
	check(Planet.census(other,"PRT",0)==first,"Same history generates the same initial identity records")
	var restored=Sim.new();var ok=restored.restore(copy(sim.s))
	check(ok,"Save with census passes JSON validation and restore")
	if not ok:quit(1);return
	check(Planet.census(restored,"PRT",0)==first,"Save round-trip preserves all foreign resident data")
	var household={"next_id":5,"people":[[1,-30*360,"Ari"],[2,-8*360,"Lía"],[3,-4*360,"Milo"],[4,-24*360,"Nora"]]}
	Settlement.ensure_families(household,0)
	Settlement.ensure_partners(household,0)
	check(household.partners=={"1":4,"4":1} and Settlement.family(household,1).partner=="Nora","Eligible adults form a reciprocal persistent partnership")
	check(Settlement.valid(household,4,0),"Initial household has valid age-gapped family links")
	check(Settlement.family(household,2).parent=="Ari" and "Lía" in Settlement.family(household,1).children and Settlement.family(household,3).parent=="Nora","Parent and child profiles share the same relationship")
	var family_clan={"population":5,"settlement":household}
	Settlement.reconcile_population(family_clan,17,"fixture",0)
	check(household.parents.has("5") and Settlement.valid(household,5,0),"Newborn receives a living parent when eligible")
	var newborn=Settlement.family(household,5)
	check(household.second_parents.get("5",0)==1 and newborn.parent=="Nora" and newborn.second_parent=="Ari" and newborn.second_parent_present,"Newborn records both eligible established partners")
	check("Milo" in newborn.siblings and "Lía" in newborn.siblings and newborn.siblings.size()==2,"Sibling links include both parental lines without duplicates")
	check(Settlement.family(household,1).children.has(household.people.back()[2]),"Second parent sees the same newborn among their children")
	var second_corrupt=household.duplicate(true);second_corrupt.second_parents["5"]=second_corrupt.parents["5"]
	check(not Settlement.valid(second_corrupt,5,0),"Duplicate parent identity rejected")
	second_corrupt=household.duplicate(true);second_corrupt.second_parents["5"]=999
	check(not Settlement.valid(second_corrupt,5,0),"Unknown second parent rejected")
	second_corrupt=household.duplicate(true);second_corrupt.parents.erase("5")
	check(not Settlement.valid(second_corrupt,5,0),"Secondary link without first parent rejected")
	var half_siblings={"next_id":5,"people":[[1,-50*360,"Ari"],[2,-51*360,"Nora"],[3,-24*360,"Lía"],[4,-20*360,"Milo"]],"parents":{"3":1,"4":2},"second_parents":{"4":1}}
	Settlement.ensure_partners(half_siblings,0)
	check(not half_siblings.partners.has("3") and not half_siblings.partners.has("4") and Settlement.valid(half_siblings,4,0),"Half siblings sharing a secondary parent cannot form a pair")
	var pairs=household.partners.duplicate(true)
	var links=household.parents.duplicate(true)
	Settlement.reconcile_population(family_clan,17,"fixture",0)
	check(household.parents==links and household.partners==pairs,"Reopening never reassigns family links")
	var broken_pair=household.duplicate(true);broken_pair.partners.erase("4")
	check(not Settlement.valid(broken_pair,5,0),"Non-reciprocal partnership rejected")
	broken_pair=household.duplicate(true);broken_pair.partners={"2":3,"3":2}
	check(not Settlement.valid(broken_pair,5,0),"Underage partnership rejected")
	var siblings={"next_id":4,"people":[[1,-50*360,"Ari"],[2,-24*360,"Lía"],[3,-20*360,"Milo"]],"parents":{"2":1,"3":1}}
	Settlement.ensure_partners(siblings,0)
	check(siblings.partners.is_empty(),"Known siblings cannot be paired")
	var later={"next_id":3,"people":[[1,-17*360,"Ari"],[2,-20*360,"Nora"]],"parents":{}}
	Settlement.ensure_partners(later,0)
	check(later.partners.is_empty(),"Children are not paired during initialization")
	Settlement.refresh_partners(later,360)
	check(later.partners=={"1":2,"2":1},"Adults can form a partnership after reaching adulthood")
	var corrupt=household.duplicate(true);corrupt.parents["2"]=2
	check(not Settlement.valid(corrupt,5,0),"Self-parent link rejected")
	corrupt=household.duplicate(true);corrupt.parents["2"]=9999
	check(not Settlement.valid(corrupt,5,0),"Missing parent rejected")
	corrupt=household.duplicate(true);corrupt.parents["1"]=2
	check(not Settlement.valid(corrupt,5,0),"Younger parent and ancestry cycle rejected")
	var departed_parent=household.people.pop_front()
	Settlement.prune_families(household,{1:departed_parent})
	var retained=Settlement.family(household,2)
	check(Settlement.valid(household,4,0) and retained.parent=="Ari" and not retained.parent_present,"Departed parent retains a compact known identity")
	check(household.partners.is_empty(),"Departure removes both sides of the partnership")
	var after_departure=Settlement.family(household,5)
	check(after_departure.second_parent=="Ari" and not after_departure.second_parent_present and after_departure.parent_present,"Departed secondary parent remains recorded independently")
	var old_links=household.duplicate(true);old_links.erase("second_parents")
	# Archive still referenced by Lía; old single-parent saves are valid.
	check(Settlement.valid(old_links,4,0),"Older single-parent records remain valid without inventing links")
	var historical=copy(household)
	Settlement.restore_types(historical,0)
	check(historical==household and Settlement.valid(historical,4,0),"Archived identities survive JSON round trip")
	var stale=household.duplicate(true);stale.parent_archive["999"]=[-30*360,"Unknown"]
	check(not Settlement.valid(stale,4,0),"Unknown archive identity rejected")
	stale=household.duplicate(true);stale.parent_archive["1"][0]=0
	check(not Settlement.valid(stale,4,0),"Archived parent must precede child's birth")
	stale=household.duplicate(true);stale.parent_archive["4"]=[-24*360,"Nora"]
	check(not Settlement.valid(stale,4,0),"Living identity cannot be archived")
	# Preserve common parentage after a departure; discard archives when
	# no living child references them, regardless of years played.
	var departed_siblings={"next_id":4,"people":[[2,-24*360,"Lía"],[3,-20*360,"Milo"]],"parents":{"2":1,"3":1}}
	Settlement.prune_families(departed_siblings,{1:[1,-50*360,"Ari"]})
	Settlement.ensure_partners(departed_siblings,0)
	check(Settlement.valid(departed_siblings,2,0) and departed_siblings.partners.is_empty() and Settlement.family(departed_siblings,2).siblings==["Milo"],"Recorded siblings remain known after parental departure")
	departed_siblings.people.clear();Settlement.prune_families(departed_siblings)
	check(not departed_siblings.has("parent_archive") and departed_siblings.parents.is_empty(),"No unreferenced archives accumulate")
	var old_census=copy(sim.s);old_census.planet.regions.PRT.clans[0].settlement.erase("parents");old_census.planet.regions.PRT.clans[0].settlement.erase("partners")
	var migrated=Sim.new()
	check(migrated.restore(old_census) and Planet.census(migrated,"PRT",0).parents==first.parents and Planet.census(migrated,"PRT",0).partners==first.partners,"Legacy census reconstructs deterministic links without changing population")
	var initial_ids=[]
	for person in census.people:initial_ids.append(int(person[0]))
	var next_id=int(census.next_id)
	host.population-=2;Settlement.reconcile_population(host,int(sim.s.seed),"PRT:0",0)
	check(census.people.size()==int(host.population) and census.next_id==next_id,"Population decrease removes identities without resetting the serial counter")
	host.population+=2;Settlement.reconcile_population(host,int(sim.s.seed),"PRT:0",0)
	var last=census.people.back()
	check(int(last[0])==next_id+1 and not int(last[0]) in initial_ids and Settlement.age(last,360)==1,"New identities cannot reuse removed IDs and age follows the game calendar")
	# Day tick reconciles already-materialized clans without generating unrelated ones.
	host.population+=3;sim.s.calendar.seconds=Clock.DAY_SECONDS;Planet.day_tick(sim)
	check(census.people.size()==int(host.population) and not sim.s.planet.regions.PRT.clans[1].has("settlement"),"Daily atlas population remains synchronized with the census")
	var invalid=copy(sim.s);var bad=invalid.planet.regions.PRT.clans[0].settlement
	bad.people[1][0]=bad.people[0][0]
	check(not sim.validate(invalid),"Duplicate identity in a census is rejected")
	invalid=copy(sim.s);invalid.planet.regions.PRT.clans[0].settlement.people.pop_back()
	check(not sim.validate(invalid),"Census count mismatch is rejected")
	invalid=copy(sim.s);invalid.planet.regions.PRT.clans[0].settlement.people[0][1]=1000
	check(not sim.validate(invalid),"Future birth day is rejected")
	var legacy=copy(sim.s);legacy.planet.regions.PRT.clans[0].erase("settlement")
	check(Sim.new().restore(legacy),"Older saves without census remain compatible")
	# A wall built at home must not relocate people on an exterior map.
	sim=fresh();var p=sim.player();var a=sim.s.agents[4]
	check(sim.Caravan.set_member(sim,int(a.id),true).begins_with("Se une"),"Companion joins for the wall regression")
	p.x=63.5;p.y=22.5;a.x=63;a.y=22.5
	check(sim.Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas"),"Travellers reach the outskirts")
	p.x=15.5;p.y=15.5;a.x=16.5;a.y=15.5
	sim.s.terrain[15*sim.W+16]=3
	var site={"id":sim.s.next_building,"kind":"wall","x":15,"y":15,"house":int(p.house),"progress":0.9}
	sim.s.buildings.append(site);sim.s.next_building+=1
	sim._advance_construction(site,0.2)
	check(p.x==15.5 and p.y==15.5 and a.x==16.5 and a.y==15.5,"Completing a home wall does not relocate travellers")
	print("TERRANTI_ALPHA23_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
