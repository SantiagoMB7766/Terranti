extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Catalog=preload("res://scripts/history_catalog.gd")
const Civ=preload("res://scripts/civilization.gd")
const Craft=preload("res://scripts/crafting.gd")
const Society=preload("res://scripts/society.gd")
const Icons=preload("res://scripts/item_icons.gd")
const Art=preload("res://scripts/building_art.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Primeras Huellas","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,121212)
	return sim
func station(sim,kind: String):
	if sim._built_count(kind,1)==0:sim.generate_building(kind,13,23,1)
func worker(sim):
	var a=sim.s.agents[4];a.role="Artesano";a.energy=100;a.hunger=0
	var site=Craft.worksite(sim,1,"toolbench");a.x=site.x;a.y=site.y
	return a
func run():
	var sim=fresh()
	check(sim.validate(sim.s) and int(sim.s.civilization.schema)==2,"New historical schema initializes correctly")
	check(Catalog.ERAS==["Paleolítico","Mesolítico","Neolítico","Edad del Cobre","Edad del Bronce","Edad del Hierro","Edad Antigua","Edad Media","Edad Moderna","Edad Contemporánea"],"Named phases use the requested historical hierarchy")
	check(Catalog.GROUPS[3].contains("Edad de los Metales") and Catalog.GROUPS[9]=="Edad Contemporánea","Metal subphases and contemporary developments have explicit parent ages")
	check(sim._built_count("farm",1)==0 and sim._built_count("toolbench",1)==1,"A Paleolithic foundation starts with a workbench instead of farming")
	check(not sim.placement_error("farm",Vector2(13,23)).is_empty() and sim.assign_job(5,"Agricultor").contains("desbloqueado"),"Agriculture and its profession are actually locked until the Neolithic")
	sim.s.era=1
	check(not sim.placement_error("fishing_camp",Vector2(-100,-100)).is_empty(),"An out-of-map fishing site is rejected without querying invalid navigation")
	sim.s.era=0
	check(Craft.water_access(sim,sim.home(1)).x>=0,"Each new player region has reachable water for fishing")
	# A long barrier separates more than 24 nearby shore candidates
	# from the only reachable water source.
	var divided=fresh();divided.s.terrain.fill(0)
	for y in range(divided.H):
		divided.s.terrain[y*divided.W+12]=2
		if y>0 and y<divided.H-1:divided.s.terrain[y*divided.W+10]=3
	divided.s.terrain[22*divided.W+60]=3
	divided._rebuild_nav()
	var origin=Vector2(13.5,22.5)
	var before_map=divided.s.duplicate(true)
	var bank=Craft.water_access(divided,origin)
	check(bank==Vector2(59.5,22.5) and not divided.nav.get_id_path(Vector2i(origin.floor()),Vector2i(bank.floor())).is_empty(),"Fishing finds distant reachable water behind many blocked candidates")
	check(divided.water_access_cells.size()==divided.W*divided.H and divided.s==before_map,"Water access index is bounded and not serialized")
	check(Craft.water_access(divided,Vector2(13.9,22.1))==bank,"Shore lookup is deterministic within a cell")
	divided.s.terrain[22*divided.W+60]=0;divided._rebuild_nav()
	check(divided.water_access_cells.is_empty() and Craft.water_access(divided,origin)==Vector2(-1,-1),"Navigation rebuild invalidates cached shore access in an isolated region")
	divided.s.terrain[22*divided.W+12]=0;divided._rebuild_nav()
	check(Craft.water_access(divided,origin)==Vector2(11.5,22.5),"Opening a passage makes formerly disconnected water reachable")
	check(Craft.water_access(divided,Vector2(10.5,22.5))==Vector2(-1,-1),"Solid water cannot be used as a walking origin")
	divided.s.terrain.fill(0);divided._rebuild_nav()
	check(Craft.water_access(divided,origin)==Vector2(-1,-1),"A map without water terminates without an invalid route")
	# Nearby timber behind a solid barrier must not mask reachable timber.
	var forest=fresh();forest.s.terrain.fill(0)
	for y in range(forest.H):forest.s.terrain[y*forest.W+12]=2
	forest.s.terrain[22*forest.W+10]=1
	forest.s.terrain[22*forest.W+19]=1
	forest._rebuild_nav()
	var saved_forest=forest.s.duplicate(true)
	var gatherer={"x":13.5,"y":22.5}
	var timber=forest._resource(gatherer,1)
	check(timber==Vector2(18.5,22.5) and not forest.nav.get_id_path(Vector2i(13,22),Vector2i(timber.floor())).is_empty(),"Resource search chooses reachable timber instead of a closer disconnected tree")
	check(forest.navigation_components.size()==forest.W*forest.H and forest.s==saved_forest,"Connectivity index is bounded and not serialized")
	check(forest._resource({"x":13.9,"y":22.1},1)==timber,"Resource lookup is deterministic within one cell")
	forest.s.terrain[22*forest.W+19]=0;forest._rebuild_nav()
	check(forest.navigation_components.is_empty() and forest._resource(gatherer,1)==Vector2(-1,-1),"Disconnected resources are rejected after navigation rebuild")
	forest.s.terrain[22*forest.W+12]=0;forest._rebuild_nav()
	check(forest._resource(gatherer,1)==Vector2(11.5,22.5),"Opening a passage exposes the previously unreachable tree")
	check(forest._resource({"x":12.5,"y":21.5},1)==Vector2(-1,-1),"Solid origin cannot query resource access")
	check(forest._resource({"x":-0.1,"y":22.5},1)==Vector2(-1,-1),"Out-of-bounds fractional origin is rejected")
	var a=worker(sim);var inventory=Craft.stock(sim,1)
	var wood=float(sim.s.resources.wood);var flint=float(inventory.flint)
	check(Craft.begin(sim,a,"flint_tools"),"Crafting begins with an eligible worker, supplies and a finished worksite")
	check(sim.s.resources.wood==wood-1 and inventory.flint==flint-2 and inventory.tools==0,"Starting a job reserves inputs without creating output")
	check(not Craft.begin(sim,a,"flint_tools") and inventory.flint==flint-2,"A second start cannot charge for the same pending job")
	Craft.work(sim,a,2)
	var progress=float(sim.s.crafting.jobs[str(int(a.id))].progress)
	var restored=Sim.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(sim.s,"",true,true))),"A partially completed manufacturing job reloads")
	check(is_equal_approx(float(restored.s.crafting.jobs[str(int(a.id))].progress),progress),"Job progress survives serialization")
	var loaded_worker=restored.person(int(a.id));loaded_worker.x=a.x;loaded_worker.y=a.y
	var loaded_wood=float(restored.s.resources.wood)
	Craft.work(restored,loaded_worker,30)
	check(Craft.amount(restored,1,"tools")==1 and restored.s.resources.wood==loaded_wood,"Completing a restored job yields one output and never reserves the inputs again")
	a.hunger=95;sim._decide(a)
	check(a.task=="Comer" and sim.s.crafting.jobs.has(str(int(a.id))),"Hunger interrupts manufacturing without discarding reserved progress")
	var before=float(inventory.flint);Craft.cancel(sim,int(a.id));var after=float(inventory.flint);Craft.cancel(sim,int(a.id))
	check(after>=before and after<=flint and inventory.flint==after,"Cancellation returns only unused inputs, once")
	# The ordinary simulation must also route an artisan and complete real work.
	sim=fresh();a=worker(sim);a.x=20.5;a.y=24.5;sim._decide(a)
	check(a.task=="Fabricar" and not a.path.is_empty(),"The utility planner routes an artisan to the workbench")
	for i in range(260):sim.advance_movement(0.1)
	check(Craft.amount(sim,1,"tools")>=1,"Normal simulation movement and work produce a usable tool")
	# Test every recipe as an input/output transaction, without assuming instant production.
	for id in Catalog.RECIPES:
		sim=fresh();sim.s.era=int(Catalog.RECIPES[id].era);Civ.ensure(sim)
		var recipe=Catalog.RECIPES[id]
		if recipe.has("tech"):sim.s.civilization.technologies.append(recipe.tech)
		station(sim,recipe.building)
		a=worker(sim);a.role=str(recipe.get("role","Artesano"));var site=Craft.worksite(sim,1,recipe.building);a.x=site.x;a.y=site.y
		for key in recipe.inputs:Craft.add(sim,1,key,20)
		var before_outputs={}
		for key in recipe.outputs:before_outputs[key]=Craft.amount(sim,1,key)
		var started=Craft.begin(sim,a,id);Craft.work(sim,a,0.1)
		var premature=false
		for key in recipe.outputs:
			if Craft.amount(sim,1,key)>float(before_outputs[key]):premature=true
		Craft.work(sim,a,100)
		var correct=started and not premature
		for key in recipe.outputs:
			if not is_equal_approx(Craft.amount(sim,1,key),float(before_outputs[key])+float(recipe.outputs[key])):correct=false
		check(correct,"Recipe has timed, exact input/output accounting: "+recipe.name)
	# Herds are bounded by completed pens and consume real grain.
	var livestock=fresh();livestock.s.era=2;station(livestock,"livestock_pen")
	var legacy=livestock.s.duplicate(true);var report=Craft.herd_report(livestock,1)
	check(report.count==4 and report.capacity==8 and report.feed==1 and livestock.s==legacy,"Legacy pen offers four founders without mutating state")
	Craft.stock(livestock,1).grain=10.0;Craft.herd_month(livestock,1)
	check(Craft.herd_count(livestock,1)==5 and Craft.amount(livestock,1,"grain")==9,"Fed herd grows while consuming grain")
	var shepherd=worker(livestock);shepherd.role="Pastor"
	var pen=Craft.worksite(livestock,1,"livestock_pen");shepherd.x=pen.x;shepherd.y=pen.y
	var before_food=Craft.amount(livestock,1,"food");var before_hides=Craft.amount(livestock,1,"hides")
	check(Craft.begin(livestock,shepherd,"tend_herd"),"Shepherd can start work with livestock and feed")
	Craft.work(livestock,shepherd,100.0)
	check(Craft.herd_count(livestock,1)==4 and Craft.amount(livestock,1,"food")==before_food+3 and Craft.amount(livestock,1,"hides")==before_hides+1,"One completed shepherd job uses one animal and yields the original resources")
	Craft.set_herd(livestock,1,2)
	check(not Craft.begin(livestock,shepherd,"tend_herd"),"Shepherd preserves the breeding pair")
	Craft.stock(livestock,1).grain=0.0;Craft.herd_month(livestock,1)
	check(Craft.herd_count(livestock,1)==0,"Unfed animals are lost rather than reproducing")
	Craft.stock(livestock,1).grain=12.0;livestock.s.resources.food=100.0
	Craft.herd_month(livestock,1)
	check(Craft.herd_count(livestock,1)==0,"Empty recorded herd does not respawn")
	check(Craft.restock_herd(livestock,1).begins_with("Incorporas") and Craft.herd_count(livestock,1)==2 and Craft.amount(livestock,1,"grain")==6 and livestock.s.resources.food==96,"Restocking transfers six grain and four food into two animals")
	var herd_loaded=Sim.new()
	check(herd_loaded.restore(JSON.parse_string(JSON.stringify(livestock.s))) and Craft.herd_count(herd_loaded,1)==2,"Herd persists across save and restore")
	var invalid_herd=livestock.s.duplicate(true);invalid_herd.crafting.herds["1"]=-1
	check(not livestock.validate(invalid_herd),"Negative herd is rejected")
	invalid_herd=livestock.s.duplicate(true);invalid_herd.crafting.herds["01"]=3
	check(not livestock.validate(invalid_herd),"Aliased herd identity is rejected")
	Craft.set_herd(livestock,1,8)
	var full_snapshot=livestock.s.duplicate(true)
	check(not Craft.restock_herd(livestock,1).begins_with("Incorporas") and livestock.s==full_snapshot,"Full pen rejects additional animals atomically")
	Craft.herd_month(livestock,1)
	check(Craft.herd_count(livestock,1)==8,"Reproduction respects pen capacity")
	Craft.transfer_herd(livestock,1,2)
	for building in livestock.s.buildings:
		if building.kind=="livestock_pen" and building.house==1:building.house=2
	check(Craft.herd_count(livestock,1)==0 and Craft.herd_count(livestock,2)==8,"Ownership transfer preserves the herd without cloning founders")
	var draft=fresh();draft.s.era=3;station(draft,"livestock_pen")
	draft.s.resources.wood=100.0;Craft.stock(draft,1).tools=4.0;Craft.stock(draft,1).grain=12.0
	Craft.set_herd(draft,1,2)
	var draft_snapshot=draft.s.duplicate(true)
	check(not draft.Caravan.upgrade(draft,"ox_cart").begins_with("Transporte") and draft.s==draft_snapshot,"Draft upgrade cannot take the breeding reserve or charge resources")
	Craft.set_herd(draft,1,3)
	var keeper=worker(draft);keeper.role="Pastor"
	var enclosure=Craft.worksite(draft,1,"livestock_pen");keeper.x=enclosure.x;keeper.y=enclosure.y
	check(Craft.begin(draft,keeper,"tend_herd") and Craft.herd_available(draft,1)==0,"A pending shepherd job reserves the last surplus animal")
	draft_snapshot=draft.s.duplicate(true)
	check(not draft.Caravan.upgrade(draft,"ox_cart").begins_with("Transporte") and draft.s==draft_snapshot,"Draft upgrade cannot take a reserved animal")
	Craft.cancel(draft,int(keeper.id))
	check(Craft.herd_available(draft,1)==1 and draft.Caravan.upgrade(draft,"ox_cart").begins_with("Transporte"),"Canceling the job releases an animal for draft work")
	check(Craft.herd_count(draft,1)==2 and draft.s.districts.vehicle=="ox_cart" and draft.s.resources.wood==70 and Craft.amount(draft,1,"tools")==2 and Craft.amount(draft,1,"grain")==4,"Draft upgrade transfers one animal and charges materials exactly once")
	draft_snapshot=draft.s.duplicate(true)
	check(not draft.Caravan.upgrade(draft,"ox_cart").begins_with("Transporte") and draft.s==draft_snapshot,"Repeated draft upgrade cannot consume another animal")
	var draft_loaded=Sim.new()
	check(draft_loaded.restore(JSON.parse_string(JSON.stringify(draft.s))) and Craft.herd_count(draft_loaded,1)==2 and draft_loaded.s.districts.vehicle=="ox_cart","Draft allocation survives restore without another deduction")
	sim=fresh();a=worker(sim);sim.s.era=3;Civ.ensure(sim)
	station(sim,"smelter");a.x=13.5;a.y=23.5
	check(not Craft.begin(sim,a,"copper"),"Missing ore or fuel prevents starting a metal job")
	a.role="Minero";a.task="Extraer mineral"
	var ore=Craft.desired_ore(sim,1);var before_ore=Craft.amount(sim,1,ore)
	Society.work(sim,a,1)
	check(Craft.amount(sim,1,ore)>before_ore,"A miner extracts an input requested by the production planner")
	sim.s.era=1;a.role="Pescador";a.task="Pescar";var food=float(a.carry.food);var reserve=float(sim.s.crafting.fish["1"])
	Society.work(sim,a,1)
	check(a.carry.food>food and sim.s.crafting.fish["1"]<reserve,"Fishing gains food while reducing local fish reserves")
	sim.s.crafting.fish["1"]=0
	var fishes=false
	for option in Craft.options(sim,a):
		if option.task=="Pescar":fishes=true
	check(not fishes,"A fisher stops selecting exhausted water")
	Craft.month(sim)
	check(sim.s.crafting.fish["1"]>0,"Fish reserves regenerate over time")
	# Material gates are independent of elapsed time and accumulated knowledge.
	sim=fresh();sim.s.era=2;sim.s.month=12000;sim.s.resources.knowledge=100000
	Civ.month(sim);check(sim.s.era==2,"Knowledge and years cannot skip the agricultural and pottery requirements")
	station(sim,"farm");Craft.add(sim,1,"pottery",2);Civ.month(sim)
	check(sim.s.era==3,"Actual cultivation and pottery permit the transition to copper")
	Civ.month(sim);check(sim.s.era==3,"Copper production is required before the bronze phase")
	Craft.add(sim,1,"copper",2);Civ.month(sim);check(sim.s.era==4,"Prepared copper unlocks the bronze phase when other requirements are met")
	Craft.add(sim,1,"bronze",2);Civ.month(sim);check(sim.s.era==5,"Prepared bronze unlocks the iron phase")
	Craft.add(sim,1,"iron",2);Civ.month(sim);check(sim.s.era==5,"The Antiquity transition also requires writing")
	var available=float(sim.s.resources.knowledge);var total=Civ.knowledge_total(sim)
	Civ.research_technology(sim,"writing")
	check(sim.s.resources.knowledge==available-120 and Civ.knowledge_total(sim)==total,"Research consumes available knowledge while preserving cumulative progress")
	Civ.month(sim);check(sim.s.era==6,"Writing and iron permit the game transition to Antiquity")
	sim.s.era=9;Civ.ensure(sim);sim.s.resources.knowledge=10000
	check(not Civ.building_error(sim,"power",1).is_empty(),"Contemporary buildings still require their specific technology")
	Civ.research_technology(sim,"electricity")
	check(Civ.building_error(sim,"power",1).is_empty(),"Electrical research opens the energy infrastructure")
	check(Civ.research_error(sim,"computing").is_empty(),"Contemporary computing is a technology branch within the same age")
	var neighbor=2;sim.s.families[neighbor-1].era=9;Civ.ensure(sim);sim.stock_for(neighbor).knowledge=10000
	Civ.month(sim);Civ.month(sim);Civ.month(sim)
	check(Civ.has_tech(sim,neighbor,"electricity") and sim.stock_for(neighbor).knowledge<10000,"Neighbor councils research technologies with their own knowledge")
	# Actual alpha 0.11 output, exported by the previous release's engine script.
	var old=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/alpha11_late.json"))
	restored=Sim.new()
	check(restored.restore(old),"Actual late alpha 0.11 data migrates")
	check(restored.s.era==9 and restored.s.civilization.projects==3 and Civ.has_tech(restored,1,"rocketry"),"Legacy Horizon and space progress survive as contemporary technologies and projects")
	check(restored._built_count("spaceport",1)==1 and restored.player().name==old.agents[0].name,"Migration retains the original founder and advanced buildings")
	check(restored.s.civilization.achievements.size()<=Catalog.ERAS.size(),"Many legacy phases map to deduplicated historical achievements")
	for era in range(13):
		var data=old.duplicate(true);data.era=era;data.families[0].era=era
		var copy=Sim.new()
		check(copy.restore(data) and copy.s.era>=0 and copy.s.era<Catalog.ERAS.size(),"Legacy numeric phase %d maps safely" % era)
	var malformed=sim.s.duplicate(true);malformed.crafting.stocks["1"].flint=-1
	check(not sim.validate(malformed),"Negative manufacturing inventory is rejected")
	malformed=sim.s.duplicate(true);malformed.crafting.jobs={"999999":{"recipe":"flint_tools","progress":0,"house":1}}
	check(not sim.validate(malformed),"A manufacturing job cannot reference a missing worker")
	malformed=sim.s.duplicate(true);malformed.crafting.priority={"1":"unrecognized"}
	check(not sim.validate(malformed),"Unknown manufacturing priorities are rejected")
	malformed=sim.s.duplicate(true);malformed.civilization.technologies=["unrecognized"]
	check(not sim.validate(malformed),"Unknown research data is rejected")
	# Noncanonical identity aliases must not duplicate stocks or reserve jobs.
	for field in ["stocks","fish","priority","jobs"]:
		malformed=sim.s.duplicate(true)
		match field:
			"stocks":malformed.crafting.stocks["01"]=malformed.crafting.stocks["1"]
			"fish":malformed.crafting.fish["+1"]=50
			"priority":malformed.crafting.priority["01"]="flint_tools"
			"jobs":malformed.crafting.jobs["0"+str(int(sim.s.agents[4].id))]={"recipe":"flint_tools","progress":0,"house":1}
		check(not sim.validate(malformed),"Noncanonical crafting identity rejected: "+field)
	# Ownership changes must not duplicate the new inventories.
	sim=fresh();Craft.stock(sim,1).copper=7;sim.renounce_crown()
	check(Craft.amount(sim,int(sim.s.house),"copper")==7 and Craft.amount(sim,1,"copper")==0,"Manufacturing stocks transfer to the new government without duplication")
	check(sim.set_recipe_priority("flint_tools").contains("No controlas"),"A citizen cannot order the public workshop")
	# Every defined material has an actual, distinct icon, including ores versus ingots.
	var hashes={}
	for key in Catalog.MATERIALS:
		var texture=Icons.texture(key);var bytes=texture.get_image().get_data()
		hashes[bytes.hex_encode().sha256_text()]=true
		check(texture.get_width()==32 and texture.get_height()==32,"Material icon renders: "+Catalog.MATERIALS[key])
	check(hashes.size()==Catalog.MATERIALS.size(),"All material symbols are distinct")
	for era in range(Catalog.ERAS.size()):check(Icons.texture(Catalog.era_icon(era))!=null,"Historical phase symbol renders: "+Catalog.ERAS[era])
	for kind in ["toolbench","fishing_camp","pottery_kiln","granary","livestock_pen","smelter","forge"]:check(Art.texture(kind,0)!=null,"New prehistory building has a sprite: "+kind)
	print("TERRANTI_ALPHA12_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
