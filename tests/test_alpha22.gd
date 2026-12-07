extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125);return sim
func run():
	var sim=fresh();var p=sim.player();var a=sim.s.agents[4];var id=int(a.id)
	a.role="Guardián";a.age=25;a.health=100;a.raid=0
	check(sim.Caravan.set_member(sim,id,true).begins_with("Se une"),"A guard can join the travelling party")
	var guards=int(sim.army_report().soldiers)
	p.x=63.5;p.y=22.5;a.x=63;a.y=22.5
	check(sim.Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas"),"Party crosses into the outskirts")
	check(int(sim.army_report().soldiers)==guards-1,"Absent guard cannot count toward local army strength")
	sim._begin_war(2,true);sim.war_command("Avanzar",2)
	check(a.raid==0,"Mobilization does not assign an absent guard to a second front")
	var skill=a.skills[2];sim.train_army()
	check(a.skills[2]==skill,"Training does not improve absent soldiers")
	var tiles=sim.Districts.terrain(sim);tiles.fill(0)
	p.x=12.5;p.y=12.5;a.x=3.5;a.y=3.5;a.path=[];a.pi=0;a.next_think=0
	sim.district_nav_key=""
	sim.Caravan.tick(sim,0.1)
	var deadline=a.next_think;var path=a.path.duplicate(true)
	check(not path.is_empty(),"Exterior follower builds a valid route")
	sim.movement_time+=0.1;p.x+=1
	sim.Caravan.tick(sim,0.1)
	check(a.next_think==deadline and a.path==path,"Follower reuses route between planning intervals")
	# Entire vertical barrier divides the region. There must be no direct fallback across it.
	for y in range(sim.H):tiles[y*sim.W+8]=2
	sim.district_nav_key="";a.x=3.5;a.y=3.5;a.path=[];a.pi=0;a.next_think=0
	sim.Caravan.tick(sim,0.1)
	check(a.path.is_empty() and a.x==3.5 and a.y==3.5,"Disconnected follower waits rather than walking toward an unreachable target")
	# A square can be water at home but land in the current district.
	a.x=5.5;a.y=5.5;sim.s.terrain[5*sim.W+5]=3
	var loaded=Sim.new();var restored=loaded.restore(JSON.parse_string(JSON.stringify(sim.s)))
	check(restored,"Travel party remains a valid save")
	var companion=loaded.person(id) if restored else {}
	check(not companion.is_empty() and companion.x==5.5 and companion.y==5.5,"Restoring an exterior companion uses exterior terrain, not home terrain")
	# No social encounters with residents at overlapping local coordinates.
	sim=fresh();p=sim.player();a=sim.s.agents[4];id=int(a.id)
	check(sim.Caravan.set_member(sim,id,true).begins_with("Se une"),"Civilian joins party")
	p.x=63.5;p.y=22.5;a.x=63;a.y=22.5;sim.Districts.cross(sim,Vector2i(1,0))
	for resident in sim.s.agents:
		if not sim.Planet.away(sim,int(resident.id)):resident.x=20.5;resident.y=20.5
	p.x=20.5;p.y=20.5;a.x=20.5;a.y=20.5
	var before=sim.s.bonds.duplicate(true);sim._social_month()
	var unchanged=true
	for resident in sim.s.agents:
		if sim.Planet.away(sim,int(resident.id)):continue
		for traveller in [int(p.id),id]:
			var key=sim._bond_key(traveller,int(resident.id))
			if sim.s.bonds.get(key,0)!=before.get(key,0):unchanged=false
	check(unchanged,"Monthly local encounters never connect distant travellers to residents")
	check(sim.step_people.is_empty() and sim.spatial.is_empty() and not sim.spatial_active,"Monthly encounters release transient indexes")
	var cadence=fresh()
	for i in range(7):cadence.advance_movement(0.1)
	check(is_zero_approx(cadence.combat_clock),"Seven fixed steps reach the combat pulse without an extra frame")
	for i in range(3):cadence.advance_movement(0.25)
	check(absf(cadence.combat_clock-0.05)<0.0000001,"Combat retains the elapsed fraction after a pulse")
	for i in range(20):cadence.advance_movement(0.1)
	check(absf(cadence.combat_clock-0.65)<0.0000001,"Combat cadence preserves time over repeated intervals")
	var snapshot=cadence.s.duplicate(true);var before_clock=cadence.combat_clock
	cadence.advance_movement(NAN);cadence.advance_movement(INF);cadence.advance_movement(-1.0);cadence.advance_movement(0.0)
	check(cadence.s==snapshot and cadence.combat_clock==before_clock,"Invalid movement intervals leave the simulation unchanged")
	sim._index_spatial();sim.spatial_active=true
	var same=true
	for resident in sim.s.agents:
		if not is_same(sim.person(int(resident.id)),resident):same=false
	check(same and sim.step_people.size()==sim.s.agents.size(),"Step index preserves all identities including travellers")
	check(sim.person(999999999).is_empty(),"Unknown identity returns empty in indexed mode")
	sim.spatial_active=false;sim.step_people.clear()
	check(sim.person(id)==a and Sim.new().person(1).is_empty(),"Outside steps, direct lookup and empty simulation remain safe")
	sim.advance_movement(0.1)
	check(sim.step_people.is_empty() and sim.spatial.is_empty() and not sim.spatial_active,"Transient identity and spatial indexes are released after each movement step")
	# Lookup-only microbenchmark. Index construction and the rest of the
	# simulation are intentionally excluded; no timing threshold in CI.
	var ids=[]
	for resident in sim.s.agents:ids.append(int(resident.id))
	ids.append(999999999)
	var iterations=400
	var direct_total=0;var indexed_total=0
	var start=Time.get_ticks_usec()
	for i in range(iterations):
		for key in ids:direct_total+=int(sim.person(key).get("id",0))
	var direct_us=Time.get_ticks_usec()-start
	start=Time.get_ticks_usec()
	sim._index_spatial()
	var build_us=Time.get_ticks_usec()-start
	sim.spatial_active=true;start=Time.get_ticks_usec()
	for i in range(iterations):
		for key in ids:indexed_total+=int(sim.person(key).get("id",0))
	var indexed_us=Time.get_ticks_usec()-start
	sim.spatial_active=false;sim.step_people.clear()
	check(direct_total==indexed_total,"Both lookup implementations produce the same checksum")
	print("PERSON_LOOKUP_BENCHMARK "+JSON.stringify({"queries":iterations*ids.size(),"population":ids.size()-1,"direct_us":direct_us,"indexed_us":indexed_us,"spatial_and_index_build_us":build_us}))
	print("TERRANTI_ALPHA22_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
