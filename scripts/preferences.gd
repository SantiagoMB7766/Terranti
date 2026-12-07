extends RefCounted

const PATH="user://preferences.cfg"
var values={"eco":false,"large_text":false,"touch_controls":false,"reduced_motion":false,"auto_pause":true,"fullscreen":false,"local_model":"","local_external":false,"local_low_memory":false,"language":"es","advanced":false}

func load_settings():
	var config=ConfigFile.new()
	if config.load(PATH)!=OK:return
	for key in values:
		var value=config.get_value("player",key,values[key])
		if typeof(value)==typeof(values[key]):values[key]=value

func set_value(key: String, value):
	if not values.has(key) or typeof(value)!=typeof(values[key]) or values[key]==value:return
	values[key]=value
	var config=ConfigFile.new()
	for item in values:config.set_value("player",item,values[item])
	config.save(PATH)
