extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Save=preload("res://scripts/save_store.gd")
const Planet=preload("res://scripts/planet.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func write(path: String,data):
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file==null:check(false,"Write fixture "+path);return
	file.store_string(JSON.stringify(data));file.close()
func run():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,59173)
	var directory="user://tests/recovery21_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var manual=Save.slot_path(1,directory);var auto=Save.autosave_path(1,directory)
	var data=sim.s.duplicate(true);data.saved_at=100;data.clan="Manual"
	write(manual,data)
	data.saved_at=200;data.clan="Recovered auto";write(auto+".bak",data)
	var info=Save.slot_summary(sim,1,directory)
	check(info.get("path","")==auto+".bak" and info.get("recovered",false),"Newer recoverable autosave wins over valid older manual")
	var restored=Sim.new();check(Save.load_slot(restored,1,directory) and restored.s.get("clan","")=="Recovered auto","Loading agrees with the slot preview")
	data.saved_at=300;data.clan="Interrupted write";write(manual+".tmp",data)
	check(Save.slot_summary(sim,1,directory).get("path","")==manual+".tmp","A newer verified temporary write is not ignored")
	write(manual+".tmp","corrupt")
	check(Save.slot_summary(sim,1,directory).get("path","")==auto+".bak","Invalid temporary write is skipped")
	write(auto+".bak","corrupt")
	check(Save.slot_summary(sim,1,directory).get("path","")==manual,"Valid manual remains available")
	write(manual,"corrupt");data.saved_at=250;data.clan="Second backup";write(auto+".bak2",data)
	check(Save.load_slot(restored,1,directory) and restored.s.get("clan","")=="Second backup","Secondary autosave backup alone is recoverable")
	check(not Save.load_file(restored,auto+".bak") and restored.s.get("clan","")=="Second backup","Explicit invalid backup does not replace the active story")
	check(Save.delete_slot(1,directory),"Fixtures cleaned without touching player saves")
	# A complete interrupted write is the most recent prior story.
	data.saved_at=100;data.clan="Older primary";write(manual,data)
	data.saved_at=300;data.clan="Recovered latest";write(manual+".tmp",data)
	check(Save.load_state(restored,manual) and restored.s.clan=="Recovered latest","Interrupted primary is loaded before the next write")
	restored.s.clan="New primary"
	check(Save.save_state(restored,manual),"Next save safely promotes the interrupted predecessor")
	check(Save.file_summary(sim,manual+".bak").get("clan","")=="Recovered latest","Latest interrupted story becomes first backup")
	check(Save.file_summary(sim,manual+".bak2").get("clan","")=="Older primary","Older primary remains as second backup")
	check(Save.delete_slot(1,directory),"Recovery fixtures cleaned")
	# A valid temporary without a primary must survive as a backup too.
	data.saved_at=400;data.clan="Only temporary";write(manual+".tmp",data)
	check(Save.save_state(sim,manual) and Save.file_summary(sim,manual+".bak").get("clan","")=="Only temporary","Sole interrupted story survives the next save")
	check(Save.delete_slot(1,directory),"Final recovery fixtures cleaned")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	var first=Planet.route(sim,"PRT");var key=sim.planet_network_key
	check(not first.is_empty() and not key.is_empty(),"Route cache initialized")
	check(Planet.route(sim,"PRT")==first and sim.planet_network_key==key,"Identical route queries reuse the same network key")
	check(sim.planet_network_cache.routes.has("PRT"),"Computed route is memoized")
	var altered=Planet.route(sim,"PRT");altered.path.clear();altered.km=0
	check(Planet.route(sim,"PRT")==first,"External mutation cannot corrupt the route cache")
	check(Planet.route(sim,"DEU").is_empty() and sim.planet_network_cache.routes.has("DEU"),"Unreachable destinations are memoized")
	var saved=sim.s.duplicate(true);Planet.frontier(sim)
	check(saved==sim.s and sim.planet_network_cache.routes.size()<=Planet.countries().size(),"Frontier cache is bounded and not serialized")
	sim.s.planet.regions.FRA.known=true
	check(Planet.route(sim,"DEU").get("path",[])==["ESP","FRA","DEU"] and sim.planet_network_key!=key,"Discovery invalidates the cached network")
	key=sim.planet_network_key;sim.s.era=1;Planet.route(sim,"PRT")
	check(sim.planet_network_key!=key,"Navigation advancement invalidates the cached network")
	print("TERRANTI_ALPHA21_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
