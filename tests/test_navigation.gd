extends SceneTree
var app
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func run():
	app=load("res://main.tscn").instantiate();root.add_child(app);app.smoke_mode=true;app.preferences.values.auto_pause=false;app.preferences.values.advanced=true
	app.sim.create("Clan","Aren",app.look,-3.7,40.4,1,20261125);app._play();app.paused=true
	app._open_tab("Pueblo");app._open_tab("Vida");app._select_person(5);app._context_back()
	check(app.current_tab=="Vida" and app.selected==0,"Back from a profile restores the previous panel")
	app._context_back();check(app.current_tab=="Pueblo","Repeated back traverses panel history")
	app._context_back();check(not app.context_panel.visible,"Back at the start returns to the map")
	app.paused=false;app._dialog("First");var first=app.modal;app._dialog("Second");app._modal_back()
	check(app.modal==first and app.modal.visible and app.paused,"Modal back restores the previous window without unpausing")
	app._close_dialog();check(not app.paused and app.modal_history.is_empty(),"Closing modal history restores the original running state")
	app._show_help();app._help_topic(0);check(app.modal.title=="Guerra y combate","The guide opens a dedicated war tutorial")
	app._modal_back();check(app.modal.title=="Guía del juego","A tutorial chapter returns to its index")
	app._close_dialog();app._appearance();check(app.modal.title=="Cambiar apariencia","Appearance is available for the controlled character")
	app._close_dialog();app._family_panel()
	check(app.sim.validate(app.sim.s),"Navigation and customization do not damage the saved world")
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--visual-output=") or DisplayServer.get_name()=="headless":continue
		var folder=arg.trim_prefix("--visual-output=");DirAccess.make_dir_recursive_absolute(folder)
		for size_value in [Vector2i(1360,850),Vector2i(720,1280)]:
			root.size=size_value;app._play();app.paused=true;app._open_tab("Familia")
			for frame in range(6):await process_frame
			await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(folder.path_join("family_%dx%d.png" % [size_value.x,size_value.y]))
			app._show_help();app._help_topic(0)
			for frame in range(6):await process_frame
			await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(folder.path_join("war_guide_%dx%d.png" % [size_value.x,size_value.y]));app._close_dialog()
		app.sim.s.era=3;app.sim.s.resources.wood=200;app.sim.Craft.add(app.sim,1,"tools",4);app.sim.Craft.add(app.sim,1,"grain",8);app.sim.generate_building("livestock_pen",25,27);app.sim.Caravan.upgrade(app.sim,"ox_cart")
		var npc=app.sim.s.agents[4];app.sim.Caravan.invite(app.sim,int(npc.id));npc.x=63;npc.y=22.5;app.sim.player().x=63.5;app.sim.player().y=22.5;app.sim.Districts.cross(app.sim,Vector2i(1,0));app.sim.player().x=32.5;app.sim.player().y=22.5;app.sim.Caravan.arrive(app.sim);app._sync_district(true)
		for frame in range(6):await process_frame
		await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(folder.path_join("ox_cart.png"))
	print("TERRANTI_NAVIGATION_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
