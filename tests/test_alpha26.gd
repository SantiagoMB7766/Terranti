extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Visit=preload("res://scripts/foreign_visit.gd")
const Dialogue=preload("res://scripts/foreign_dialogue.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func copy(value):return JSON.parse_string(JSON.stringify(value))
func run():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173)
	sim.s.planet.regions.PRT.known=true;sim.s.planet.regions.PRT.clans[0].status="peace"
	check(Visit.depart(sim,"PRT",0).begins_with("Emprendes"),"Visit starts")
	if not Visit.active(sim):quit(1);return
	Visit.tick(sim,float(Visit.state(sim).remaining)+1)
	var host=Visit.host(sim);var row=Visit.layout(sim).residents[0];var id=int(row.person[0]);var p=sim.player()
	var point=Visit.position(sim,row);p.x=point.x;p.y=point.y
	var all_indexed=true
	for entry in Visit.layout(sim).residents:
		if Visit.resident(sim,int(entry.person[0]))!=entry:all_indexed=false
	check(all_indexed and Visit.layout(sim).by_id.size()==host.population,"Every resident is indexed exactly once")
	check(Visit.resident(sim,999999999).is_empty(),"Unknown identity returns an empty row")
	check(Visit.nearest(sim)==id and Visit.nearest(sim,0.0)==0 and Visit.nearest(sim,-1.0)==0,"Nearest search preserves strict range")
	var profile=Dialogue.profile(sim,id)
	check(not profile.is_empty() and profile==Dialogue.profile(sim,id),"Resident profile is deterministic")
	check(profile.has("family") and profile.family.has_all(["parent","parent_present","second_parent","second_parent_present","partner","children","siblings"]),"Language model receives bounded family context")
	check(Visit.conversation_error(sim,id).is_empty(),"Nearby resident can talk")
	var stock=sim.s.resources.duplicate(true);var bag=sim.s.districts.bag.duplicate(true)
	check(Dialogue.record(sim,id,"Hola","Hola, viajero."),"Valid exchange is recorded")
	check(Dialogue.history(sim,id).size()==2 and Dialogue.history(sim,id)[1].text=="Hola, viajero.","History includes both speakers")
	check(stock==sim.s.resources and bag==sim.s.districts.bag,"Conversation cannot alter inventories")
	check(not Dialogue.record(sim,999999999,"Hola","Hola"),"Unknown identity cannot receive a conversation")
	check(not Dialogue.record(sim,id," ","Hola"),"Empty messages are rejected")
	for i in range(10):Dialogue.record(sim,id,"Pregunta %d" % i,"Respuesta %d" % i)
	check(Dialogue.history(sim,id).size()==Dialogue.MAX_TURNS,"History has a fixed bound")
	var actor=sim.s.player;sim.s.player=999999999
	check(Dialogue.history(sim,id).is_empty(),"Other generations do not inherit conversational context")
	sim.s.player=actor
	var saved=copy(sim.s);var loaded=Sim.new();var ok=loaded.restore(saved)
	check(ok,"Conversation survives serialization")
	if not ok:quit(1);return
	check(Dialogue.history(loaded,id)==Dialogue.history(sim,id),"Reload preserves resident history")
	check(Visit.resident(loaded,id).person==row.person,"Resident index is reconstructed after loading")
	var invalid=copy(sim.s);invalid.planet.regions.PRT.clans[0].settlement.threads[str(id)][0].actor=-1
	check(not sim.validate(invalid),"Invalid speaker identity is rejected")
	invalid=copy(sim.s);invalid.planet.regions.PRT.clans[0].settlement.threads["99999999"]=invalid.planet.regions.PRT.clans[0].settlement.threads[str(id)]
	check(not sim.validate(invalid),"History for non-existent resident is rejected")
	host.status="war";check(not Dialogue.record(sim,id,"Hola","Hola"),"War prevents conversation")
	host.status="peace";p.x=32.5;p.y=42.5
	check(not Dialogue.record(sim,id,"Hola","Hola"),"Distant conversation is rejected")
	var walkable=true;var moved=false;var before=Visit.position(sim,row)
	for i in range(40):
		sim.s.calendar.seconds=float(i)/4.0
		for resident in Visit.layout(sim).residents:
			var pos=Visit.position(sim,resident)
			if not sim.player_walkable(pos):walkable=false
		if Visit.position(sim,row).distance_to(before)>0.2:moved=true
	check(walkable and moved,"Street motion stays on walkable cells and changes position")
	host.population=0;sim.Planet.Settlement.reconcile_population(host,int(sim.s.seed),"PRT:0",sim.Clock.day(sim))
	check(host.settlement.threads.is_empty(),"Departed identities have their histories removed")
	check(Visit.resident(sim,id).is_empty() and Visit.layout(sim).by_id.is_empty() and Visit.nearest(sim)==0,"Population changes invalidate the resident index")
	# A nearer animal behind a barrier must not mask a reachable animal.
	var wild=Sim.new();wild.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173)
	wild.s.terrain.fill(0)
	for y in range(wild.H):
		for x in range(10,15):wild.s.terrain[y*wild.W+x]=2
	wild._rebuild_nav()
	var hunter=wild.player();hunter.x=17.5;hunter.y=20.5;hunter.energy=100
	wild.s.fauna.animals=[{"id":1,"species":"deer","x":7.5,"y":20.5},{"id":2,"species":"deer","x":35.5,"y":20.5}];wild.s.fauna.next_id=3
	var initial=wild.s.duplicate(true)
	var plan=wild.Fauna.approach(wild)
	check(not plan.is_empty() and plan.id==2 and wild.Fauna.approach(wild,1).is_empty(),"Hunt chooses a reachable animal rather than the nearest disconnected one")
	check(wild.s==initial,"Hunt preview is read-only")
	hunter.x=plan.point.x;hunter.y=plan.point.y
	check(wild.Fauna.hunt_error(wild,2).is_empty(),"Chosen hunting position satisfies the exact range and requirements")
	hunter.health=0
	var dead_state=wild.s.duplicate(true)
	check(not wild.Fauna.hunt_error(wild,2).is_empty() and not wild.Fauna.hunt(wild,2).begins_with("La caza") and wild.s==dead_state,"Dead characters cannot consume equipment or hunt")
	hunter.health=100;hunter.energy=0
	check(not wild.Fauna.hunt_error(wild,2,false).is_empty(),"Preview rejects insufficient energy before walking")
	hunter.energy=100
	check(wild.Fauna.hunt(wild,2).begins_with("La caza") and wild.s.fauna.animals.size()==1,"Reachable hunt consumes one actual animal")
	print("TERRANTI_ALPHA26_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
