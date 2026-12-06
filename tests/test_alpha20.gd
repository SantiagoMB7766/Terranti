extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Planet=preload("res://scripts/planet.gd")
const Clock=preload("res://scripts/game_clock.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173);return sim
func copy(value):return JSON.parse_string(JSON.stringify(value))
func run():
	var sim=fresh();var before=Planet.duration(sim,"PRT")
	check(before>Clock.DAY_SECONDS and Planet.route(sim,"PRT").path==["ESP","PRT"],"Routes originate at home and charge both legs")
	sim.s.planet.regions.PRT.known=true
	check(is_equal_approx(Planet.duration(sim,"PRT"),before),"Discovering the destination does not shorten subsequent journeys to zero")
	check(Planet.route(sim,"DEU").is_empty(),"Unknown intermediate regions cannot be used")
	sim.s.planet.regions.FRA.known=true
	check(Planet.route(sim,"BRA").is_empty(),"Overseas French borders do not create an intercontinental land route")
	var route=Planet.route(sim,"DEU")
	check(route.get("path",[])==["ESP","FRA","DEU"],"Known intermediate regions open a continuous route")
	check(float(route.get("km",0))>Planet.km(Planet.country("FRA"),Planet.country("DEU")),"Intermediate legs count toward total distance")
	sim=fresh();var dispatch=Planet.dispatch(sim,"PRT")
	check(dispatch.begins_with("La expedición parte"),"Explorer starts with round-trip costs")
	var food=float(sim.s.resources.food);var wood=float(sim.s.resources.wood)
	Planet.dispatch(sim,"PRT")
	check(sim.s.planet.missions.size()==1 and sim.s.resources.food==food and sim.s.resources.wood==wood,"Duplicate exploration does not consume stock")
	if not sim.s.planet.missions.is_empty():Planet.tick(sim,float(sim.s.planet.missions[0].remaining)+1)
	check(sim.s.planet.regions.PRT.known and sim.s.planet.missions.is_empty(),"Explorer returns and discovers destination")
	sim=fresh();sim.s.planet.regions.PRT.known=true
	var host=sim.s.planet.regions.PRT.clans[0];host.attitude=-10.0;host.food=100.0
	var cost=Planet.mission_cost(sim,"PRT","envoy");food=sim.s.resources.food;wood=sim.s.resources.wood
	check(Planet.dispatch(sim,"PRT","envoy",0).begins_with("La expedición parte"),"Hostile peaceful clans may receive a diplomat")
	if sim.s.planet.missions.is_empty():quit(1);return
	var mission=sim.s.planet.missions[0];var traveler=int(mission.people[0]);var gain=Planet.envoy_bonus(sim.person(traveler))
	check(sim.s.resources.food==food-cost and sim.s.resources.wood==wood-5 and mission.supplies==cost-Planet.ENVOY_GIFT,"Gift is prepaid separately from travel supplies")
	check(Planet.away(sim,traveler) and host.attitude==-10,"No diplomatic benefit before return")
	food=sim.s.resources.food;Planet.dispatch(sim,"PRT","envoy",0)
	check(sim.s.planet.missions.size()==1 and sim.s.resources.food==food,"Repeated delegation does not charge twice")
	var restored=Sim.new();check(restored.restore(copy(sim.s)),"A delegation and its supplies survive save and reload")
	if restored.s.is_empty():quit(1);return
	Planet.tick(restored,float(mission.remaining)+1)
	var remote=restored.s.planet.regions.PRT.clans[0]
	check(is_equal_approx(remote.attitude,-10+gain) and remote.food==110 and not Planet.away(restored,traveler),"Successful return improves relations and transfers the gift exactly once")
	Planet.tick(restored,100)
	check(remote.food==110 and is_equal_approx(remote.attitude,-10+gain),"Resolved diplomatic missions cannot pay out again")
	host.status="war";Planet.tick(sim,float(mission.remaining)+1)
	check(host.food==100 and host.attitude==-10 and sim.s.planet.missions.is_empty(),"War during a delegation prevents the diplomatic benefit")
	sim=fresh();sim.s.planet.regions.PRT.known=true;host=sim.s.planet.regions.PRT.clans[0];host.attitude=0
	Planet.dispatch(sim,"PRT","envoy",0)
	if sim.s.planet.missions.is_empty():quit(1);return
	mission=sim.s.planet.missions[0];sim.person(int(mission.people[0])).health=0
	Planet.tick(sim,float(mission.remaining)+1)
	check(host.attitude==0 and sim.s.planet.missions.is_empty(),"A dead envoy cannot improve relations")
	sim=fresh();sim.s.planet.regions.PRT.known=true;host=sim.s.planet.regions.PRT.clans[0]
	host.status="trade";host.wood=12.0;host.food=50.0;host.war=-1
	var produced=float(host.population)*0.04;wood=sim.s.resources.wood
	sim.s.calendar.seconds=Clock.DAY_SECONDS;Planet.day_tick(sim)
	check(is_equal_approx(host.wood,12.0+produced-0.5) and is_equal_approx(sim.s.resources.wood,wood+0.5),"Daily trade removes wood from the foreign clan's actual stock")
	var invalid=copy(sim.s);invalid.planet.regions.PRT.clans[0].wood=-1
	check(not sim.validate(invalid),"Negative foreign timber is rejected")
	var legacy=copy(sim.s)
	for region in legacy.planet.regions.values():
		for clan in region.clans:clan.erase("wood")
	check(Sim.new().restore(legacy),"Older saves without the new stock field remain compatible")
	print("TERRANTI_ALPHA20_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
