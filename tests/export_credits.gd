extends SceneTree
func _initialize():
	var file=FileAccess.open("res://licenses/Godot-MIT.txt",FileAccess.WRITE)
	file.store_string(Engine.get_license_text());file.close()
	file=FileAccess.open("res://licenses/Godot-third-party.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"components":Engine.get_copyright_info(),"licenses":Engine.get_license_info()},"  "));file.close()
	quit()
