extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Visit=preload("res://scripts/foreign_visit.gd")
const Clock=preload("res://scripts/game_clock.gd")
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
	var sim=fresh();var p=sim.player();var origin=Vector2(p.x,p.y);var size_before=sim.s.agents.size()
	check(Visit.plan(sim,"PRT",0).is_empty(),"Unknown foreign settlement cannot be visited")
	check(Visit.plan(sim,"ESP",0).is_empty(),"Origin is not duplicated as a foreign settlement")
	sim.s.planet.regions.PRT.known=true
	var host=sim.s.planet.regions.PRT.clans[0];host.status="war"
	check(not Visit.departure_error(sim,"PRT",0).is_empty(),"Warring host refuses departure")
	host.status="peace";host.food=90.0;host.wood=30.0
	var companion=sim.s.agents[4];companion.age=24;companion.health=100;companion.x=p.x;companion.y=p.y
	var companion_id=int(companion.id);var home=Vector2(companion.x,companion.y)
	check(sim.Caravan.set_member(sim,companion_id,true).begins_with("Se une"),"Party can prepare a personal journey")
	var plan=Visit.plan(sim,"PRT",0);var food=float(sim.s.resources.food)
	var longer=Visit.plan(sim,"PRT",0,8);var longest=Visit.plan(sim,"PRT",0,16)
	check(plan.stay_days==4 and plan.daily_rations==2 and longer.food-plan.food==8 and longest.food-plan.food==24,"Selectable stays budget the actual party per extra day")
	var prior_plan=sim.s.duplicate(true)
	check(Visit.plan(sim,"PRT",0,-1).is_empty() and not Visit.departure_error(sim,"PRT",0,99).is_empty() and sim.s==prior_plan,"Unsupported provision periods are rejected without changing state")
	var expedition=fresh();expedition.s.planet.regions.PRT.known=true;expedition.s.planet.regions.PRT.clans[0].status="peace"
	expedition.s.resources.food=1000.0
	var extended=Visit.plan(expedition,"PRT",0,8)
	check(Visit.depart(expedition,"PRT",0,8).begins_with("Emprendes") and expedition.s.districts.bag.food==extended.food and expedition.s.resources.food==1000-extended.food,"Extended departure charges and transfers the chosen budget exactly once")
	var supply_snapshot=expedition.s.duplicate(true);var report=Visit.supply_report(expedition)
	check(report.spare_days==8 and report.shortfall==0 and expedition.s==supply_snapshot,"Outbound supply report includes both legs and does not change saved state")
	Visit.tick(expedition,float(Visit.state(expedition).remaining)+0.01)
	report=Visit.supply_report(expedition)
	check(report.required==ceili(float(extended.duration)/Clock.DAY_SECONDS) and report.daily_rations==1,"Arrival report reserves the return leg only")
	expedition.s.districts.bag.food=0.0;report=Visit.supply_report(expedition)
	check(report.shortfall==report.required and report.spare_days==0 and Visit.begin_return(expedition).begins_with("Emprendes"),"Low supplies warn but never trap the player abroad")
	check(Visit.supply_report(expedition).required==report.required,"Returning report includes only the remaining leg")
	var draft=fresh();draft.s.districts.vehicle="ox_cart"
	check(Visit.daily_rations(draft)==2,"Draft animal adds one daily ration")
	check(not plan.is_empty() and is_equal_approx(plan.duration*2,sim.Planet.duration(sim,"PRT")),"Both journey legs follow the atlas route duration")
	check(Visit.depart(sim,"PRT",0).begins_with("Emprendes"),"Personal journey starts")
	if not Visit.active(sim):quit(1);return
	check(sim.s.resources.food==food-plan.food and sim.s.districts.bag.food==plan.food,"Departure transfers provisions without duplication")
	check(sim.Planet.away(sim,int(p.id)) and sim.Planet.away(sim,companion_id),"Travellers absent from the home simulation")
	var stock=sim.s.resources.food;Visit.depart(sim,"PRT",0)
	check(sim.s.resources.food==stock,"Duplicate departure cannot charge supplies")
	var position=Vector2(p.x,p.y);sim.move_player(Vector2.RIGHT,1.0)
	check(Vector2(p.x,p.y)==position and not Visit.arrived(sim),"Movement is blocked during travel")
	check(not sim.Manual.availability(sim).is_empty(),"No extraction in transit")
	var remaining=float(Visit.state(sim).remaining);Clock.advance(sim,0.1)
	check(is_equal_approx(float(Visit.state(sim).remaining),remaining-0.1),"Personal travel advances with world calendar")
	var saved=copy(sim.s);var loaded=Sim.new();var ok=loaded.restore(saved)
	check(ok and Visit.active(loaded) and Visit.state(loaded).phase=="outbound","Save and reload during outbound journey")
	if not ok:quit(1);return
	sim=loaded;p=sim.player();host=Visit.host(sim)
	Visit.tick(sim,float(Visit.state(sim).remaining)+0.01)
	check(Visit.arrived(sim) and sim.s.agents.size()==size_before,"Arrival loads existing census without adding home agents")
	check(sim.visible_agents().size()==2 and sim.visible_buildings().is_empty(),"Only actual travelling agents are exposed to local gameplay")
	var layout=Visit.layout(sim);var resident=layout.residents[0]
	for row in layout.residents:
		if sim.Planet.Settlement.age(row.person,Clock.day(sim))>=16:resident=row;break
	var identity=int(resident.person[0])
	check(not resident.is_empty() and sim.player_walkable(Vector2(resident.cell)+Vector2(0.5,0.5)),"Foreign identity is available at a walkable cell")
	p.x=32.5;p.y=42.5
	var bag=sim.s.districts.bag;var before_bag=bag.duplicate(true);var before_host=host.duplicate(true)
	Visit.trade(sim,999999999,"wood")
	check(bag==before_bag and host==before_host,"Unknown resident cannot trade")
	p.x=resident.cell.x+0.5;p.y=resident.cell.y+0.5
	check(Visit.interaction_error(sim,identity).is_empty(),"A nearby adult permits barter")
	var quote=Visit.barter_quote(sim,identity,"wood")
	var cost=int(quote.cost)
	check(quote.error.is_empty() and cost>=3 and cost<=6,"Available quote reflects relative reserves")
	check(bag==before_bag and host==before_host,"Inspecting a quote is read-only")
	check(not Visit.trade(sim,identity,"wood",cost+1).begins_with("Intercambio") and bag==before_bag and host==before_host,"Changed quote cannot silently charge a new price")
	check(Visit.trade(sim,identity,"wood",cost).begins_with("Intercambio"),"Local barter exchanges food for wood")
	check(bag.food==before_bag.food-cost and bag.wood==before_bag.wood+3 and host.food==before_host.food+cost and host.wood==before_host.wood-3,"Barter conserves both inventories")
	check(Visit.barter_price(30,60,60)==4 and Visit.barter_price(30,10,90)==6 and Visit.barter_price(30,90,10)==2,"Balanced, scarce and plentiful stock have different prices")
	var profitable_reversal=false
	for population in [1,2,5,30,250]:
		for available in range(3,41):
			for received in range(41):
				var first=Visit.barter_price(population,available,received)
				if received+first<3:continue
				var reverse=Visit.barter_price(population,received+first,available-3)
				if first<=3 and reverse<=3 and (first<3 or reverse<3):profitable_reversal=true
	check(not profitable_reversal,"Immediate reverse trades cannot grant free materials")
	var actual_bag=bag.duplicate(true);var actual_food=host.food;var actual_wood=host.wood
	# Bulk quotes preserve marginal pricing and transfer exactly once.
	for key in bag:bag[key]=0.0
	bag.food=40.0;host.food=40.0;host.wood=30.0
	var bulk_bag=bag.duplicate(true);var bulk_host=host.duplicate(true)
	var bulk=Visit.barter_quote(sim,identity,"wood",5)
	var marginal_total=0
	for i in range(5):marginal_total+=Visit.barter_price(host.population,30-3*i,40+marginal_total)
	check(bulk.error.is_empty() and bulk.quantity==15 and bulk.cost==marginal_total and bag==bulk_bag and host==bulk_host,"Bulk quote uses each marginal price without mutating state")
	check(not Visit.trade(sim,identity,"wood",bulk.cost+1,5).begins_with("Intercambio") and bag==bulk_bag and host==bulk_host,"Stale bulk quote cannot transfer goods")
	check(Visit.trade(sim,identity,"wood",bulk.cost,5).begins_with("Intercambio") and bag.food==40-bulk.cost and bag.wood==15 and host.food==40+bulk.cost and host.wood==15,"Bulk barter conserves both inventories")
	for key in bag:bag[key]=bulk_bag[key]
	host.food=bulk_host.food;host.wood=bulk_host.wood
	var all_sequential=true
	for i in range(5):
		if not Visit.trade(sim,identity,"wood").begins_with("Intercambio"):all_sequential=false
	check(all_sequential and bag.food==40-bulk.cost and bag.wood==15 and host.food==40+bulk.cost and host.wood==15,"Five single lots produce the same result as one bulk transaction")
	host.wood=14.0;bulk_bag=bag.duplicate(true);bulk_host=host.duplicate(true)
	check(not Visit.trade(sim,identity,"wood",-1,5).begins_with("Intercambio") and bag==bulk_bag and host==bulk_host,"Insufficient stock rejects the entire bulk exchange")
	check(not Visit.barter_quote(sim,identity,"wood",0).error.is_empty() and not Visit.barter_quote(sim,identity,"wood",6).error.is_empty(),"Bulk quantity is strictly bounded")
	for key in bag:bag[key]=actual_bag[key]
	host.food=actual_food;host.wood=actual_wood
	host.food=10.0;host.wood=90.0
	for key in bag:bag[key]=0.0
	bag.food=sim.Caravan.capacity(sim.s.districts)
	var full_bag=bag.duplicate(true);var full_host=host.duplicate(true)
	check(not Visit.barter_quote(sim,identity,"wood").error.is_empty(),"A cheap purchase cannot overflow a full backpack")
	Visit.trade(sim,identity,"wood",2)
	check(bag==full_bag and host==full_host,"Rejected capacity check transfers nothing")
	host.food=1000.0;host.wood=90.0
	check(not Visit.barter_quote(sim,identity,"wood").error.is_empty(),"A clan cannot receive stock above its limit")
	for key in bag:bag[key]=actual_bag[key]
	host.food=actual_food;host.wood=actual_wood
	host.status="war";before_bag=bag.duplicate(true);before_host=host.duplicate(true);Visit.trade(sim,identity,"food")
	check(bag==before_bag and host==before_host,"War blocks barter even after arrival")
	host.status="peace";p.x=26.5;p.y=40.5;p.energy=20
	var ration=bag.food;Visit.rest(sim);Visit.rest(sim)
	check(bag.food==ration-1 and p.energy==55,"Rest consumes a single ration per work period")
	before_bag=bag.duplicate(true);sim.Districts.gather(sim,"wood",10);sim.Districts.camp(sim);sim.Districts.cross(sim,Vector2i(1,0))
	check(bag==before_bag and Visit.arrived(sim),"Foreign visits cannot create camps, resources or comarca crossings")
	var invalid=copy(sim.s);invalid.districts.visit.clan=999
	check(not sim.validate(invalid),"Invalid saved foreign clan is rejected")
	invalid=copy(sim.s);invalid.districts.visit.remaining=1
	check(not sim.validate(invalid),"Impossible stay countdown is rejected")
	var stay=Sim.new();ok=stay.restore(copy(sim.s));check(ok and Visit.arrived(stay),"Save and reload while visiting")
	if not ok:quit(1);return
	check(Visit.resident(stay,identity).person==resident.person,"Foreign identity survives reload")
	check(Visit.begin_return(stay).begins_with("Emprendes"),"Return starts as its own timed leg")
	var back=Sim.new();ok=back.restore(copy(stay.s));check(ok and Visit.state(back).phase=="returning","Save and reload on return")
	if not ok:quit(1);return
	var home_wood=back.s.resources.wood;var home_food=back.s.resources.food;var cargo=back.s.districts.bag.duplicate(true)
	Visit.tick(back,float(Visit.state(back).remaining)+1)
	check(not Visit.active(back) and not back.Districts.outside(back) and not back.s.districts.has("visit"),"Return restores home location and clears journey")
	check(back.s.resources.wood==home_wood+cargo.wood and back.s.resources.food==home_food+cargo.food and back.Districts.bag_size(back)==0,"Return delivers remaining cargo once")
	Visit.tick(back,100)
	check(back.s.resources.wood==home_wood+cargo.wood and back.s.resources.food==home_food+cargo.food,"Resolved return cannot duplicate cargo")
	check(Vector2(back.player().x,back.player().y)==origin and Vector2(back.person(companion_id).x,back.person(companion_id).y)==home,"Player and companion return to their saved home positions")
	check(Sim.new().restore(copy(back.s)),"Returned party remains a valid save")
	# Succession during a visit must not duplicate or inherit the abandoned backpack.
	sim=fresh();sim.s.planet.regions.PRT.known=true;sim.s.planet.regions.PRT.clans[0].status="peace"
	Visit.depart(sim,"PRT",0)
	var heirs=sim.living_children(int(sim.s.player))
	if not heirs.is_empty():
		var id=int(heirs[0].id);sim._succeed(heirs[0],"Test succession")
		check(int(sim.s.player)==id and not Visit.active(sim) and sim.Districts.bag_size(sim)==0 and not sim.s.districts.has("visit"),"Succession terminates the predecessor's journey")
	else:check(false,"Fixture must contain a living heir")
	# Work abroad pays from actual host food, using the existing work cooldown.
	var relief=fresh();relief.s.planet.regions.PRT.known=true;relief.s.planet.regions.PRT.clans[0].status="peace"
	Visit.depart(relief,"PRT",0);Visit.tick(relief,float(Visit.state(relief).remaining)+1)
	var adult={}
	for entry in Visit.layout(relief).residents:
		if relief.Planet.Settlement.age(entry.person,Clock.day(relief))>=16:adult=entry;break
	if adult.is_empty():check(false,"Work contract fixture requires an adult");quit(1);return
	var adult_id=int(adult.person[0]);var hire=Visit.host(relief);var traveller=relief.player()
	var location=Visit.position(relief,adult);traveller.x=location.x;traveller.y=location.y
	var cargo_bag=relief.s.districts.bag
	for key in cargo_bag:cargo_bag[key]=0.0
	traveller.energy=100.0;traveller.skills[1]=0.0;traveller.work_period=-1
	hire.food=1000.0;hire.wood=0.0
	var work_before=relief.s.duplicate(true);var job=Visit.work_quote(relief,adult_id)
	check(job.error.is_empty() and job.wage==3 and job.wood==4 and relief.s==work_before,"Work quote uses scarcity and skill without changing state")
	check(not Visit.accept_work(relief,adult_id,2,4).begins_with("Trabajas") and relief.s==work_before,"A changed wage is rejected atomically")
	check(Visit.accept_work(relief,adult_id,3,4).begins_with("Trabajas") and hire.food==997 and hire.wood==4 and cargo_bag.food==3 and traveller.energy==88,"Work produces timber and transfers exactly three existing food units")
	work_before=relief.s.duplicate(true)
	check(not Visit.accept_work(relief,adult_id,3,4).begins_with("Trabajas") and relief.s==work_before,"The same work shift cannot be paid twice")
	var reloaded=Sim.new();var loaded_work=reloaded.restore(copy(relief.s))
	check(loaded_work and not Visit.work_quote(reloaded,adult_id).error.is_empty(),"Work cooldown survives save and load")
	traveller.work_period=-1;traveller.energy=100
	hire.food=float(hire.population)*0.5
	check(not Visit.work_quote(relief,adult_id).error.is_empty(),"A host protects its minimum food reserve")
	hire.food=1000.0;hire.wood=999.0
	check(not Visit.work_quote(relief,adult_id).error.is_empty(),"Work cannot overfill the host's timber store")
	hire.wood=0.0;cargo_bag.food=relief.Caravan.capacity(relief.s.districts)
	check(not Visit.work_quote(relief,adult_id).error.is_empty(),"Work cannot overflow the player's cargo")
	cargo_bag.food=0.0;hire.status="war"
	check(not Visit.work_quote(relief,adult_id).error.is_empty(),"War blocks local work contracts")
	check(Sim.new().restore(copy(fresh().s)),"Legacy home state without visit remains supported")
	print("TERRANTI_ALPHA25_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
