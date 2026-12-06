extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Districts=preload("res://scripts/districts.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan del Roble","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125);return sim
func copy(value):return JSON.parse_string(JSON.stringify(value))
func same(a,b) -> bool:return JSON.stringify(copy(a))==JSON.stringify(copy(b))
func edge(sim,direction: Vector2i):
	var p=sim.player();var point=Vector2(0.5 if direction.x<0 else 63.5 if direction.x>0 else 32.5,0.5 if direction.y<0 else 43.5 if direction.y>0 else 22.5)
	point=Districts.safe_point(sim,point);p.x=point.x;p.y=point.y
func leave(sim,direction=Vector2i(1,0)):
	edge(sim,direction);return Districts.cross(sim,direction)
func run():
	var sim=fresh();var home_terrain=sim.s.terrain.duplicate();var home_buildings=copy(sim.s.buildings);var family=copy(sim.player().children);var ids=sim.s.agents.map(func(a):return a.id)
	check(sim.validate(sim.s) and Districts.current(sim)==Districts.HOME,"A fresh game has an empty, valid regional cache")
	var food=sim.s.resources.food
	check(not Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas") and sim.s.resources.food==food,"A remote border cannot teleport the player or charge supplies")
	sim.s.resources.food=0;edge(sim,Vector2i(1,0))
	check(not Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas") and sim.s.districts.cells.is_empty(),"A failed departure creates no comarca")
	sim.s.resources.food=100;sim.Craft.add(sim,1,"weapons",1)
	var weapon=sim.Craft.amount(sim,1,"weapons")
	check(leave(sim).begins_with("Llegas") and Districts.current(sim)=="1:0","The founder physically enters the eastern comarca")
	check(sim.s.resources.food==84 and sim.s.districts.bag.food==16 and sim.Craft.amount(sim,1,"weapons")==weapon-1,"Supplies and equipment are transferred from existing stores")
	check(same(sim.s.agents.map(func(a):return a.id),ids) and same(sim.player().children,family),"Travel creates no replacement family or duplicated citizens")
	check(same(sim.s.terrain,home_terrain) and same(sim.s.buildings,home_buildings),"Home terrain and buildings remain canonical during travel")
	check(sim.visible_agents().size()==1 and sim.visible_agents()[0].id==sim.s.player,"Home citizens are not drawn in the traveller's comarca")
	check(sim.visible_buildings().is_empty() and sim.visible_terrain().size()==64*44,"An unexplored comarca does not clone the home settlement")
	check(sim.player_walkable(Vector2(sim.player().x,sim.player().y)),"The arriving traveller has a traversable entrance")
	check(sim.chat(2,"Hola").has("error") and not sim._near_person(2),"The traveller cannot physically interact with a remote resident")
	var before_health=sim.player().health;sim.s.dialogue.tensions["2"]={"remaining":24.0,"cooldown":0.0};sim.Dialogue.tick(sim,1)
	check(sim.player().health==before_health and sim.s.dialogue.tensions.is_empty(),"A home argument cannot damage an absent traveller")
	var camp_count=sim.s.buildings.size()
	check("Comarcas" in sim.placement_error("tent",Vector2(30,22)) and sim.s.buildings.size()==camp_count,"An outdoor build cannot accidentally modify the home map")
	sim.s.districts.bag.wood=6;check(Districts.camp(sim).begins_with("Levantas"),"A camp consumes materials gathered in the comarca")
	var camp=copy(sim.visible_buildings()[0]);check(sim.s.districts.bag.wood==0 and camp.id<sim.s.next_building,"Camps receive unique persistent building identifiers")
	check(sim.player_walkable(Vector2(sim.player().x,sim.player().y)) and sim.player().y>=camp.y+2,"Camp construction leaves the traveller on safe ground in front of the tent")
	var food_in_bag=sim.s.districts.bag.food
	check(not Districts.camp(sim).begins_with("Levantas") and sim.visible_buildings().size()==1,"Repeating camp construction does not duplicate structures")
	sim.player().energy=30;sim.player().erase("rest_period")
	check(sim.rest_player().begins_with("Descansas") and sim.player().energy==65 and sim.s.districts.bag.food==food_in_bag-1,"Camp rest spends a carried ration and restores actual energy")
	var energy=sim.player().energy;sim.rest_player()
	check(sim.player().energy==energy,"Repeated camp rest respects the existing work-period cooldown")
	sim.player().work_period=-1;var before_wood=sim.s.resources.wood
	Districts.gather(sim,"wood",7);Districts.gather(sim,"stone",3)
	check(sim.s.resources.wood==before_wood and sim.s.districts.bag.wood==7 and sim.s.districts.bag.flint==1,"Outdoor materials stay in the pack until a real return")
	var before_bag=sim.s.districts.bag.food;sim.day_tick()
	check(sim.s.districts.bag.food==before_bag-1,"Daily needs consume the pack's food")
	var decisions=sim.s.stats.decisions;var progress=sim.s.resources.knowledge
	for i in range(300):sim.advance_movement(0.1)
	check(sim.s.stats.decisions>decisions and sim.s.resources.knowledge>progress,"Home workers continue deciding and researching while the ruler travels")
	check(sim._nearby(Vector2(sim.player().x,sim.player().y),100).all(func(a):return a.id!=sim.s.player),"Home combat and services exclude the absent traveller")
	var path="user://tests/alpha15_travel.json"
	check(Save.save_state(sim,path),"A real save can be written while travelling")
	var loaded=Sim.new();check(Save.load_state(loaded,path) and Districts.current(loaded)=="1:0","A travelling save reloads in the same comarca")
	check(loaded.s.districts.bag==sim.s.districts.bag and loaded.visible_buildings()[0].id==camp.id,"Reload preserves the pack and the original camp")
	var first_terrain=loaded.visible_terrain().duplicate();var first_animals=copy(loaded.visible_fauna().animals)
	check(leave(loaded,Vector2i(0,-1)).begins_with("Llegas") and Districts.current(loaded)=="1:-1","A second physical crossing expands the same expedition")
	check(loaded.s.districts.bag.food==sim.s.districts.bag.food,"Crossing between outdoor comarcas does not recharge supplies")
	leave(loaded,Vector2i(0,1))
	check(loaded.visible_terrain()==first_terrain and loaded.visible_fauna().animals==first_animals and loaded.visible_buildings()[0].id==camp.id,"Revisiting preserves terrain, wildlife and camp without regeneration")
	var packed_wood=loaded.s.districts.bag.wood;var stored_wood=loaded.s.resources.wood
	check(leave(loaded,Vector2i(-1,0)).begins_with("Llegas") and not Districts.outside(loaded),"Walking west returns to the original settlement")
	check(loaded.s.resources.wood==stored_wood+packed_wood and Districts.bag_size(loaded)==0,"A return delivers the carried materials exactly once")
	stored_wood=loaded.s.resources.wood;Districts.reconcile(loaded)
	check(loaded.s.resources.wood==stored_wood and same(loaded.s.buildings,home_buildings),"Repeated reconciliation grants no resources or replacement buildings")
	check(loaded.validate(copy(loaded.s)),"A home save remains valid after several crossings")
	sim=fresh();leave(sim);sim.s.districts.bag=Districts.empty_bag();sim.s.districts.bag.wood=79;Districts.gather(sim,"stone",7)
	check(Districts.bag_size(sim)==80 and sim.s.districts.bag.stone==1 and sim.s.districts.bag.flint==0,"Pack capacity clips both stone and its flint bonus")
	check(not sim.Manual.availability(sim).is_empty(),"A full pack blocks starting another manual job")
	var original=copy(sim.s)
	for field in ["bag","terrain","actor","current","camp_id","cell_key"]:
		var bad=copy(original)
		match field:
			"bag":bad.districts.bag.food=-1
			"terrain":bad.districts.cells["1:0"].terrain[0]=7
			"actor":bad.districts.actor=999
			"current":bad.districts.current="9:9"
			"camp_id":bad.districts.cells["1:0"].camp={"id":bad.buildings[0].id,"kind":"camp","progress":1,"house":1,"x":20,"y":20}
			"cell_key":bad.districts.cells["01:0"]=bad.districts.cells["1:0"]
		check(not sim.validate(bad),"Corrupt travel data is rejected: "+field)
	sim=fresh();leave(sim);var heir=int(sim.s.heir);sim.player().health=0;sim._cleanup()
	check(sim.s.player==heir and not Districts.outside(sim) and sim.validate(copy(sim.s)),"Death during travel resumes the existing heir at home with a valid save")
	check(Districts.bag_size(sim)==0 and sim.s.districts.cells.size()==1,"Succession does not duplicate a dead traveller's pack or erase explored terrain")
	sim=fresh();sim.person(int(sim.s.heir)).age=18;var old_id=int(sim.s.player);leave(sim);sim.abdicate()
	check(sim.s.player!=old_id and not Districts.outside(sim) and sim.person(old_id).health>0 and sim.validate(copy(sim.s)),"Abdication returns control to the real heir and leaves the former ruler alive at home")
	sim=fresh();sim.renounce_crown();var citizen_food=sim.s.personal_food;sim.s.personal_food=20;leave(sim)
	check(Districts.outside(sim) and sim.s.personal_food==4 and sim.s.exiled,"A deposed citizen travels using personal supplies")
	leave(sim,Vector2i(-1,0));check(sim.s.personal_food==20 and sim.s.exiled,"Returning unused provisions does not restore a citizen to the throne")
	sim=fresh();leave(sim);sim.player().children=[]
	for a in sim.s.agents:a.parents=[]
	sim.player().health=0;sim._cleanup()
	check(sim.s.game_over and sim.validate(copy(sim.s)),"Death without descendants during travel still ends the lineage and remains saveable")
	var legacy=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/alpha14_before_districts.json"));loaded=Sim.new()
	check(loaded.restore(legacy) and not Districts.outside(loaded) and same(loaded.player().children,legacy.agents[0].children),"A real alpha14 save initializes travel without replacing the dynasty")
	check(loaded.validate(copy(loaded.s)),"The migrated regional save survives JSON serialization")
	sim=fresh();edge(sim,Vector2i(1,0));sim.player().x=63.95;sim.move_player(Vector2(1,0),0.08)
	check(Districts.current(sim)=="1:0" and sim.player().x<3,"Keyboard movement crosses a border and arrives inside the opposite edge")
	sim.player().energy=0;leave(sim,Vector2i(-1,0))
	check(not Districts.outside(sim),"An exhausted traveller can return instead of being trapped outside")
	sim=fresh();leave(sim);var animals=sim.visible_fauna().animals
	if not animals.is_empty():
		var animal=animals[0];sim.player().x=animal.x;sim.player().y=animal.y;sim.s.districts.bag.weapons=1
		var total_animals=animals.size();var home_animals=sim.s.fauna.animals.size();var supplies=sim.s.resources.food
		check(sim.Fauna.hunt(sim,int(animal.id)).begins_with("La caza") and animals.size()==total_animals-1 and sim.s.fauna.animals.size()==home_animals,"Outdoor hunting removes only a real animal in the active comarca")
		check(sim.s.resources.food==supplies and sim.s.districts.bag.weapons==0 and sim.s.districts.bag.food>16,"Outdoor hunting spends packed equipment and keeps its food in the pack")
		var remaining=animals.size();sim.Fauna.hunt(sim,int(animal.id));check(animals.size()==remaining,"A killed animal cannot be hunted or paid twice")
	sim=fresh();leave(sim);sim.s.districts.bag=Districts.empty_bag();sim.player().energy=100;sim.player().work_period=-1;sim.player().x=32.5;sim.player().y=22.5
	var supplies=sim.s.resources.food
	check(sim.Manual.start(sim,"food").begins_with("Empiezas"),"Foraging can be started on the current comarca terrain")
	sim.Manual.tick(sim,2);loaded=Sim.new();check(loaded.restore(copy(sim.s)) and loaded.s.manual_action.progress==2,"A manual task in a comarca retains its progress across a save")
	loaded.Manual.tick(loaded,2)
	check(loaded.s.manual_action.is_empty() and loaded.s.districts.bag.food>=4 and loaded.s.resources.food==supplies,"Finishing outdoor work fills the pack without crediting distant stores")
	print("TERRANTI_ALPHA15_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
