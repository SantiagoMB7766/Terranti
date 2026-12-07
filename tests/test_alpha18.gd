extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
const Painter=preload("res://scripts/world_view.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125);return sim
func copy(value):return JSON.parse_string(JSON.stringify(value))
func run():
	var sim=fresh();var p=sim.player();p.x=16.5;p.y=18.5
	check(sim.Manual.start(sim,"wood").begins_with("Empiezas"),"Manual woodcutting can start near trees")
	check(sim.Manual.tool(sim,p)=="wood","Woodcutting uses an axe, not the construction hammer")
	p.x=20.5;p.y=24.5;sim.Manual.tick(sim,0)
	check(sim.s.manual_action.is_empty() and p.task=="Observar" and sim.Manual.tool(sim,p).is_empty(),"Moving cancels both the work and its held tool")
	p.task="Construir";check(sim.Manual.tool(sim,p).is_empty(),"A stale player task cannot display a stuck hammer")
	var a=sim.s.agents[4];a.task="Extraer piedra";a.path=[];a.pi=0
	check(sim.Manual.tool(sim,a)=="stone","Stone extraction uses a pickaxe")
	a.task="Construir";sim.generate_building("tent",int(a.x),int(a.y));sim.s.buildings.back().progress=0.5
	check(sim.Manual.tool(sim,a)=="hammer","Construction uses a hammer beside an unfinished site")
	a.path=[[20,20]];check(sim.Manual.tool(sim,a).is_empty(),"Walking workers do not swing work tools")
	sim=fresh();var enemy=sim.s.agents.filter(func(n):return n.house==2)[0];p=sim.player();p.x=enemy.x+0.5;p.y=enemy.y
	var health=enemy.health;var food=sim.s.resources.food;sim.attack(int(enemy.id))
	check(enemy.health<health and sim.relation(2).status=="war","Striking a neutral foreign adult starts a real war")
	check(sim.s.resources.food==food,"An unprepared assault does not charge campaign provisions")
	var battles=sim.s.stats.battles;sim.attack(int(enemy.id));check(sim.s.stats.battles==battles,"Repeated blows do not declare the same war twice")
	sim=fresh();a=sim.s.agents[4];sim.player().x=a.x+0.5;sim.player().y=a.y;health=a.health;sim.attack(int(a.id))
	check(a.health<health and not sim.s.society.cases.is_empty(),"Friendly assault damages once and creates an actual case")
	sim=fresh();a=sim.s.agents[4];a.x=sim.player().x+1;a.y=sim.player().y
	check(sim.Caravan.invite(sim,int(a.id)).begins_with("Se une"),"A real adult can join the expedition")
	a.x=63;a.y=22.5;sim.player().x=63.5;sim.player().y=22.5
	check(sim.Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas"),"A nearby invited companion crosses with the player")
	check(sim.Districts.label(sim).begins_with("Comarca al este"),"Exterior label uses a geographical direction instead of raw coordinates")
	check(sim.visible_agents().size()==2 and sim.Caravan.away(sim,int(a.id)),"The companion appears outside and stops working at home")
	var invalid_party=copy(sim.s)
	invalid_party.districts.party["0"+str(int(a.id))]=invalid_party.districts.party[str(int(a.id))]
	check(not sim.validate(invalid_party),"A travel companion cannot appear twice under aliased identity keys")
	var invalid_dialogue=copy(sim.s)
	invalid_dialogue.dialogue.gifts["0"+str(int(a.id))]=1
	check(not sim.validate(invalid_dialogue),"Dialogue cooldowns reject noncanonical identities")
	food=sim.s.districts.bag.food;sim.day_tick()
	check(sim.s.districts.bag.food==food-2,"Travelling companions consume real daily rations")
	var loaded=Sim.new();check(loaded.restore(copy(sim.s)) and loaded.visible_agents().size()==2,"A travelling group survives save and reload")
	sim.player().x=0.5;sim.player().y=22.5;sim.Districts.cross(sim,Vector2i(-1,0))
	check(not sim.Caravan.away(sim,int(a.id)) and sim.s.agents.size()==28,"Returning restores the original companion without cloning citizens")
	sim=fresh();sim.s.era=3;sim.s.resources.wood=100;sim.Craft.add(sim,1,"tools",4);sim.Craft.add(sim,1,"grain",10)
	check(sim.Caravan.upgrade(sim,"cart").begins_with("Transporte") and sim.Caravan.capacity(sim.s.districts)==120,"A paid cart increases actual carrying capacity")
	sim.generate_building("livestock_pen",25,27)
	check(sim.Caravan.upgrade(sim,"ox_cart").begins_with("Transporte") and sim.Caravan.capacity(sim.s.districts)==160,"Livestock infrastructure permits an ox-drawn cart")
	var wood=sim.s.resources.wood;sim.Caravan.upgrade(sim,"ox_cart");check(sim.s.resources.wood==wood,"The same transport cannot be purchased twice")
	a=sim.s.agents[4];a.x=63;a.y=22.5;sim.player().x=63.5;sim.player().y=22.5;sim.Districts.cross(sim,Vector2i(1,0));sim.Districts.gather(sim,"wood",100)
	check(sim.Districts.bag_size(sim)>80 and sim.validate(copy(sim.s)),"An upgraded expedition can save a load above the old backpack limit")
	sim.player().look.accessory=5;sim.player().look.style=5
	check(sim.validate(copy(sim.s)),"New freckles and hairstyle options retain save compatibility")
	sim=fresh();a=sim.s.agents[4];sim.Caravan.invite(sim,int(a.id));a.x=63;a.y=22.5;sim.player().x=63.5;sim.player().y=22.5;sim.Districts.cross(sim,Vector2i(1,0))
	var companion_id=int(a.id);sim.player().health=0;sim._cleanup()
	check(not sim.Districts.outside(sim) and not sim.person(companion_id).is_empty() and sim.validate(copy(sim.s)),"Succession returns real companions home without leaving a broken travel party")
	sim=fresh();a=sim.s.agents[4];sim.Caravan.invite(sim,int(a.id));a.health=0;sim._cleanup()
	check(sim.s.districts.party.is_empty() and sim.validate(copy(sim.s)),"A companion's death removes their party entry and preserves a valid save")
	# Many closer timber tiles lie on the disconnected side of a barrier.
	var search=fresh();search.s.terrain.fill(0)
	for y in range(search.H):
		for x in range(1,11):search.s.terrain[y*search.W+x]=1
		search.s.terrain[y*search.W+12]=2
	search.s.terrain[22*search.W+55]=1;search._rebuild_nav()
	var seeker=search.player();seeker.x=16.5;seeker.y=22.5;seeker.energy=100
	var original=search.s.duplicate(true)
	var target=search.Manual.resource_target(search,"wood")
	check(target==Vector2(53.5,22.5) and not search.player_nav().get_id_path(Vector2i(16,22),Vector2i(target.floor())).is_empty(),"Personal work finds reachable timber beyond the old candidate limit")
	check(search.s==original,"Resource BFS does not modify the save")
	seeker.x=target.x;seeker.y=target.y
	check(search.Manual.error(search,"wood").is_empty(),"BFS destination satisfies actual manual work range")
	seeker.x=16.5;seeker.y=22.5;search.s.terrain[22*search.W+55]=0;search._rebuild_nav()
	check(search.Manual.resource_target(search,"wood")==Vector2(-1,-1),"Disconnected resources return no target")
	search.s.terrain[22*search.W+12]=0;search._rebuild_nav()
	check(search.Manual.resource_target(search,"wood")==Vector2(12.5,22.5),"A reopened passage makes the other forest reachable from the gap")
	search.s.crafting.fish["1"]=0
	check(search.Manual.resource_target(search,"fish")==Vector2(-1,-1),"Depleted fish stocks stop automatic fishing routes")
	seeker.x=63.5;seeker.y=22.5
	check(search.Districts.cross(search,Vector2i(1,0)).begins_with("Llegas"),"Exterior fixture crosses the border")
	var exterior=search.visible_terrain();exterior.fill(0);exterior[22*search.W+10]=1
	search.district_nav_key="";seeker.x=1.5;seeker.y=22.5
	check(search.Manual.resource_target(search,"wood")==Vector2(8.5,22.5),"Personal work searches the current exterior map rather than home")
	var exit_world=fresh();exit_world.s.terrain.fill(0);exit_world.s.buildings.clear()
	var exit_player=exit_world.player();exit_player.x=32.5;exit_player.y=22.5
	exit_world._rebuild_nav()
	var exit_before=copy(exit_world.s)
	check(exit_world.Manual.border_target(exit_world,Vector2i(1,0))==Vector2(63.5,22.5) and exit_world.Manual.border_target(exit_world,Vector2i(0,-1))==Vector2(32.5,0.5),"Exit search selects nearest cardinal border on open terrain")
	check(exit_world.s==exit_before or copy(exit_world.s)==exit_before,"Exit search leaves the saved world unchanged")
	for y in range(exit_world.H):exit_world.s.terrain[y*exit_world.W+40]=2
	exit_world._rebuild_nav()
	check(exit_world.Manual.border_target(exit_world,Vector2i(1,0))==Vector2(-1,-1),"Unreachable east border returns no route")
	exit_world.s.terrain[10*exit_world.W+40]=0;exit_world._rebuild_nav()
	var exit_point=exit_world.Manual.border_target(exit_world,Vector2i(1,0))
	check(exit_point.x==63.5 and not exit_world.player_nav().get_id_path(Vector2i(32,22),Vector2i(exit_point.floor())).is_empty(),"A distant border gap yields a reachable exit")
	check(exit_world.Manual.border_target(exit_world,Vector2i(1,1))==Vector2(-1,-1),"Non-cardinal exits are rejected")
	# Compare culled tree order against a complete scan across several viewports.
	var rows=[];var all=[]
	for y in range(Sim.H):
		rows.append([])
		for x in range(Sim.W):
			if (x+y)%3!=0:continue
			var tree={"cell":Vector2i(x,y),"pos":Vector2(x*Sim.TILE-3,y*Sim.TILE-8)}
			rows[y].append(tree);all.append(tree)
	var cleared={Vector2i(12,9):true,Vector2i(15,9):true}
	var equivalent=true
	for y in range(0,Sim.H,4):
		for x in range(0,Sim.W,4):
			var bounds=Rect2(Vector2(x,y)+Vector2(0.3,-0.2),Vector2(13.5,8.5));var actual=[]
			Painter.append_visible_trees(rows,bounds,cleared,actual)
			var expected=all.filter(func(tree):return bounds.has_point(tree.pos/Sim.TILE) and not cleared.has(tree.cell))
			equivalent=equivalent and actual==expected
	check(equivalent,"Visible row buckets match complete forest scan across 176 viewports")
	check(sim.Districts.direction_name("0:-1")=="Comarca al norte" and sim.Districts.direction_name("-2:-1")=="Comarca al noroeste" and sim.Districts.direction_name("1:2")=="Comarca al sureste","Overview labels use directions instead of raw coordinates")
	print("TERRANTI_ALPHA18_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
