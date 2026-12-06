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
# Reference uses the previous uncached geographic rules.
func reference_leg(era: int,a: Dictionary,b: Dictionary) -> float:
	if a.id==b.id or a.id=="ATA" or b.id=="ATA":return INF
	var distance=Planet.km(a,b)
	var overseas=(a.id=="FRA" and b.id in ["BRA","SUR"]) or (b.id=="FRA" and a.id in ["BRA","SUR"])
	if not overseas and (b.id in a.neighbors or a.id in b.neighbors):return distance
	if era>=1 and distance<(12000 if era>=8 else 1800):return distance
	return INF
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
	# Aggregate production is independent of inspection and preserves existing stock fields.
	var summer=Planet.food_season(180,60.0)
	var winter=Planet.food_season(0,60.0)
	check(summer>0.0 and winter<0.0 and is_equal_approx(Planet.food_season(0,-60.0),summer),"Opposite hemispheres have opposite seasons")
	check(is_zero_approx(Planet.food_season(45,0.0)),"Equatorial temperature seasonality is neutral")
	var annual=0.0
	for day in range(360):annual+=Planet.food_season(day,60.0)
	check(absf(annual)<0.000001,"Seasonal modifier averages to zero over a game year")
	var base={"population":40,"era":0,"food":100.0,"wood":20.0,"war":-1,"status":"peace"}
	var warm=base.duplicate(true);var cold=base.duplicate(true);var neutral=base.duplicate(true)
	Planet.produce_day(warm,summer);Planet.produce_day(cold,winter);Planet.produce_day(neutral,0.0)
	check(warm.food>neutral.food and cold.food<base.food and is_equal_approx(neutral.food,103.2),"Seasonal gross yield and daily consumption affect real stocks")
	check(is_equal_approx(neutral.wood,21.6),"Early peacetime timber retains its previous production rate")
	var shortage=base.duplicate(true);shortage.food=0.0
	Planet.produce_day(shortage,0.0)
	check(shortage.food>neutral.food-base.food and is_equal_approx(shortage.wood,20.8),"Scarcity prioritizes food at the expense of timber")
	var wartime=base.duplicate(true);wartime.status="war"
	Planet.produce_day(wartime,0.0)
	check(wartime.food<neutral.food and wartime.wood<neutral.wood,"War disrupts production")
	var advanced=base.duplicate(true);advanced.era=9
	Planet.produce_day(advanced,0.0)
	check(advanced.food>neutral.food,"Technological eras improve aggregate yields")
	var capped=base.duplicate(true);capped.food=999.0;capped.wood=999.9
	Planet.produce_day(capped,summer)
	check(capped.food==1000.0 and capped.wood==1000.0,"Production respects stock caps")
	var empty=base.duplicate(true);empty.food=0.0;empty.wood=0.0;empty.population=0
	Planet.produce_day(empty,summer)
	check(empty.food==0.0 and empty.wood==0.0,"Empty settlements do not produce resources")
	var observed=base.duplicate(true);observed.settlement={"people":[]}
	Planet.produce_day(observed,0.0);observed.erase("settlement")
	check(observed==neutral,"Materializing the census does not change aggregate production")
	var depleted=base.duplicate(true);depleted.food=0.0;depleted.war=1
	Planet.produce_day(depleted,winter)
	check(depleted.food==0.0 and depleted.wood>=0.0,"Winter and war cannot make stock negative")
	# Forecast uses the exact production rules, without modifying input.
	var forecast_ok=true;var forecast_cases=0
	for population in [0,8,40,250]:
		for era in [0,4,9]:
			for season in [-0.12,0.0,0.12]:
				for stock in [0.0,10.0,999.0,1000.0]:
					for war in [false,true]:
						var sample={"population":population,"era":era,"food":stock,"wood":stock,"war":1 if war else -1,"status":"peace"}
						var snapshot=sample.duplicate(true)
						var forecast=Planet.production_forecast(sample,season)
						if sample!=snapshot:forecast_ok=false
						Planet.produce_day(sample,season)
						if forecast.food_after!=sample.food or forecast.wood_after!=sample.wood:forecast_ok=false
						if not is_equal_approx(forecast.food_delta,sample.food-stock) or not is_equal_approx(forecast.wood_delta,sample.wood-stock):forecast_ok=false
						forecast_cases+=1
	check(forecast_ok,"Read-only forecast matches actual production in "+str(forecast_cases)+" scenarios")
	# The calendar guard prevents duplicate production for the same day.
	var once=host.duplicate(true);Planet.day_tick(sim)
	check(host==once,"Repeated day tick does not produce resources twice")
	# Discrete atlas values must never be silently rounded on restoration.
	for field in ["population","era","fort","war","last_day"]:
		var corrupt=copy(sim.s)
		if field=="last_day":corrupt.planet.last_day=1.5
		else:corrupt.planet.regions.PRT.clans[0][field]=0.5
		check(not sim.validate(corrupt),"Fractional atlas field rejected: "+field)
	# Exhaustively compare every directional atlas edge at each navigation level.
	var countries=Planet.countries();var equivalent=true;var cases=0
	for era in [0,1,8]:
		sim.s.era=era
		for a in countries:
			for b in countries:
				if Planet._leg(sim,a.id,b.id)!=reference_leg(era,a,b):equivalent=false
				cases+=1
	check(equivalent,"Cached geographic edges match all "+str(cases)+" uncached reference edges")
	check(Planet._distances.size()==countries.size()*countries.size() and Planet._edge_access.size()==Planet._distances.size(),"Geographic cache and access flags have fixed numeric memory bounds")
	# Check transitions in reverse too: a maritime edge cached at era 8 must
	# remain forbidden when starting a new land-only story.
	sim.s.era=0
	var earlier=true
	for a in countries:
		for b in countries:
			if Planet._leg(sim,a.id,b.id)!=reference_leg(0,a,b):earlier=false
	check(earlier,"Warm maritime cache respects a return to land-only navigation")
	sim.s.era=8
	check(Planet._leg(sim,"ESP","INVALID")==INF,"Unknown region cannot enter the route network")
	# Warm-cache comparison is diagnostic only; CI timing is not a pass threshold.
	var start=Time.get_ticks_usec()
	var original_sum=0.0
	for a in countries:
		for b in countries:
			var distance=reference_leg(8,a,b)
			if is_finite(distance):original_sum+=distance
	var uncached_us=Time.get_ticks_usec()-start
	start=Time.get_ticks_usec()
	var cached_sum=0.0
	for a in countries:
		for b in countries:
			var distance=Planet._leg(sim,a.id,b.id)
			if is_finite(distance):cached_sum+=distance
	var cached_us=Time.get_ticks_usec()-start
	check(original_sum==cached_sum,"Benchmark preserves exact total edge distance")
	print("ATLAS_EDGE_BENCHMARK uncached_us=%d cached_us=%d numeric_bytes=%d" % [uncached_us,cached_us,Planet._distances.size()*8+Planet._edge_access.size()])
	print("TERRANTI_ALPHA20_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
