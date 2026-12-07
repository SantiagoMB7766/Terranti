extends SceneTree
var app
var checks=0
var failures=0
var output=""
var untranslated={}
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func settle():
	for i in range(5):await process_frame
func capture(name_value: String):
	if output.is_empty():return
	if DisplayServer.get_name()=="headless":
		check(false,"Visual capture needs a graphical display")
		return
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(not image.is_empty() and image.save_png(output.path_join(name_value+".png"))==OK,"Capture "+name_value)
func texts(node) -> Array:
	var result=[]
	if node is Button or node is Label:result.append(node.text)
	for child in node.get_children():result.append_array(texts(child))
	return result
func button_with_source(node,source: String) -> Button:
	if node is Button and node.get_meta("lang_text",{}).get("source","")==source:return node
	for child in node.get_children():
		var found=button_with_source(child,source)
		if found!=null:return found
	return null
func Language_text_absent(node,source: String) -> bool:
	return not app.Language.text(source) in texts(node)

func collect(node):
	if node.has_meta("lang_text"):
		var source=node.get_meta("lang_text").source
		if source.length()>6 and app.Language.text(source)==source and (" " in source or "ñ" in source):untranslated[source]=true
	for child in node.get_children():collect(child)
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--visual-output="):output=arg.trim_prefix("--visual-output=")
	if not output.is_empty():DirAccess.make_dir_recursive_absolute(output)
	var painter=preload("res://scripts/world_view.gd")
	var layers=[{"kind":"agent","y":20.0},{"kind":"animal","y":18.0},{"kind":"building","y":19.0}]
	layers.sort_custom(painter.depth_before)
	check(layers[0].kind=="animal" and layers[1].kind=="building" and layers[2].kind=="agent","Mixed world entities use the same depth order")
	var art=preload("res://scripts/building_art.gd")
	var fire_rect=art.world_rect("hearth",0,Vector2(20,23))
	check(painter.building_depth(23.0)==24.0 and fire_rect.end.y==24*28 and fire_rect.size.x==38.0,"Hearth is compact and its ground anchor matches its render depth")
	var near_fire=[{"kind":"agent","y":24.2},{"kind":"building","y":painter.building_depth(23.0)},{"kind":"agent","y":23.7}]
	near_fire.sort_custom(painter.depth_before)
	check(near_fire[1].kind=="building" and near_fire[2].y==24.2,"A person standing in front of the fire is drawn in front")
	check(painter.depth_before({"kind":"building","y":24.0},{"kind":"agent","y":24.0}),"A person on the same baseline remains visible")
	check(art.resolve("hearth",0)==art.resolve("hearth",0),"Hearth texture is cached")
	var tent_image=art.texture("tent",0).get_image();var store_image=art.texture("store",0).get_image()
	check(tent_image.get_data()!=store_image.get_data() and tent_image.get_pixel(24,33).a>0 and tent_image.get_pixel(1,1).a==0,"Early shelter and storage are distinct grounded sprites")
	check(art.resolve("tent",0)!=art.resolve("tent",6) and art.resolve("store",0)!=art.resolve("store",6),"Early buildings retain their later architectural variants")
	check(art.world_rect("tent",0,Vector2(20,23)).end.y==24*28 and art.world_rect("store",0,Vector2(20,23)).end.y==24*28,"Redrawn buildings retain the ground anchor")
	app=load("res://main.tscn").instantiate();app.smoke_mode=true;root.add_child(app);app.preferences.values.auto_pause=false;app.preferences.values.advanced=false;app.preferences.values.local_model=""
	for dimensions in [Vector2i(1360,850),Vector2i(720,1280),Vector2i(1280,720)]:
		root.size=dimensions;await settle()
		for locale in ["es","en"]:
			app.Language.use(locale);app._main_menu();await settle()
			check(("New story" if locale=="en" else "Nueva historia") in texts(app.shell),"Title uses "+locale+" at "+str(dimensions))
			var tall=dimensions.y>dimensions.x
			check(app.title_heading.horizontal_alignment==(HORIZONTAL_ALIGNMENT_CENTER if tall else HORIZONTAL_ALIGNMENT_LEFT),"Title alignment follows orientation "+locale+str(dimensions))
			check(not tall or absf(app.title_panel.get_global_rect().get_center().x-app.get_global_rect().get_center().x)<3.0,"Portrait title card is centered "+locale+str(dimensions))
			check(button_with_source(app.title_panel,"Nueva historia")!=null and button_with_source(app.title_panel,"Historias")!=null and button_with_source(app.title_panel,"Ajustes")!=null,"Title retains all entry points")
			await capture("simple_title_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.sim.create("Clan del Roble","Aren",app.look,-3.7,40.4,1,20261125);app._play();app.paused=true;await settle()
			check(app.bottom_buttons.size()==4,"A new story has four primary actions "+locale+str(dimensions))
			check(not app.resource_labels.knowledge.get_parent().get_parent().get_parent().visible,"Knowledge is hidden before the first steps "+locale+str(dimensions))
			check(absf(app.nav_panel.get_global_rect().get_center().x-app.get_global_rect().get_center().x)<3.0 and app.nav_panel.size.x<=620.5,"Floating navigation is centered and bounded")
			await capture("simple_village_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._menu();await settle();app.Language.refresh(app)
			check(button_with_source(app.modal,"Volver al juego")!=null and button_with_source(app.modal,"Guardar y continuar")!=null,"Pause menu retains immediate resume and save")
			await capture("minimal_pause_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._close_dialog();app.paused=true
			app._open_tab("Más");await settle();app.Language.refresh(app)
			check(button_with_source(app.side,"Habitantes y oficios")!=null and button_with_source(app.side,"Ajustes")!=null,"More menu exposes resident and settings navigation")
			check(Language_text_absent(app.side,"EXPLORACIÓN"),"Locked exploration does not leave an empty section")
			await capture("minimal_more_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._hide_context()
			var npc_id=int(app.sim.s.agents[4].id)
			app.preferences.values.local_external=false
			app._chat(npc_id);await settle()
			var chat_input=app.modal.find_child("ChatInput",true,false)
			check(chat_input is LineEdit and chat_input.editable,"Native chat input is available without Ollama")
			if chat_input is LineEdit:
				chat_input.text="¿En qué trabajas?" if locale=="es" else "What is your job?"
				chat_input.text_submitted.emit(chat_input.text)
				await settle()
				var transcript=app.sim.s.dialogue.threads.get(str(npc_id),[])
				check(transcript.size()==2 and transcript.back().who=="npc" and chat_input.text.is_empty(),"Native chat sends and renders a single completed exchange")
				chat_input.text="Cuéntame más" if locale=="es" else "Tell me more"
				button_with_source(app.modal,"Enviar").pressed.emit()
				await settle()
				check(app.sim.s.dialogue.threads[str(npc_id)].size()==4,"Send button completes a second exchange")
			await capture("native_chat_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._close_dialog();app.paused=true;await settle()
			var player=app.sim.player();var origin=Vector2(player.x,player.y)
			player.x=20.5;player.y=24.2;app.world.camera=Vector2(20.5,24.0);app.world.follow=false
			await settle()
			await capture("hearth_depth_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.world.set_zoom(2.0,app.world.size*0.5);app.world.camera=Vector2(20.5,23.0)
			await settle()
			await capture("early_settlement_detail_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.world.set_zoom(1.35,app.world.size*0.5)
			player.x=origin.x;player.y=origin.y;app.world.follow=true
			app._open_tab("Pueblo");await settle()
			var residents_button=button_with_source(app.side,"Conocer a los habitantes")
			check(residents_button!=null,"First steps offer the residents list")
			if residents_button!=null:residents_button.pressed.emit()
			check(app.current_tab=="Habitantes" and button_with_source(app.side,"Conocer a los habitantes")==null,"Residents replaces the village introduction instead of appending to it")
			app._context_back()
			check(app.current_tab=="Pueblo","Back returns to the village introduction")
			app._hide_context()
			app._open_tab("Vida");await settle();app.Language.refresh(app)
			check(("Fish" if locale=="en" else "Pescar") in texts(app.side),"Fishing is directly available "+locale+str(dimensions))
			var drawer=app.context_panel.get_global_rect()
			var dock=app.nav_panel.get_global_rect()
			check(drawer.end.y<=dock.position.y+1.0,"Context never covers the primary dock "+locale+str(dimensions))
			if tall:
				check(absf(drawer.get_center().x-app.get_global_rect().get_center().x)<3.0 and drawer.size.x>=500.0,"Portrait drawer is centered and wider "+locale+str(dimensions))
				check(drawer.position.y>=app.size.y*0.4,"Portrait keeps the upper world visible "+locale+str(dimensions))
				app._notify("Prueba de aviso")
				await settle()
				check(app.toast_panel.get_global_rect().end.y<=drawer.position.y+1.0,"Portrait notice does not cover context actions "+locale+str(dimensions))
				app.toast_panel.hide();app.toast_time=0.0
			if locale=="en":collect(app)
			await capture("simple_character_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._open_tab("Más");app._open_tab("Ejército")
			check(app.current_tab=="Más","Early military navigation explains its unlock instead of opening "+locale+str(dimensions))
			app._select_person(5);await settle();app.Language.refresh(app)
			check(("View full profile" if locale=="en" else "Ver perfil completo") in texts(app.side) and texts(app.side).size()<12,"Resident profiles show a short summary first "+locale+str(dimensions))
			await capture("simple_resident_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.profile_expanded=true;app._world_person(6)
			check(not app.profile_expanded,"Selecting a different world resident starts in summary mode")
			app._context_back()
			check(app.selected==5 and app.profile_expanded,"Back restores the previous expanded profile")
			app._hide_context();app.world.set_zoom(0.3,app.world.size*0.5);await settle()
			check(app.world.zoom<0.6 and app.sim.s.districts.cells.is_empty(),"Regional zoom reveals an overview without creating undiscovered areas "+locale+str(dimensions))
			await capture("regional_zoom_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.world.set_zoom(1.15,app.world.size*0.5);app.world.attach(app.sim);app.world._process(0.016)
			app.sim.move_player(Vector2.RIGHT,0.08);app.world._process(0.016)
			check(app.world.motion[int(app.sim.s.player)].facing=="right","Walking updates facing direction "+locale+str(dimensions))
			app.sim.move_player(Vector2.UP,0.08);app.world._process(0.016)
			check(app.world.motion[int(app.sim.s.player)].facing=="up","Turning updates facing direction "+locale+str(dimensions))
			app.sim.s.era=2;app.sim.Civ.ensure(app.sim);app.sim.generate_building("farm",23,27);app.world.attach(app.sim);app.world.camera=Vector2(22,26);await settle()
			await capture("crop_beds_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.sim.player().x=23.5;app.sim.player().y=27.5;app.sim.player().energy=100.0;app.sim.player().work_period=-1
			app._world_building(int(app.sim.s.buildings.back().id));await settle();app.Language.refresh(app)
			var farm_button=button_with_source(app.side,"Trabajar este campo")
			check(farm_button!=null and farm_button.text==("Work this field" if locale=="en" else "Trabajar este campo"),"Field card exposes translated manual farming")
			check(app.context_title.text==("Field" if locale=="en" else "Cultivo"),"Field title is translated")
			check(("Produces food and grain with farmers." if locale=="en" else "Produce alimentos y grano con agricultores.") in texts(app.side),"Field description is translated")
			if farm_button!=null:farm_button.pressed.emit()
			check(app.sim.s.manual_action.get("job","")=="farm" and app.sim.Manual.tool(app.sim,app.sim.player())=="farm","Field button starts actual cultivation")
			app.world.follow=false;app.world.camera=Vector2(23.5,27.5);await settle()
			await capture("personal_farming_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app.sim.Manual.cancel(app.sim);app._hide_context()
			app.sim.generate_building("livestock_pen",28,27);app.sim.Craft.set_herd(app.sim,1,6)
			app.world.attach(app.sim);app.world.follow=false;app.world.camera=Vector2(28.5,27.5)
			app._world_building(int(app.sim.s.buildings.back().id));await settle();app.Language.refresh(app)
			check(("This pen: 6 / 8 animals" if locale=="en" else "Este cercado: 6 / 8 animales") in texts(app.side),"Pen card reflects visible occupancy "+locale+str(dimensions))
			await capture("livestock_pen_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._hide_context()
			app.sim.player().x=30.5;app.sim.player().y=18.5;app.sim.player().work_period=-1;app.sim.Manual.start(app.sim,"fish");app.world.camera=Vector2(30,19);app.world.follow=false;await settle()
			await capture("fishing_%s_%dx%d" % [locale,dimensions.x,dimensions.y]);app.sim.Manual.tick(app.sim,6)
			app._settings();await settle();app.Language.refresh(app)
			check(app.world.background_idle and app.paused,"Modal pauses and throttles the background world "+locale+str(dimensions))
			var background_clock=app.world.clock
			app.world._process(0.25)
			check(app.world.clock==background_clock,"Background world animation work stops while modal is open")
			check(app.modal.size.x<=dimensions.x and app.modal.size.y<=dimensions.y,"Language and local-model settings fit "+locale+str(dimensions))
			if locale=="en":collect(app)
			await capture("simple_settings_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			var conversation_settings=button_with_source(app.modal,"Configurar conversaciones")
			check(conversation_settings!=null and conversation_settings.get_global_rect().position.y<100,"Conversation configuration is visible at the top of settings")
			if conversation_settings!=null:conversation_settings.pressed.emit()
			await settle();app.Language.refresh(app)
			check(button_with_source(app.modal,"Buscar modelos instalados")!=null and button_with_source(app.modal,"Preparar y probar modelo")!=null,"Dedicated AI settings retain model discovery and preparation")
			await capture("minimal_ai_settings_%s_%dx%d" % [locale,dimensions.x,dimensions.y]);app._close_dialog()
			check(not app.world.background_idle,"Closing the modal resumes normal world rendering "+locale+str(dimensions))
			# Use the real journey and census instead of fake interface records.
			app._notify("Aviso de la historia anterior")
			app.sim.create("Clan del Roble","Aren",app.look,-3.7,40.4,1,59173);app._play();app.paused=true
			check(not app.toast_panel.visible and app.toast_time==0.0 and app.toast.text.is_empty(),"A new story clears previous notifications")
			app.sim.s.planet.regions.PRT.known=true;app.sim.s.planet.regions.PRT.clans[0].status="peace"
			var visit=app.sim.Districts.Visit
			var prior_budget=app.sim.s.duplicate(true)
			app._foreign_plan("PRT",0);await settle();app.Language.refresh(app)
			var choices=true
			for days in visit.STAY_OPTIONS:
				var plan=visit.plan(app.sim,"PRT",0,days)
				var source="%d días de estancia · %d raciones" % [days,int(plan.food)]
				var choice=button_with_source(app.modal,source)
				var expected=("%d days at destination · %d rations" if locale=="en" else "%d días de estancia · %d raciones") % [days,int(plan.food)]
				if choice==null or choice.text!=expected:choices=false
			check(choices,"All three provision choices are translated "+locale+str(dimensions))
			check(app.sim.s==prior_budget,"Opening the provision planner is read-only")
			if locale=="en":
				check(app.Language.text("8 días de estancia · 20 raciones")=="8 days at destination · 20 rations","Specific numeric template wins over generic string template")
				check(app.Language.text("Aren · 20 raciones")=="Aren · 20 rations","Generic template still translates unknown names")
			check(app.modal.size.x<=dimensions.x and app.modal.size.y<=dimensions.y,"Expedition planner fits the viewport")
			await capture("expedition_plan_%s_%dx%d" % [locale,dimensions.x,dimensions.y]);app._close_dialog()
			var departed=visit.depart(app.sim,"PRT",0)
			check(visit.active(app.sim),"Visual fixture starts a foreign visit "+departed)
			if not visit.active(app.sim):continue
			visit.tick(app.sim,float(visit.state(app.sim).remaining)+1)
			var provision_stock=float(app.sim.s.districts.bag.food)
			app.sim.s.districts.bag.food=0.0
			var warning_snapshot=app.sim.s.duplicate(true)
			app._foreign_journey();await settle();app.Language.refresh(app)
			var supply=visit.supply_report(app.sim)
			var warning=("Short by %.1f rations. The party may go hungry." if locale=="en" else "Faltan %.1f raciones. El grupo podría pasar hambre.") % supply.shortfall
			check(warning in texts(app.modal) and app.sim.s==warning_snapshot,"Insufficient supplies show a translated warning without changing state")
			var return_button=button_with_source(app.modal,"Emprender regreso")
			check(return_button!=null and not return_button.disabled,"Low rations never disable returning home")
			var rest_button=button_with_source(app.modal,"Descansar junto a la hoguera")
			check(rest_button!=null and rest_button.disabled,"Empty provisions disable rest but not retreat")
			await capture("expedition_shortfall_%s_%dx%d" % [locale,dimensions.x,dimensions.y]);app._close_dialog()
			app.sim.s.districts.bag.food=provision_stock
			var resident=visit.layout(app.sim).residents[0]
			var id=int(resident.person[0]);var point=visit.position(app.sim,resident)
			app.sim.player().x=point.x;app.sim.player().y=point.y
			app.world.attach(app.sim);await settle()
			app._foreign_resident(id);await settle();app.Language.refresh(app)
			var face=app.modal.find_child("ForeignPortrait",true,false) if is_instance_valid(app.modal) else null
			check(face is TextureRect and face.texture!=null,"Foreign resident card has a cached portrait")
			await capture("foreign_resident_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			var before_economy=visit.host(app.sim).duplicate(true)
			app._foreign_economy();await settle();app.Language.refresh(app)
			check(("NEXT DAY FORECAST" if locale=="en" else "PREVISIÓN DEL PRÓXIMO DÍA") in texts(app.modal),"Foreign economic forecast is accessible and translated")
			check(("%s: %d" % ["Population" if locale=="en" else "Población",int(visit.host(app.sim).population)]) in texts(app.modal),"Foreign economy population is translated")
			check(visit.host(app.sim)==before_economy,"Opening the forecast does not change stocks or census")
			await capture("foreign_economy_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._modal_back();await settle()
			check(is_instance_valid(app.modal) and app.modal.find_child("ForeignPortrait",true,false)!=null,"Economic forecast returns to resident card")
			app._foreign_chat(id);await settle();app.Language.refresh(app)
			face=app.modal.find_child("ForeignPortrait",true,false) if is_instance_valid(app.modal) else null
			check(face is TextureRect and face.texture!=null,"Foreign dialogue has the same resident identity header")
			check(button_with_source(app.modal,"Cerrar conversación")!=null,"Closing conversation is distinct from returning to resident card")
			var profile=app.ForeignDialogue.profile(app.sim,id)
			var lean_profile=app.ForeignDialogue.profile(app.sim,id,false,false)
			check(lean_profile.family.is_empty() and not profile.family.is_empty(),"Unrelated native dialogue can omit genealogy")
			var without_family=profile.duplicate();without_family.erase("family");lean_profile.erase("family")
			check(lean_profile==without_family,"Lean profiles preserve all non-family context")
			var age_line="%d años · %s" % [int(profile.age),profile.clan]
			check(age_line in texts(app.modal) if locale=="es" else app.Language.text(age_line) in texts(app.modal) and app.Language.text(age_line)!=age_line,"Foreign resident age is translated with original clan name")
			var foreign_input=app.modal.find_child("ChatInput",true,false)
			if foreign_input is LineEdit:
				var prior=app.ForeignDialogue.history(app.sim,id).size()
				foreign_input.text="Hola" if locale=="es" else "Hello"
				foreign_input.text_submitted.emit(foreign_input.text)
				await settle()
				check(app.ForeignDialogue.history(app.sim,id).size()==mini(prior+2,8) and foreign_input.text.is_empty(),"Foreign native chat sends without a local model")
			else:check(false,"Foreign chat input exists")
			await capture("foreign_chat_%s_%dx%d" % [locale,dimensions.x,dimensions.y])
			app._modal_back();await settle()
			check(is_instance_valid(app.modal) and app.modal.find_child("ForeignPortrait",true,false)!=null,"Back restores foreign resident card")
			app._close_dialog()
	var file=FileAccess.open("user://tests/english_ui_review.json",FileAccess.WRITE);file.store_string(JSON.stringify(untranslated.keys()));file.close()
	app.Language.use("es")
	print("TERRANTI_PRESENTATION_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
