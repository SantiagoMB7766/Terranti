extends SceneTree

var checks=0
var failures=0
var app
var output=""

func _initialize():call_deferred("run")

func check(value: bool, label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)

func settle():
	for i in range(8):await process_frame

func capture(label: String):
	if output.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(label+".png"))

func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--visual-output="):output=arg.trim_prefix("--visual-output=")
	if not output.is_empty():DirAccess.make_dir_recursive_absolute(output)
	app=load("res://main.tscn").instantiate();root.add_child(app);app.smoke_mode=true
	app.preferences.values.auto_pause=false
	app.preferences.values.local_model=""
	app.preferences.values.advanced=true
	app.preferences.values.language="es"
	app.Language.use("es")
	for dimensions in [Vector2i(1360,850),Vector2i(1024,768),Vector2i(1920,1080),Vector2i(720,1280),Vector2i(1280,720)]:
		root.size=dimensions;await settle();app._main_menu();await settle()
		await capture("title_%dx%d" % [dimensions.x,dimensions.y])
		app._creator();await settle()
		check(app.creator_right.get_global_rect().end.x<=app.size.x+1,"Creator fits width %s" % dimensions)
		var origin_map=app.map
		var chosen_before=origin_map.chosen
		var finger=InputEventScreenTouch.new();finger.index=0;finger.position=Vector2(100,100);finger.pressed=true;origin_map._gui_input(finger)
		var finger2=InputEventScreenTouch.new();finger2.index=1;finger2.position=Vector2(200,100);finger2.pressed=true;origin_map._gui_input(finger2)
		var map_pinch=InputEventScreenDrag.new();map_pinch.index=1;map_pinch.position=Vector2(260,100);origin_map._gui_input(map_pinch)
		finger2.pressed=false;origin_map._gui_input(finger2);finger.pressed=false;origin_map._gui_input(finger)
		check(origin_map.zoom>1 and origin_map.chosen==chosen_before,"Origin map pinch preserves chosen location %s" % dimensions)
		origin_map.reset_view()
		await capture("creator_%dx%d" % [dimensions.x,dimensions.y])
		app.sim.create("Clan del Roble","Aren",app.look,-3.7,40.4,1,20261125)
		app._play();app.paused=true;await settle()
		check(app.header_panel.get_global_rect().end.x<=app.size.x+1,"Resources fit %s" % dimensions)
		check(app.nav_panel.get_global_rect().end.x<=app.size.x+1,"Navigation fits %s" % dimensions)
		check(app.nav_panel.get_global_rect().end.y<=app.size.y+1,"Navigation stays on screen %s" % dimensions)
		await capture("village_%dx%d" % [dimensions.x,dimensions.y])
		app._open_tab("Construir");await settle()
		check(app.context_panel.position.y>=app.header_panel.get_global_rect().end.y,"Drawer clears resources %s" % dimensions)
		check(app.context_panel.get_global_rect().end.y<=app.nav_panel.position.y,"Drawer clears navigation %s" % dimensions)
		await capture("build_%dx%d" % [dimensions.x,dimensions.y])
		app._open_tab("Civilización");await settle()
		check(app.context_title.text=="Civilización","Civilization panel opens %s" % dimensions)
		await capture("civilization_%dx%d" % [dimensions.x,dimensions.y])
		app._open_tab("Taller");await settle()
		check(app.context_title.text=="Taller","Crafting panel opens %s" % dimensions)
		await capture("crafting_%dx%d" % [dimensions.x,dimensions.y])
		app._open_tab("Servicios");await settle()
		check(app.context_title.text=="Servicios","Service panel opens %s" % dimensions)
		await capture("services_%dx%d" % [dimensions.x,dimensions.y])
		app._research_tree();await settle()
		check(app.modal.size.x<=app.size.x and app.modal.size.y<=app.size.y,"Research tree fits %s" % dimensions)
		await capture("research_%dx%d" % [dimensions.x,dimensions.y])
		var tree=_find_research(app.modal);var picks=[0];tree.picked.connect(func(_key):picks[0]+=1)
		var down=InputEventMouseButton.new();down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;down.position=Vector2(60,60);tree._gui_input(down)
		var pan_tree=InputEventMouseMotion.new();pan_tree.position=Vector2(-40,60);tree._gui_input(pan_tree);down.pressed=false;down.position=pan_tree.position;tree._gui_input(down)
		check(tree.get_parent().scroll_horizontal>0 and picks[0]==0,"Dragging research pans without purchasing %s" % dimensions)
		tree.get_parent().scroll_horizontal=0;await settle()
		down.position=tree.boxes["stoneworking"].get_center();down.pressed=true;tree._gui_input(down);down.pressed=false;tree._gui_input(down);await settle()
		check(app.modal.title=="Talla de piedra","Selecting research opens its costs and prerequisites %s" % dimensions)
		app._close_dialog()
		app._planet();await settle()
		check(app.modal.size.x<=app.size.x and app.modal.size.y<=app.size.y,"World atlas fits %s" % dimensions)
		await capture("planet_%dx%d" % [dimensions.x,dimensions.y]);app._close_dialog()
		app._districts();await settle()
		check(app.modal.size.x<=app.size.x and app.modal.size.y<=app.size.y,"Comarca paths fit %s" % dimensions)
		await capture("districts_home_%dx%d" % [dimensions.x,dimensions.y]);app._close_dialog()
		app.sim.player().x=63.5;app.sim.player().y=22.5
		app.sim.Districts.cross(app.sim,Vector2i(1,0));app._sync_district()
		app.sim.player().x=32.5;app.sim.player().y=22.5;app.sim.s.districts.bag.wood=6;app.sim.Districts.camp(app.sim);app._sync_district(true);await settle()
		check(app.world.simulation.visible_agents().size()==1 and app.world.ground!=null,"Outdoor viewport shows the original traveller %s" % dimensions)
		await capture("outskirts_%dx%d" % [dimensions.x,dimensions.y])
		app.paused=false;app._districts();await settle()
		check(app.modal.size.x<=app.size.x and app.modal.size.y<=app.size.y,"Travel pack fits %s" % dimensions)
		await capture("districts_pack_%dx%d" % [dimensions.x,dimensions.y])
		app._exit_to(Vector2i(-1,0))
		check(not app.walk_route.is_empty() and app.pending_exit==Vector2i(-1,0),"A compass action schedules a physical walk %s" % dimensions)
		for step in range(2000):
			app._advance_walk(0.08)
			if not app.sim.Districts.outside(app.sim):break
		check(not app.sim.Districts.outside(app.sim) and app.district_view_key=="0:0","Walking the exit restores the original village viewport %s" % dimensions)
		app.paused=true
		app._chat(2);await settle()
		check(app.modal.visible,"Written conversation opens %s" % dimensions)
		var edit=_find_input(app.modal)
		edit.text="¿En qué trabajas?";edit.text_submitted.emit(edit.text);await settle()
		check(app.sim.s.dialogue.threads.get("2",[]).size()==2,"Typed text produces a resident reply %s" % dimensions)
		await capture("chat_%dx%d" % [dimensions.x,dimensions.y]);app._close_dialog()
		app._settings();await settle()
		check(app.modal.size.x<=app.size.x and app.modal.size.y<=app.size.y,"Settings fit %s" % dimensions)
		app._dialog("Nested menu");app._close_dialog()
		check(app.paused,"Replacing a dialog preserves pause")
		app._hide_context();app._set_guide(false)
		# Pinch zoom must not emit a tap or schedule a walk when either finger lifts.
		var first=InputEventScreenTouch.new();first.index=0;first.position=Vector2(250,400);first.pressed=true;app.world._gui_input(first)
		var second=InputEventScreenTouch.new();second.index=1;second.position=Vector2(350,400);second.pressed=true;app.world._gui_input(second)
		var before_zoom=app.world.zoom
		var pinch=InputEventScreenDrag.new();pinch.index=1;pinch.position=Vector2(400,400);app.world._gui_input(pinch)
		second.pressed=false;app.world._gui_input(second);first.pressed=false;app.world._gui_input(first)
		check(app.world.zoom>before_zoom and app.walk_route.is_empty(),"Pinch zoom preserves tap semantics %s" % dimensions)
		var w=app.world
		w.follow=false
		var original=w.camera
		var touch=InputEventScreenTouch.new();touch.index=0;touch.position=Vector2(300,380);touch.pressed=true;w._gui_input(touch)
		var drag=InputEventScreenDrag.new();drag.index=0;drag.position=Vector2(360,380);w._gui_input(drag)
		touch.position=drag.position;touch.pressed=false;w._gui_input(touch)
		check(w.camera.distance_to(original)>0.1 and app.walk_route.is_empty(),"Touch drag pans without walking %s" % dimensions)
		# Local map coordinates must survive both aspect ratios and scale transforms.
		var point=Vector2(30,20)
		var screen=(point-w.camera)*28*w.zoom+w._focus_point()
		check(w.world_position(screen).distance_to(point)<0.001,"Map coordinates roundtrip %s" % dimensions)
	app.sim.s.era=5
	app.sim.s.resources.wood=1000;app.sim.s.resources.stone=1000
	for kind in ["pottery_kiln","granary","smelter","forge"]:
		var placed=false
		for y in range(17,31):
			for x in range(11,34):
				if app.sim.placement_error(kind,Vector2(x,y)).is_empty():app.sim.generate_building(kind,x,y,int(app.sim.s.house));placed=true;break
			if placed:break
	app._play();app.paused=true;app._open_tab("Taller");await settle();await capture("metal_workshops")
	app.sim.s.era=9
	app.sim.s.civilization.technologies.append("electricity")
	app.sim.s.resources.wood=1000;app.sim.s.resources.stone=1000
	for kind in ["firepost","prison","infirmary","laboratory"]:
		var placed=false
		for y in range(17,31):
			for x in range(11,34):
				if app.sim.placement_error(kind,Vector2(x,y)).is_empty():
					app.sim.generate_building(kind,x,y,int(app.sim.s.house));placed=true;break
			if placed:break
	app._play();app.paused=true;await settle();await capture("modern_village")
	app.sim.player().children=[]
	for a in app.sim.s.agents:
		if a.parents.has(int(app.sim.s.player)):a.parents=[]
	app.sim.player().health=0;app.sim._cleanup();app._process(0)
	await settle()
	check(app.game_over_shown and app.paused and is_instance_valid(app.modal),"Lineage ending opens a paused final chronicle")
	await capture("lineage_end")
	app._close_dialog()
	app.sim.s.game_over=false;app.sim.player().health=100;app.game_over_shown=false
	root.content_scale_factor=1.13;app._screen_changed();await settle();app._responsive_play();await settle()
	check(app.header_panel.get_global_rect().end.x<=app.size.x+1,"Large text keeps resource bar on screen")
	check(app.nav_panel.get_global_rect().end.x<=app.size.x+1,"Large text keeps navigation on screen")
	app.paused=false;app._dialog("First");app._dialog("Second");app._close_dialog()
	check(not app.paused,"Nested menus restore a previously running game")
	root.content_scale_factor=1.0
	print("TERRANTI_INTERFACE_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)

func _find_input(node):
	if node is LineEdit:return node
	for child in node.get_children():
		var found=_find_input(child)
		if found!=null:return found
	return null

func _find_research(node):
	if node.get_script()!=null and node.get_script().resource_path.ends_with("/research_tree.gd"):return node
	for child in node.get_children():
		var found=_find_research(child)
		if found!=null:return found
	return null
