extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Portrait=preload("res://scripts/portrait.gd")
const Art=preload("res://scripts/building_art.gd")
const Journey=preload("res://scripts/journey.gd")
const Guide=preload("res://scripts/player_guide.gd")
const Language=preload("res://scripts/language.gd")
const Save=preload("res://scripts/save_store.gd")
const Narrator=preload("res://scripts/local_narrator.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan del Roble","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125);return sim
func response(kind: String,job: String="",intent: String="neutral") -> Dictionary:
	return {"reply":"Vamos a intentarlo.","intent":intent,"action":{"type":kind,"job":job}}
func put(path: String,value: String):
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(value);file.close()
func run():
	var sim=fresh()
	check(Journey.stage(sim)==0 and Journey.available(sim,"Vida") and not Journey.available(sim,"Ejército"),"A new story starts with character activities and hides military management")
	check(not Journey.available(sim,"Investigación") and Journey.buildings(sim)==["tent","store","toolbench"],"Research and the large building catalogue are introduced after the first steps")
	check(Journey.available(sim,"Habitantes") and not Journey.available(sim,"Familia"),"The resident list is available without unlocking advanced family management")
	sim.s.guide_flags=Sim.GUIDE_WALK
	check(Journey.available(sim,"Habitantes"),"The conversation tutorial cannot lock its own resident list")
	sim.s.guide_flags=15
	check(Journey.available(sim,"Investigación") and Journey.available(sim,"Mundo") and not Journey.available(sim,"Ejército"),"Finishing the guide opens development and exploration before advanced warfare")
	var lesson_snapshot=sim.s.duplicate(true)
	check(Guide.lesson(sim).tab=="Economía" and sim.s==lesson_snapshot,"Learning guide recommends the first available lesson without mutating state")
	Guide.mark(sim,"Economía")
	check(Guide.lesson(sim).tab=="Taller","Opening a lesson advances the guide to the next chapter")
	Guide.mark(sim,"Ejército")
	check((int(sim.s.guide_lessons)&(1<<8))==0,"Locked military lesson is not marked prematurely")
	var restored_guide=Sim.new()
	check(restored_guide.restore(JSON.parse_string(JSON.stringify(sim.s))) and restored_guide.s.guide_lessons==1,"Learning progress persists")
	var invalid_guide=sim.s.duplicate(true);invalid_guide.guide_lessons=1024
	check(not sim.validate(invalid_guide),"Invalid learning mask is rejected")
	sim.s.era=1;check(Journey.available(sim,"Ejército") and Journey.available(sim,"Servicios"),"Later eras introduce military and service management")
	for entry in Guide.LESSONS:Guide.mark(sim,str(entry[0]))
	check(Guide.lesson(sim).is_empty() and int(sim.s.guide_lessons)==Guide.LESSON_MASK,"Every unlocked lesson can be completed independently of simulation progression")
	sim=fresh();check(Journey.available(sim,"Ejército",true),"Players can explicitly show all management options")
	var look=sim.player().look;var idle=Portrait.texture(look).get_image().get_data()
	check(idle!=Portrait.texture(look,false,false,1).get_image().get_data(),"Walking changes actual leg pixels")
	check(Portrait.texture(look,false,false,1).get_image().get_data()!=Portrait.texture(look,false,false,3).get_image().get_data(),"Opposite strides alternate the feet and arms")
	check(Portrait.texture(look,false,false,0,0,"","down").get_image().get_data()!=Portrait.texture(look,false,false,0,0,"","up").get_image().get_data(),"Rear-facing sprites do not keep front-facing eyes")
	check(Portrait.texture(look,false,false,0,0,"","right").get_image().get_data()!=Portrait.texture(look,false,false,0,0,"","left").get_image().get_data(),"Left and right use different facing sprites")
	# A serialized look, added metadata and ordinary job labels must not
	# cause duplicate GPU texture allocations for identical pixels.
	var canonical=Portrait.texture(look,false,false,0,0,"Recolector","down")
	var alternate=JSON.parse_string(JSON.stringify(look));alternate.debug_metadata="ignored"
	check(Portrait.texture(alternate,false,false,0,0,"Leñador","down")==canonical,"Equivalent portraits share one cached texture")
	check(Portrait.texture(look,false,false,0,9,"Bombero","down")!=Portrait.texture(look,false,false,0,9,"Vigilante","down"),"Modern uniforms keep separate textures")
	check(Portrait.texture(look,false,false,2)==Portrait.texture(look,false,false,4),"Identical neutral walking poses share their texture")
	# Fill beyond the hard cache limit without resetting the entire cache.
	for i in range(Portrait.CACHE_LIMIT+12):
		var variant={"skin":i%5,"hair":int(i/5)%6,"style":int(i/30)%6,"cloth":int(i/180)%6}
		Portrait.texture(variant)
	var recent=Portrait.texture({"skin":4,"hair":5,"style":5,"cloth":5},true)
	Portrait.texture({"skin":3,"hair":5,"style":5,"cloth":5},true)
	check(Portrait.cache.size()==Portrait.CACHE_LIMIT and Portrait.cache_order.size()==Portrait.CACHE_LIMIT,"Portrait cache keeps a strict memory bound")
	check(Portrait.texture({"skin":4,"hair":5,"style":5,"cloth":5},true)==recent,"Eviction does not discard recently cached portraits")
	var farm=Art.texture("farm",2).get_image()
	check(farm.get_pixel(20,10).a==0 and farm.get_pixel(20,44).a>0,"Crop beds sit on the ground and have no floating building roof")
	check(sim.Craft.amount(sim,1,"weapons")==1,"A new founder has one hunting tool without navigating crafting menus")
	sim.player().x=30.5;sim.player().y=18.5;sim.player().work_period=-1
	var food=sim.s.resources.food;var fish=sim.s.crafting.fish["1"]
	check(sim.Manual.start(sim,"fish").begins_with("Empiezas"),"Personal fishing starts beside actual water")
	sim.Manual.tick(sim,3);var loaded=Sim.new();check(loaded.restore(JSON.parse_string(JSON.stringify(sim.s))),"A fishing task can be saved and restored halfway")
	loaded.Manual.tick(loaded,3)
	check(loaded.s.resources.food>food and loaded.s.crafting.fish["1"]==fish-4,"Fishing produces food and consumes fish reserves exactly once")
	food=loaded.s.resources.food;loaded.Manual.tick(loaded,10);check(loaded.s.resources.food==food,"A completed fishing task cannot pay twice")
	sim=fresh();sim.player().work_period=-1
	check(not sim.Manual.error(sim,"fish").is_empty(),"Fishing cannot begin on dry land")
	Language.use("en")
	for pair in [["Nueva historia","New story"],["Construir","Build"],["Pescador","Fisher"],["Edad del Bronce","Bronze Age"],["Acercarse y cazar","Approach and hunt"]]:check(Language.text(pair[0])==pair[1],"English UI: "+pair[0])
	check(Language.text("Partida 2 guardada. Se conservan hasta dos copias anteriores.")=="Slot 2 saved. Up to two earlier backups are kept.","Formatted messages are translated without changing numeric values")
	check(Language.text("Construcción: 50%")=="Construction: 50%","Percentage templates keep exactly one percent sign")
	var label=Label.new();label.text="Construir";root.add_child(label);Language.refresh(label);check(label.text=="Build","Live UI controls use the selected language")
	var revision=Language.revision
	Language.use("en");Language.refresh(label)
	check(Language.revision==revision and label.text=="Build","Repeated locale and unchanged text preserve translation")
	var choice=OptionButton.new();choice.add_item("Construir");root.add_child(choice)
	Language.refresh(choice);check(choice.get_item_text(0)=="Build","Option item uses English")
	choice.set_item_text(0,"Nueva historia");Language.refresh(choice)
	check(choice.get_item_text(0)=="New story","Dynamic option text is translated after a same-locale refresh")
	label.text="Nueva historia";Language.refresh(label)
	check(label.text=="New story","Dynamic label updates are not skipped")
	Language.use("es");Language.refresh(label);Language.refresh(choice)
	check(label.text=="Nueva historia" and choice.get_item_text(0)=="Nueva historia","Switching back restores original Spanish text")
	label.queue_free();choice.queue_free()
	var directory="user://tests/reset16";DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	for slot in [1,2,3]:
		var stem="dynasty" if slot==1 else "dynasty_"+str(slot)
		for name in [stem+".json",stem+"_auto.json"]:
			for suffix in Save.SUFFIXES:put(directory.path_join(name+suffix),"test")
	check(Save.delete_slot(1,directory),"Deleting slot one removes its manual and autosave chains")
	var absent=true
	for name in ["dynasty.json","dynasty_auto.json"]:
		for suffix in Save.SUFFIXES:absent=absent and not FileAccess.file_exists(directory.path_join(name+suffix))
	check(absent and FileAccess.file_exists(directory.path_join("dynasty_2.json.bak")) and FileAccess.file_exists(directory.path_join("dynasty_3_auto.json")),"Slot deletion preserves other slots and removes recoverable copies")
	check(not Save.delete_slot(0,directory),"An invalid slot cannot delete another story")
	var marker=directory.path_join("once.done")
	if FileAccess.file_exists(marker):DirAccess.remove_absolute(ProjectSettings.globalize_path(marker))
	put(directory.path_join("dynasty.json"),"old story");check(Save.requested_reset(directory,marker) and not FileAccess.file_exists(directory.path_join("dynasty.json")),"The specifically requested reset runs once")
	put(directory.path_join("dynasty.json"),"new story");Save.requested_reset(directory,marker)
	check(FileAccess.get_file_as_string(directory.path_join("dynasty.json"))=="new story","The historical one-time reset does not delete a later story")
	put(directory.path_join("preferences.cfg"),"keep settings")
	put(directory.path_join("unrelated.json"),"keep unrelated")
	check(not Save.playtest_reset_requested(PackedStringArray(),false,true),"Ordinary editor launches preserve stories")
	check(not Save.playtest_reset_requested(PackedStringArray(["--reset-playtest"]),false,false),"Exported builds never allow startup resets")
	check(not Save.playtest_reset_requested(PackedStringArray(["--reset-playtest"]),true,true),"Smoke mode cannot reset stories")
	check(not Save.playtest_reset_requested(PackedStringArray(["--reset-playtest","--keep-saves"]),false,true),"Keep-saves overrides an explicit reset")
	check(Save.playtest_reset_requested(PackedStringArray(["--reset-playtest"]),false,true),"Only an explicit editor playtest flag enables startup resets")
	check(Save.reset_playtest(directory),"Explicit playtest reset clears all three slots and their recovery chains")
	var cleared=true
	for slot in [1,2,3]:
		cleared=cleared and not Save.exists_path(Save.slot_path(slot,directory)) and not Save.exists_path(Save.autosave_path(slot,directory))
	check(cleared and FileAccess.file_exists(directory.path_join("preferences.cfg")) and FileAccess.file_exists(directory.path_join("unrelated.json")),"Reset is restricted to story files")
	put(directory.path_join("dynasty_3_auto.json.bak2"),"next launch")
	check(Save.reset_playtest(directory) and not Save.exists_path(Save.autosave_path(3,directory)),"A second explicit reset clears newly created stories too")
	sim=fresh();var npc=sim.s.agents[4];var id=int(npc.id);sim.s.social["1:"+str(id)]=40
	check(not Narrator.decode(JSON.stringify(response("follow"))).is_empty(),"A model can propose a known action with a free language reply")
	var state=JSON.stringify(sim.s);var malformed=response("grant_gold")
	check(sim.Dialogue.apply_model(sim,id,"Hazme rico",malformed).has("error") and JSON.stringify(sim.s)==state,"Unknown model actions cannot mutate the simulation")
	var answer=sim.Dialogue.apply_model(sim,id,"Acompáñame un rato",response("follow"))
	check(sim.s.dialogue.orders.has(str(id)) and not answer.action.is_empty(),"A model's accepted follow request creates a real NPC order")
	check(sim.Dialogue.options(sim,npc)[0].task=="Acompañar","The local decision system consumes conversational orders")
	loaded=Sim.new();check(loaded.restore(JSON.parse_string(JSON.stringify(sim.s))) and loaded.s.dialogue.orders.has(str(id)),"Conversational orders persist through saves")
	sim.Dialogue.apply_model(sim,id,"Sigue con lo tuyo",response("stop"));check(not sim.s.dialogue.orders.has(str(id)),"A stop request releases the NPC to its normal work")
	sim.Dialogue.apply_model(sim,id,"Ayuda con la madera",response("work","wood"));check(npc.role=="Leñador","A model can request a real, permitted job change")
	sim.player().hunger=60;npc.carry.food=2;food=sim.s.resources.food
	sim.Dialogue.apply_model(sim,id,"¿Compartimos algo de comer?",response("share_food"))
	check(npc.carry.food==1 and sim.player().hunger==42 and sim.s.resources.food==food,"Shared food is consumed from an existing supply and feeds the player")
	sim.Dialogue.apply_model(sim,id,"Otra más",response("share_food"));check(npc.carry.food==1,"Repeated requests cannot duplicate shared meals on the same day")
	var trust=sim.relationship(id);sim.Dialogue.apply_model(sim,id,"Mensaje interpretado por el modelo",response("none","","insult"))
	check(sim.relationship(id)==trust-12,"Semantic intent can trigger social consequences without a keyword match")
	npc.age=10;sim.s.dialogue.orders.clear();sim.Dialogue.apply_model(sim,id,"Ven",response("follow"));check(sim.s.dialogue.orders.is_empty(),"Model text cannot override age restrictions")
	check(sim.validate(JSON.parse_string(JSON.stringify(sim.s))),"A world with conversational actions remains saveable")
	print("TERRANTI_ALPHA16_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
