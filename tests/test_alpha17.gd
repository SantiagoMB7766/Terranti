extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Land=preload("res://scripts/land_use.gd")
const Art=preload("res://scripts/building_art.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func run():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125)
	var cell=Vector2(32,30)
	for y in range(26,34):
		for x in range(28,37):sim.s.terrain[y*64+x]=0
	check(Land.error(sim,cell).is_empty(),"A clear rural plot is available")
	sim.s.terrain[29*64+31]=3
	check(not Land.error(sim,cell).is_empty(),"Water at the corner blocks the entire crop footprint")
	check(not Land.error(sim,cell,"livestock_pen").is_empty(),"Water at the corner also blocks the full livestock footprint")
	check(not Land.error(sim,Vector2.ZERO,"livestock_pen").is_empty(),"A pen cannot extend beyond the map boundary")
	sim.s.terrain[29*64+31]=0;sim.generate_building("road",31,29)
	check(not Land.error(sim,cell).is_empty(),"A path at the corner cannot be overwritten by farmland")
	check(not Land.error(sim,cell,"livestock_pen").is_empty(),"A pen cannot overwrite a path at its corner")
	sim.s.buildings.pop_back();sim.generate_building("farm",32,30);var farm=sim.s.buildings.back()
	check(not Land.overlap_error(sim,"road",Vector2(31,29)).is_empty(),"Later road cannot overwrite a rural plot corner")
	check(not Land.overlap_error(sim,"wall",Vector2(33,30)).is_empty(),"Later wall cannot overwrite a rural plot corner")
	check(Land.overlap_error(sim,"road",Vector2(34,30)).is_empty(),"A road directly outside the plot remains possible")
	check(not Land.overlap_error(sim,"tent",Vector2(34,30)).is_empty(),"A later house footprint cannot overlap the field")
	var before_plot=sim.s.duplicate(true)
	check(Land.error(sim,Vector2(34,30),"livestock_pen").contains("superpone") and sim.s==before_plot,"Plot overlap validation is read-only")
	sim.s.era=2;sim.s.resources.wood=100;sim.s.resources.stone=100
	check(sim.placement_error("road",Vector2(31,29)).contains("superpone"),"Player placement uses shared overlap rule")
	sim.s.era=0
	check(Land.bonuses(sim,farm).factor==1,"A dry field has no invented terrain bonus")
	sim.s.terrain[30*64+35]=3
	check(is_equal_approx(Land.bonuses(sim,farm).factor,1.2),"Nearby water gives a 20 percent production bonus")
	sim.generate_building("granary",36,31);sim.generate_building("granary",36,29)
	check(is_equal_approx(Land.bonuses(sim,farm).factor,1.35),"A nearby granary adds 15 percent without stacking duplicate bonuses")
	var worker=sim.s.agents[4];worker.role="Agricultor";worker.task="Cultivar";worker.x=32.5;worker.y=30.5
	var grain=sim.Craft.amount(sim,1,"grain");sim._work(worker,1)
	check(is_equal_approx(sim.Craft.amount(sim,1,"grain")-grain,0.16*1.35),"The adjacency bonus affects actual produced grain")
	worker.x=10;worker.y=20;grain=sim.Craft.amount(sim,1,"grain");sim._work(worker,1)
	check(sim.Craft.amount(sim,1,"grain")==grain,"A farmer cannot produce from a missing or distant field")
	worker.path=[];worker.pi=0
	check(sim.Manual.tool(sim,worker).is_empty(),"A farmer without a nearby field does not animate a hoe")
	worker.x=32.5;worker.y=30.5
	check(sim.Manual.tool(sim,worker)=="farm","A stationary farmer at a field animates a hoe")
	# Personal harvests use the same field bonuses and existing timed action.
	var p=sim.player();p.x=32.5;p.y=30.5;p.energy=100.0;p.skills[0]=0.0
	check(not sim.Manual.error(sim,"farm").is_empty(),"Personal cultivation is locked before agriculture")
	sim.s.era=2;sim.Craft.stock(sim,1).tools=0
	p.x=10.5;p.y=20.5
	check(not sim.Manual.error(sim,"farm").is_empty(),"Personal cultivation requires a nearby completed field")
	p.x=32.5;p.y=30.5;sim._rebuild_nav()
	var before_food=float(sim.s.resources.food);grain=sim.Craft.amount(sim,1,"grain")
	check(sim.Manual.start(sim,"farm").begins_with("Empiezas") and sim.Manual.tool(sim,p)=="farm","Personal cultivation begins a timed task with a hoe")
	sim.Manual.tick(sim,2.0)
	var saved=Sim.new();var loaded=saved.restore(JSON.parse_string(JSON.stringify(sim.s)))
	check(loaded and saved.s.manual_action.get("job","")=="farm" and saved.s.manual_action.get("progress",0)==2,"In-progress farming survives save and load")
	sim.Manual.tick(sim,4.0)
	check(sim.s.manual_action.is_empty() and sim.s.resources.food==before_food+5 and is_equal_approx(sim.Craft.amount(sim,1,"grain"),grain+2.7) and p.energy==88,"Harvest applies both field bonuses, pays energy and yields real food and grain")
	before_food=float(sim.s.resources.food)
	check(not sim.Manual.start(sim,"farm").begins_with("Empiezas") and sim.s.resources.food==before_food,"A second harvest in the same work period is rejected")
	sim.s.calendar.seconds=3.0;p.energy=100.0
	check(sim.Manual.start(sim,"farm").begins_with("Empiezas"),"Next work period permits another harvest")
	p.x=10.5;sim.Manual.tick(sim,6.0)
	check(sim.s.manual_action.is_empty() and sim.s.resources.food==before_food and sim.Manual.tool(sim,p).is_empty(),"Walking away cancels the harvest with no output or stuck hoe")
	check(Art.world_rect("farm",2,cell)==Rect2(868,812,84,56),"The visual field occupies its exact three by two tile footprint")
	check(Art.texture("farm",2,0).get_image().get_data()!=Art.texture("farm",2,3).get_image().get_data(),"Winter and spring fields have different ground art")
	check(Art.resolve("woodcamp",0)!=Art.resolve("quarry",0),"Wood and stone workplaces have distinct silhouettes")
	sim.generate_building("livestock_pen",38,30);var first_pen=int(sim.s.buildings.back().id)
	sim.generate_building("livestock_pen",42,30);var second_pen=int(sim.s.buildings.back().id)
	sim.generate_building("livestock_pen",46,30);var unfinished=int(sim.s.buildings.back().id);sim.s.buildings.back().progress=0.5
	sim.Craft.set_herd(sim,1,10)
	var herd_snapshot=sim.s.duplicate(true);var distribution=sim.Craft.herd_distribution(sim,sim.s.buildings)
	check(distribution.get(first_pen)==8 and distribution.get(second_pen)==2 and not distribution.has(unfinished),"Ten animals appear across two finished pens without duplicates")
	check(sim.s==herd_snapshot,"Rendered pen distribution does not change the save")
	check(Art.world_rect("livestock_pen",2,cell)==Rect2(868,812,84,56),"Pen art matches the three by two footprint")
	check(Art.herd_texture(0).get_image().get_data()!=Art.herd_texture(8).get_image().get_data(),"Empty and occupied pens have visibly different textures")
	check(is_same(Art.herd_texture(8),Art.herd_texture(99)) and Art.herd_texture(8).get_size()==Vector2(84,56),"Pen textures are cached and occupancy is bounded")
	check(sim.validate(JSON.parse_string(JSON.stringify(sim.s))),"Rural bonuses require no incompatible save schema")
	var report=sim.settlement_report()
	check(report.capacity==8+sim._built_count("tent",int(sim.s.house))*8 and report.works==sim.s.buildings.filter(func(b):return b.house==sim.s.house and b.progress<1).size(),"Single building scan preserves housing capacity and work count")
	var old_state=sim.s.duplicate(true)
	check(sim.placement_error("unknown",Vector2(20,20))=="Construcción desconocida." and not sim.placement_error("tent",Vector2(INF,20)).is_empty() and sim.s==old_state,"Invalid placement is read-only and rejects nonfinite positions")
	worker.x=35.5;worker.y=30.5
	check(Land.working_field(sim,worker)==farm,"Field interaction includes the exact three-tile boundary")
	worker.x=35.51
	check(Land.working_field(sim,worker).is_empty(),"Field interaction rejects just beyond its range")
	print("TERRANTI_ALPHA17_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
