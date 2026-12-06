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
	sim.s.terrain[29*64+31]=0;sim.generate_building("road",31,29)
	check(not Land.error(sim,cell).is_empty(),"A path at the corner cannot be overwritten by farmland")
	sim.s.buildings.pop_back();sim.generate_building("farm",32,30);var farm=sim.s.buildings.back()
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
	check(Art.world_rect("farm",2,cell)==Rect2(868,812,84,56),"The visual field occupies its exact three by two tile footprint")
	check(Art.texture("farm",2,0).get_image().get_data()!=Art.texture("farm",2,3).get_image().get_data(),"Winter and spring fields have different ground art")
	check(Art.resolve("woodcamp",0)!=Art.resolve("quarry",0),"Wood and stone workplaces have distinct silhouettes")
	check(sim.validate(JSON.parse_string(JSON.stringify(sim.s))),"Rural bonuses require no incompatible save schema")
	print("TERRANTI_ALPHA17_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
