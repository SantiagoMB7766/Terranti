extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Planet=preload("res://scripts/planet.gd")
const Layout=preload("res://scripts/settlement_layout.gd")
const Preview=preload("res://scripts/settlement_preview.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func run():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173)
	sim.s.planet.regions.PRT.known=true
	Planet.census(sim,"PRT",0)
	var clan=sim.s.planet.regions.PRT.clans[0]
	var snapshot=sim.s.duplicate(true);var random_state=sim.rng.state
	var view=Layout.build(int(sim.s.seed),"PRT",0,clan)
	check(view==Layout.build(int(sim.s.seed),"PRT",0,clan),"Layout deterministic on repeated opening")
	check(snapshot==sim.s and random_state==sim.rng.state,"Layout never changes saved state, stocks or game RNG")
	check(view.terrain.size()==64*44 and view.residents.size()==int(clan.population),"Layout has full terrain and existing residents only")
	var houses=view.buildings.filter(func(b):return b.kind=="tent")
	check(houses.size()==ceili(float(clan.population)/5.0),"Housing visualization follows strategic population")
	check(view.terrain!=Layout.build(int(sim.s.seed),"PRT",1,clan).terrain,"Neighbouring clan has a distinct terrain seed")
	var restored=Sim.new();var ok=restored.restore(JSON.parse_string(JSON.stringify(sim.s)))
	check(ok,"Save loads without storing layout")
	if not ok:quit(1);return
	check(view==Layout.build(int(restored.s.seed),"PRT",0,restored.s.planet.regions.PRT.clans[0]),"Layout reconstructed after save and load")
	var grown=clan.duplicate(true);grown.population=250;grown.era=2;grown.fort=1
	Planet.Settlement.reconcile_population(grown,int(sim.s.seed),"PRT:0",0)
	var full=Layout.build(int(sim.s.seed),"PRT",0,grown)
	var cells={};var unique=true;var accessible=true;var ids={}
	for row in full.residents:
		var p=Vector2i(row.cell)
		if cells.has(p) or ids.has(int(row.person[0])):unique=false
		cells[p]=true;ids[int(row.person[0])]=true
		if p.x<0 or p.x>=64 or p.y<0 or p.y>=44 or full.terrain[p.y*64+p.x]!=0:accessible=false
	check(full.residents.size()==250 and unique and accessible,"All 250 residents have unique accessible spots")
	var built={};var separate=true
	for b in full.buildings:
		if built.has(b.cell) or cells.has(b.cell) or full.terrain[b.cell.y*64+b.cell.x]!=0:separate=false
		built[b.cell]=true
	check(separate and full.buildings.size()==54,"Full layout supports 50 houses and four service buildings without overlaps")
	check(full.buildings.any(func(b):return b.kind=="farm") and full.buildings.any(func(b):return b.kind=="watchtower"),"Era and fortification reflected in layout")
	var stable=true
	for i in range(view.residents.size()):
		if view.residents[i]!=full.residents[i]:stable=false
	check(stable,"Growing population does not relocate existing resident spots")
	var empty=clan.duplicate(true);empty.population=0;empty.settlement.people=[]
	var abandoned=Layout.build(int(sim.s.seed),"PRT",0,empty)
	check(abandoned.residents.is_empty() and abandoned.buildings.is_empty(),"Empty settlement has no invented residents or buildings")
	# Exercise the UI drawing path and resident selection on a real Control.
	var preview=Preview.new();root.add_child(preview);preview.size=Vector2(640,440);preview.attach(full)
	var selected=[]
	preview.resident_selected.connect(func(person):selected.append(person))
	var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	click.position=(Vector2(full.residents[0].cell)+Vector2(0.5,0.5))*10.0
	preview._gui_input(click)
	check(selected.size()==1 and selected[0]==full.residents[0].person,"Click chooses census identity, not a local agent")
	await process_frame
	preview.queue_free()
	print("TERRANTI_ALPHA24_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
