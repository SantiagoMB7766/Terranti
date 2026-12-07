extends Control

const Language=preload("res://scripts/language.gd")
const Journey=preload("res://scripts/journey.gd")
const Districts=preload("res://scripts/districts.gd")
const Research=preload("res://scripts/research.gd")
const ResearchTree=preload("res://scripts/research_tree.gd")
const Manual=preload("res://scripts/manual_work.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Planet=preload("res://scripts/planet.gd")
const ForeignDialogue=preload("res://scripts/foreign_dialogue.gd")
const Dialogue=preload("res://scripts/social_dialogue.gd")
const Fauna=preload("res://scripts/fauna.gd")
const Guide=preload("res://scripts/player_guide.gd")
const Narrator=preload("res://scripts/local_narrator.gd")

const Catalog=preload("res://scripts/history_catalog.gd")
const Craft=preload("res://scripts/crafting.gd")
const ItemIcons=preload("res://scripts/item_icons.gd")
const Civ=preload("res://scripts/civilization.gd")
const Society=preload("res://scripts/society.gd")
const BuildingArt=preload("res://scripts/building_art.gd")
const Preferences=preload("res://scripts/preferences.gd")
const CitizenMind = preload("res://scripts/citizen_mind.gd")

const Sim = preload("res://scripts/simulation.gd")
const Portrait = preload("res://scripts/portrait.gd")
const Geo = preload("res://scripts/geography.gd")
const Save = preload("res://scripts/save_store.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const WorldView = preload("res://scripts/world_view.gd")
const SettlementLayout=preload("res://scripts/settlement_layout.gd")
const SettlementPreview=preload("res://scripts/settlement_preview.gd")
const GOLD = Color("f0ce85")
const TEXT = Color("eee7d6")
const MUTED = Color("bdc4b5")
const PANEL = Color("24352e")
const BG = Color("182922")
var sim = Sim.new()
var shell: Control
var title_layout: VBoxContainer
var title_panel: PanelContainer
var title_heading: Label
var title_tagline: Label
var toast: Label
var toast_time = 0.0
var mode = "title"
var look = {"skin":1,"hair":0,"style":0,"beard":0,"cloth":0,"gender":0,"eyes":0,"accessory":0}
var chosen = Vector2(-3.7,40.4)
var clan_input: LineEdit
var name_input: LineEdit
var difficulty_input: OptionButton
var slot_input: OptionButton
var save_slot=1
var portrait: TextureRect
var beard_select: OptionButton
var palette_buttons=[]
var geo_label: Label
var map: Control
var world: Control
var side: VBoxContainer
var hud: Label
var clock_label: Label
var pause_button: Button
var council_button: Button
var current_tab = "Pueblo"
var selected = 0
var paused = false
var speed = 1.0
var month_clock = 0.0
var step_clock = 0.0
var autosave_dirty = false
var ui_clock = 0.0
var save_clock = 0.0
var action_cooldown = 0.0
var modal: Window
var pending_modal_pause = false
var smoke_mode=false
var context_panel: PanelContainer
var context_title: Label
var context_scroll: ScrollContainer
var bottom_buttons={}
var resource_labels={}
var portrait_hud: TextureRect
var player_status: Label
var hud_hint: Label
var guide_panel: PanelContainer
var guide_text: Label
var guide_progress: Label
var guide_action: Button
var toast_panel: PanelContainer
var show_locked_buildings=false
var selected_building=0
var walk_route: Array[Vector2] = []
var walk_actor=0
var pending_work=""
var selected_resource=""
var resource_point=Vector2.ZERO
var era_label: Label
var preferences=Preferences.new()
var header_panel: PanelContainer
var header_row: HBoxContainer
var header_column: VBoxContainer
var resource_row: HBoxContainer
var nav_panel: PanelContainer
var nav_grid: GridContainer
var hint_panel: PanelContainer
var touch_bar: HBoxContainer
var save_status: Label
var compact_layout=false
var creator_body: BoxContainer
var creator_map_panel: PanelContainer
var creator_right: PanelContainer
var creator_form_scroll: ScrollContainer
var last_save_text=""
var focus_was_running=false
var alert_kind=""
var alert_button: Button
var profile_stamp=""
var profile_expanded=false
var context_history=[]
var modal_history=[]
var game_over_shown=false
var district_view_key=""
var pending_exit=Vector2i.ZERO
var pending_hunt=0
var pending_tame=0
var language_clock=0.0

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	preferences.load_settings()
	Language.use(str(preferences.values.language))
	# This policy is temporary, for alpha testing only.
	smoke_mode=smoke_mode or "--smoke-ui" in OS.get_cmdline_user_args()
	var fresh_start=smoke_mode or "--keep-saves" in OS.get_cmdline_user_args() or Save.reset_playtest()
	
	Engine.max_fps=30 if preferences.values.eco else 60
	get_tree().root.content_scale_factor=1.13 if preferences.values.large_text else 1.0
	get_tree().root.size_changed.connect(_screen_changed)
	_screen_changed()
	if preferences.values.fullscreen and DisplayServer.get_name()!="headless":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_tree().auto_accept_quit=false
	var theme_asset=Theme.new()
	theme_asset.default_font=preload("res://assets/body.ttf")
	theme_asset.default_font_size=16
	for type in ["Button","OptionButton","LineEdit"]:
		theme_asset.set_stylebox("normal",type,_style(Color("34493d"),Color("607261"),3))
		theme_asset.set_stylebox("hover",type,_style(Color("506440"),GOLD.darkened(0.3),7))
		theme_asset.set_stylebox("pressed",type,_style(Color("263c2d"),GOLD,7))
		theme_asset.set_color("font_color",type,TEXT)
		theme_asset.set_color("font_hover_color",type,GOLD)
		theme_asset.set_stylebox("focus",type,_style(Color(0,0,0,0),GOLD,3))
	theme_asset.set_stylebox("panel","PanelContainer",_style(PANEL,Color("617363"),4))
	theme_asset.set_stylebox("disabled","Button",_style(Color("29352b"),Color("435141"),7))
	theme_asset.set_color("font_disabled_color","Button",Color("a2a799"))
	theme_asset.set_stylebox("background","ProgressBar",_style(Color("182820"),Color("4d6149"),4))
	theme_asset.set_stylebox("fill","ProgressBar",_style(Color("93b66c"),Color("b4ce83"),4))
	theme_asset.set_color("font_color","Label",TEXT)
	theme_asset.set_color("font_color","CheckButton",TEXT)
	theme_asset.set_stylebox("normal","LineEdit",_style(Color("122218"),Color("45583c"),6))
	theme=theme_asset
	var backdrop=ColorRect.new();backdrop.color=BG;backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(backdrop)
	shell=Control.new();shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(shell)
	toast_panel=PanelContainer.new();add_child(toast_panel);toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel",_style(Color("26382c"),GOLD.darkened(0.35),9))
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM);toast_panel.offset_left=-300;toast_panel.offset_right=300;toast_panel.offset_top=-160;toast_panel.offset_bottom=-103
	toast=Label.new();toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;toast.add_theme_font_size_override("font_size",14);toast.add_theme_color_override("font_color",GOLD);toast.mouse_filter=Control.MOUSE_FILTER_IGNORE;toast_panel.add_child(toast);toast_panel.hide()
	_main_menu()
	if not fresh_start:_notify(Save.last_error)
	if "--smoke-ui" in OS.get_cmdline_user_args():
		smoke_mode=true;preferences.values.advanced=true
		await get_tree().process_frame
		_creator()
		_change_gender(1)
		await get_tree().process_frame
		sim.create("Clan de Prueba","Aren",look,-3.7,40.4,1,20261124)
		_play()
		await get_tree().process_frame
		for tab in ["Ejército","Familia","Vecinos","Historia","Economía","Vida","Pueblo","Habitantes","Construir"]:
			_open_tab(tab)
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		if world.size.x < size.x-2 or world.size.y < size.y-2 or pause_button.size.x<70 or pause_button.size.y>60:
			printerr("FAIL: HUD or world layout is invalid");get_tree().quit(1);return
		_select_person(int(sim.s.agents[4].id))
		await get_tree().process_frame
		if selected!=int(sim.s.agents[4].id):printerr("FAIL: AI resident profile");get_tree().quit(1);return
		_hide_context()
		if context_panel.visible:printerr("FAIL: Context drawer did not close");get_tree().quit(1);return
		_world_building(int(sim.s.buildings[0].id))
		await get_tree().process_frame
		if not context_panel.visible or selected_building==0:printerr("FAIL: Building selection");get_tree().quit(1);return
		_hide_context();_begin_build("tent")
		if world.placing!="tent":printerr("FAIL: Build tool");get_tree().quit(1);return
		world.placing=""
		var hero=sim.player();var origin=Vector2(hero.x,hero.y)
		var dest=Vector2(Vector2i(origin.floor())+Vector2i(1,0))+Vector2(0.5,0.5)
		if not _walk_to(dest):printerr("FAIL: Click movement route");get_tree().quit(1);return
		for i in range(60):_advance_walk(0.05)
		if Vector2(hero.x,hero.y).distance_to(dest)>0.1:printerr("FAIL: Click movement completion");get_tree().quit(1);return
		_world_resource("wood",Vector2(15.5,18.5))
		await get_tree().process_frame
		if selected_resource!="wood" or not context_panel.visible:printerr("FAIL: Resource selection");get_tree().quit(1);return
		_hide_context()
		_set_guide(false)
		if guide_panel.visible:printerr("FAIL: Guide dismiss");get_tree().quit(1);return
		_set_guide(true)
		if not guide_panel.visible or sim.guide_count()<1:printerr("FAIL: Guide movement progress");get_tree().quit(1);return
		print("TERRANTI_UI_SMOKE_DONE")
		get_tree().quit()

func _style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var style=StyleBoxFlat.new()
	style.bg_color=bg;style.border_color=border
	style.set_border_width_all(1);style.set_corner_radius_all(radius)
	style.content_margin_left=10;style.content_margin_right=10;style.content_margin_top=6;style.content_margin_bottom=6
	return style

func _clear():
	# Notifications belong to the screen/story that emitted them.
	toast_time=0.0
	if is_instance_valid(toast):toast.text=""
	if is_instance_valid(toast_panel):toast_panel.hide()
	if is_instance_valid(modal):modal.queue_free();modal=null
	for window in modal_history:
		if is_instance_valid(window):window.queue_free()
	modal_history.clear()
	for child in shell.get_children():shell.remove_child(child);child.queue_free()

func _vbox(parent, spacing: int = 10) -> VBoxContainer:
	var v=VBoxContainer.new();v.add_theme_constant_override("separation",spacing);parent.add_child(v);return v

func _hbox(parent, spacing: int = 10) -> HBoxContainer:
	var h=HBoxContainer.new();h.add_theme_constant_override("separation",spacing);parent.add_child(h);return h

func _label(parent, text: String, size_value: int = 16, color: Color = TEXT, serif: bool = false) -> Label:
	var label=Label.new();label.text=Language.text(text);label.set_meta("lang_text",{"source":text,"last":label.text});label.add_theme_font_size_override("font_size",size_value);label.add_theme_color_override("font_color",color)
	if serif:label.add_theme_font_override("font",preload("res://assets/title.ttf"))
	parent.add_child(label)
	if is_instance_valid(side) and parent==side:
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return label

func _paragraph(parent, text: String, size_value: int = 14, color: Color = MUTED, serif: bool=false) -> Label:
	var label=_label(parent,text,size_value,color,serif)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return label

func _button(parent, text: String, callback: Callable, primary: bool = false) -> Button:
	var button=Button.new();button.text=Language.text(text);button.set_meta("lang_text",{"source":text,"last":button.text});button.custom_minimum_size.y=44;button.focus_mode=Control.FOCUS_ALL
	if parent is VBoxContainer:
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;button.custom_minimum_size.x=230
	else:
		button.autowrap_mode=TextServer.AUTOWRAP_OFF;button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if primary:
		button.add_theme_stylebox_override("normal",_style(Color("cfa65d"),Color("f4d48e"),7));button.add_theme_color_override("font_color",Color("253124"))
		button.add_theme_stylebox_override("hover",_style(Color("e5c37b"),Color("fff0b5"),7));button.add_theme_color_override("font_hover_color",Color("253124"))
	button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(callback);parent.add_child(button);return button

func _section(parent, title: String):
	var spacer=Control.new();spacer.custom_minimum_size.y=5;parent.add_child(spacer)
	_label(parent,title.to_upper(),12,GOLD)

func _root_column(margin: int = 24) -> VBoxContainer:
	var margins=MarginContainer.new();margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:margins.add_theme_constant_override(key,margin)
	shell.add_child(margins)
	return _vbox(margins,16)

func _main_menu():
	mode="title";_clear();sim=Sim.new();selected=0;paused=false;toast_panel.hide()
	var atlas=preload("res://scripts/atlas_backdrop.gd").new();atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shell.add_child(atlas)
	var margins=MarginContainer.new();margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:margins.add_theme_constant_override(key,32)
	shell.add_child(margins)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;margins.add_child(scroll)
	var layout=_vbox(scroll,14);layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL;layout.size_flags_vertical=Control.SIZE_EXPAND_FILL
	title_layout=layout
	title_heading=_label(layout,"TERRANTI",48,GOLD,true)
	title_tagline=_paragraph(layout,"Tu pueblo. Su lugar en la historia.",17,TEXT)
	var spacer=Control.new();spacer.custom_minimum_size.y=24;layout.add_child(spacer)
	var panel=PanelContainer.new();panel.custom_minimum_size.x=300;panel.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	title_panel=panel
	panel.add_theme_stylebox_override("panel",_style(Color("e4dcc2"),Color("958465"),3));layout.add_child(panel)
	var margin=MarginContainer.new()
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:margin.add_theme_constant_override(key,18)
	panel.add_child(margin)
	var col=_vbox(margin,10)
	var latest_slot=0;var latest_date=-1
	for slot in [1,2,3]:
		var info=Save.slot_summary(sim,slot)
		if not info.is_empty() and int(info.saved_at)>latest_date:latest_date=int(info.saved_at);latest_slot=slot
	if latest_slot>0:
		var selected_slot=latest_slot
		_button(col,"Continuar",func():_continue_slot(selected_slot),true)
	_button(col,"Nueva historia",_creator,latest_slot==0)
	var row=_hbox(col,8)
	_button(row,"Historias",_save_browser);_button(row,"Ajustes",_settings);_button(row,"Salir",func():get_tree().quit())
	var languages=_hbox(col,8);languages.alignment=BoxContainer.ALIGNMENT_CENTER
	for entry in [["es","Español"],["en","English"]]:
		var code=str(entry[0]);var button=_button(languages,entry[1],func():_language(code));button.custom_minimum_size=Vector2(100,34);button.disabled=code==Language.locale
	var version=_label(col,"Alfa 0.21 · Las partidas se borran al reiniciar" if not smoke_mode and "--keep-saves" not in OS.get_cmdline_user_args() else "Alfa 0.21",11,Color("564d3c"));version.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_responsive_title()
	Language.refresh(self)

func _language(code: String):
	preferences.set_value("language",code);Language.use(code);Language.refresh(self)
	if mode=="title":_main_menu()

func _remember_context():
	if not is_instance_valid(context_panel):return
	context_history.append({"tab":current_tab,"person":selected,"building":selected_building,"resource":selected_resource,"point":resource_point,"visible":context_panel.visible,"expanded":profile_expanded})
	if context_history.size()>16:context_history.pop_front()

func _context_back():
	if context_history.is_empty():_hide_context();return
	var previous=context_history.pop_back()
	if not previous.visible:_hide_context();return
	current_tab=previous.tab;selected=previous.person;selected_building=previous.building;selected_resource=previous.resource;resource_point=previous.point;profile_expanded=bool(previous.get("expanded",false))
	world.selected=selected;world.selected_building=selected_building;_show_context()

func _modal_back():
	if modal_history.is_empty():_close_dialog();return
	if is_instance_valid(modal):modal.hide();modal.queue_free()
	modal=modal_history.pop_back();modal.popup_centered();Language.refresh(self)

func _appearance():
	var draft=sim.player().look.duplicate(true);var content=_dialog("Cambiar apariencia",520)
	for entry in [["style","Peinado",Portrait.HAIR_NAMES],["hair","Color del pelo",["Negro","Castaño","Castaño claro","Rubio","Pelirrojo","Gris"]],["cloth","Vestimenta",["Arena","Bosque","Azul","Arcilla","Malva","Ocre"]],["accessory","Detalle",["Ninguno","Cinta","Pendiente","Pintura","Cicatriz","Pecas"]]]:
		var key=str(entry[0]);_label(content,entry[1]);var choose=OptionButton.new()
		for label in entry[2]:choose.add_item(label)
		choose.select(clampi(int(draft.get(key,0)),0,choose.item_count-1));content.add_child(choose)
		choose.item_selected.connect(func(index):draft[key]=index)
	_button(content,"Aplicar apariencia",func():sim.player().look=draft;autosave_dirty=true;_close_dialog();_refresh_hud(),true)
	_button(content,"Cancelar",_modal_back)

func _show_help():
	var content=_dialog("Guía del juego",600)
	_paragraph(content,"Elige qué quieres aprender",24,GOLD,true)
	for i in range(Guide.TOPICS.size()):
		var index=i;_button(content,Guide.TOPICS[i][0],func():_help_topic(index))
	_button(content,"Volver",_modal_back)

func _help_topic(index: int):
	var topic=Guide.TOPICS[index];var content=_dialog(topic[0],600)
	_paragraph(content,topic[0],24,GOLD,true);_paragraph(content,topic[1],17,TEXT)
	if str(topic[2])=="Ajustes":_button(content,"Configurar conversaciones",_settings,true)
	elif mode=="play":
		var open=_button(content,"Abrir "+str(topic[2]),func():_close_dialog();_open_tab(str(topic[2])),true)
		open.disabled=not Journey.available(sim,str(topic[2]),bool(preferences.values.advanced))

func _creator():
	mode="creator";_clear()
	look={"skin":1,"hair":0,"style":0,"beard":0,"cloth":0,"gender":0,"eyes":0,"accessory":0}
	palette_buttons.clear()
	var root=_root_column(20)
	var outer=root.get_parent()
	outer.remove_child(root)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;outer.add_child(scroll)
	scroll.add_child(root);root.size_flags_horizontal=Control.SIZE_EXPAND_FILL;root.custom_minimum_size.y=650
	var header=HFlowContainer.new();header.add_theme_constant_override("h_separation",12);root.add_child(header)
	_label(header,"TERRANTI",32,GOLD,true)
	_label(header,"TU PRIMERA CRÓNICA",13,MUTED)
	var gap=Control.new();gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(gap)
	_label(header,"TU HISTORIA COMIENZA AQUÍ",12,MUTED)
	_button(header,"Volver al inicio",_main_menu)
	var body=BoxContainer.new();body.add_theme_constant_override("separation",16);root.add_child(body);body.size_flags_vertical=Control.SIZE_EXPAND_FILL;creator_body=body
	var map_panel=PanelContainer.new();map_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(map_panel);creator_map_panel=map_panel
	var map_box=_vbox(map_panel,8)
	var map_title=_paragraph(map_box,"Una tierra. Un nombre. Un legado.",28,TEXT);map_title.add_theme_font_override("font",preload("res://assets/title.ttf"))
	_paragraph(map_box,"Elige un lugar en la Tierra para fundar tu clan. Su historia comienza contigo.",15)
	map=WorldMap.new();map.size_flags_vertical=Control.SIZE_EXPAND_FILL;map_box.add_child(map)
	map.location_picked.connect(_location);map.feedback.connect(_notify)
	map.chosen=chosen
	var presets=HFlowContainer.new();presets.add_theme_constant_override("h_separation",6);map_box.add_child(presets)
	var locations=JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))
	for i in [0,1,2,4,6]:
		var region=locations[i]
		var button=_button(presets,region.name,func():map.set_location(float(region.lon),float(region.lat)))
		button.add_theme_font_size_override("font_size",12);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	geo_label=_paragraph(map_box,"",14,TEXT)
	_paragraph(map_box,"Geografía de Natural Earth · El mapa local es una región jugable generada según el bioma.",12)
	var right=PanelContainer.new();right.custom_minimum_size.x=370;body.add_child(right);creator_right=right
	var creator_card=_vbox(right,8)
	_label(creator_card,"Tu fundador",24,GOLD,true)
	var form_scroll=ScrollContainer.new();creator_form_scroll=form_scroll
	form_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	form_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	creator_card.add_child(form_scroll)
	var form=_vbox(form_scroll,8)
	form.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_paragraph(form,"Personalizas al clan y a su fundador. Los demás personajes nacerán con su propia identidad.",13)
	_label(form,"Nombre del clan",13,MUTED)
	clan_input=LineEdit.new();clan_input.text="Clan del Alba";clan_input.max_length=32;form.add_child(clan_input)
	_label(form,"Nombre del primer gobernante",13,MUTED)
	name_input=LineEdit.new();name_input.text="Aren";name_input.max_length=32;form.add_child(name_input)
	_label(form,"Identidad",13,MUTED)
	var identity=OptionButton.new()
	for entry in ["Hombre","Mujer"]:identity.add_item(entry)
	identity.item_selected.connect(func(index):_change_gender(index))
	form.add_child(identity)
	var appearance=_hbox(form,16)
	portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(110,145);portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;appearance.add_child(portrait)
	var hair_controls=_vbox(appearance,8);hair_controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(hair_controls,"Cabello",13,MUTED)
	var hair=OptionButton.new()
	for n in Portrait.HAIR_NAMES:hair.add_item(n)
	hair.item_selected.connect(func(index):look.style=index;_update_portrait());hair_controls.add_child(hair)
	_label(hair_controls,"Barba",13,MUTED)
	var beard=OptionButton.new()
	for n in ["Sin barba","Corta","Larga"]:beard.add_item(n)
	beard.item_selected.connect(func(index):look.beard=index;_update_portrait());hair_controls.add_child(beard)
	beard_select=beard
	_palette(form,"Tono de piel",Portrait.SKINS,"skin")
	_palette(form,"Color del pelo",Portrait.HAIRS,"hair")
	_palette(form,"Vestimenta",Portrait.CLOTHES,"cloth")
	var details=_hbox(form,8)
	var eye_box=_vbox(details,4);eye_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(eye_box,"Ojos",12,MUTED)
	var eye_option=OptionButton.new()
	for n in ["Avellana","Azules","Verdes"]:eye_option.add_item(n)
	eye_option.item_selected.connect(func(index):look.eyes=index;_update_portrait());eye_box.add_child(eye_option)
	var accessory_box=_vbox(details,4);accessory_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(accessory_box,"Detalle",12,MUTED)
	var accessory_option=OptionButton.new()
	for n in ["Ninguno","Cinta","Pendiente","Pintura","Cicatriz","Pecas"]:accessory_option.add_item(n)
	accessory_option.item_selected.connect(func(index):look.accessory=index;_update_portrait());accessory_box.add_child(accessory_option)
	_label(form,"Ranura de guardado",13,MUTED)
	slot_input=OptionButton.new()
	for number in [1,2,3]:
		slot_input.add_item("Partida %d · %s" % [number,"Ocupada" if Save.exists_slot(number) else "Vacía"])
	for number in [1,2,3]:
		if not Save.exists_slot(number):slot_input.select(number-1);break
	form.add_child(slot_input)
	_label(form,"Dificultad",13,MUTED)
	difficulty_input=OptionButton.new()
	for item in ["Sereno · construir y conocer","Supervivencia · cuidar el clan","Implacable · asumir las pérdidas"]:difficulty_input.add_item(item)
	difficulty_input.select(0);form.add_child(difficulty_input)
	_button(creator_card,"Fundar el clan",_found,true)
	_paragraph(creator_card,"El resto de la dinastía tendrá su propia identidad.",12)
	_update_portrait();_location(chosen.x,chosen.y);_responsive_creator()

func _palette(parent, title: String, colors: Array, key: String):
	var row=_hbox(parent,7)
	var label=_label(row,title,12,MUTED);label.custom_minimum_size.x=112
	for i in range(colors.size()):
		var button=Button.new();button.custom_minimum_size=Vector2(25,25);button.focus_mode=Control.FOCUS_ALL
		button.add_theme_stylebox_override("normal",_swatch_style(Color(colors[i]),Color("607157")))
		button.add_theme_stylebox_override("hover",_swatch_style(Color(colors[i]),GOLD))
		button.add_theme_stylebox_override("pressed",_swatch_style(Color(colors[i]),GOLD.lightened(0.3)))
		palette_buttons.append({"button":button,"key":key,"index":i,"color":Color(colors[i])})
		button.tooltip_text=title+" "+str(i+1)
		button.pressed.connect(func():look[key]=i;_update_portrait());row.add_child(button)

func _swatch_style(fill: Color, stroke: Color) -> StyleBoxFlat:
	var style=StyleBoxFlat.new()
	style.bg_color=fill;style.border_color=stroke
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left=0;style.content_margin_right=0;style.content_margin_top=0;style.content_margin_bottom=0
	return style

func _change_gender(index: int):
	look.gender=index
	if index==1:look.beard=0
	if is_instance_valid(beard_select):
		beard_select.disabled=index==1
		if index==1:beard_select.select(0)
	_update_portrait()

func _update_portrait():
	if is_instance_valid(portrait):portrait.texture=Portrait.texture(look,true)
	for entry in palette_buttons:
		if is_instance_valid(entry.button):
			var is_selected=int(look.get(entry.key,-1))==int(entry.index)
			entry.button.add_theme_stylebox_override("normal",_swatch_style(entry.color,GOLD if is_selected else Color("607157")))

func _location(lon: float, lat: float):
	chosen=Vector2(lon,lat)
	var region=Geo.describe(lon,lat)
	geo_label.text="%s · Bioma %s · %.1f° %s / %.1f° %s" % [region.name,region.biome,absf(lat),"N" if lat>=0 else "S",absf(lon),"E" if lon>=0 else "O"]

func _found():
	if clan_input.text.strip_edges().is_empty() or name_input.text.strip_edges().is_empty():_notify("Escribe el nombre del clan y del primer gobernante.");return
	if not Geo.is_land(chosen.x,chosen.y):_notify("Elige un lugar sobre tierra firme.");return
	var seed_value=absi(hash(clan_input.text+name_input.text+str(chosen)+str(Time.get_unix_time_from_system())))
	save_slot=slot_input.selected+1
	if Save.exists_slot(save_slot):
		_confirm_slot_overwrite(seed_value)
		return
	_start_foundation(seed_value)

func _confirm_slot_overwrite(seed_value: int):
	var content=_dialog("Sustituir partida",480)
	_label(content,"Ya hay una historia en esa ranura",23,TEXT,true)
	_paragraph(content,"Al comenzar una historia nueva en la partida %d, el siguiente guardado sustituirá la partida anterior. Si quieres conservarla, usa otra ranura." % save_slot,15,TEXT)
	_button(content,"Crear nueva historia",func():_close_dialog();_start_foundation(seed_value),true)
	_button(content,"Cancelar",_close_dialog)

func _start_foundation(seed_value: int):
	sim.create(clan_input.text,name_input.text,look,chosen.x,chosen.y,difficulty_input.selected,seed_value)
	paused=false;month_clock=0;selected=0
	sim.s.onboarding_seen=true
	_play();_save(true)


func _continue_slot(slot: int):
	save_slot=slot
	if Save.load_slot(sim,slot):
		var recovery=Save.last_error
		paused=false;_play();last_save_text="Historia recuperada"
		if not recovery.is_empty():
			paused=true;_refresh_hud();_notify(recovery)
	else:_notify(Save.last_error)

func _dock(control: Control, left: float, top: float, right: float, bottom: float, offsets: Vector4):
	control.anchor_left=left;control.anchor_top=top;control.anchor_right=right;control.anchor_bottom=bottom
	control.offset_left=offsets.x;control.offset_top=offsets.y;control.offset_right=offsets.z;control.offset_bottom=offsets.w

func _icon(key: String) -> Texture2D:
	return load("res://assets/ui/"+key+".png") as Texture2D

func _icon_button(parent, title: String, key: String, callback: Callable, vertical: bool=false) -> Button:
	var button=_button(parent,title,callback)
	button.autowrap_mode=TextServer.AUTOWRAP_OFF
	button.icon=_icon(key);button.expand_icon=true;button.add_theme_constant_override("icon_max_width",28)
	button.add_theme_constant_override("h_separation",7)
	button.add_theme_font_size_override("font_size",13)
	button.custom_minimum_size=Vector2(74,66) if vertical else Vector2(76,38)
	if vertical:
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER;button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.tooltip_text=title
	return button

func _resource_chip(parent, key: String, title: String):
	var chip=PanelContainer.new();chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(chip)
	chip.add_theme_stylebox_override("panel",_style(Color("202f26"),Color("63734f"),7))
	var row=_hbox(chip,5)
	var image=TextureRect.new();image.texture=_icon(key);image.custom_minimum_size=Vector2(29,29);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(image)
	var col=_vbox(row,0);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_label(col,title,11,MUTED)
	resource_labels[key]=_label(col,"0",19,TEXT)

func _play():
	context_history.clear()
	last_save_text=""
	mode="play";game_over_shown=false;_clear();current_tab="Pueblo";selected=0;selected_building=0;paused=false;speed=1.0;month_clock=clampf(float(sim.s.get("month_progress",0)),0,19.99);ui_clock=0;save_clock=0;step_clock=0;autosave_dirty=true
	walk_route.clear();pending_work="";pending_hunt=0;pending_tame=0;pending_exit=Vector2i.ZERO;selected_resource="";bottom_buttons.clear();resource_labels.clear()
	world=WorldView.new();shell.add_child(world);world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);world.attach(sim)
	world.agent_selected.connect(_world_person)
	world.foreign_selected.connect(_foreign_resident)
	world.animal_selected.connect(_animal_card)
	world.border_reached.connect(func(direction):_districts(direction))
	district_view_key=Districts.view_key(sim)
	world.building_selected.connect(_world_building)
	world.terrain_clicked.connect(_placement_requested)
	world.move_requested.connect(_walk_to)
	world.resource_selected.connect(_world_resource)
	# A compact top bar; all controls have intrinsic horizontal widths.
	var top=PanelContainer.new();shell.add_child(top);header_panel=top
	header_column=_vbox(top,5)
	var header=_hbox(header_column,8);header_row=header
	var identity=_hbox(header,5)
	portrait_hud=TextureRect.new();portrait_hud.custom_minimum_size=Vector2(40,44);portrait_hud.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait_hud.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;identity.add_child(portrait_hud)
	portrait_hud.mouse_filter=Control.MOUSE_FILTER_STOP;portrait_hud.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;portrait_hud.tooltip_text="Mi personaje"
	portrait_hud.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:_select_person(int(sim.s.player)))
	var identity_text=_vbox(identity,0);identity_text.custom_minimum_size.x=150
	hud=_label(identity_text,"",17,GOLD,true);hud.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	player_status=_label(identity_text,"",11,TEXT);player_status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var resources=_hbox(header,5);resources.size_flags_horizontal=Control.SIZE_EXPAND_FILL;resource_row=resources
	for entry in [["food","Comida"],["wood","Madera"],["stone","Piedra"],["knowledge","Saber"]]:_resource_chip(resources,entry[0],entry[1])
	var timebox=_vbox(header,1);timebox.custom_minimum_size.x=174
	clock_label=_label(timebox,"",12,GOLD);clock_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	era_label=_label(timebox,"",10,MUTED)
	var controls=_hbox(timebox,4)
	pause_button=_button(controls,"Pausa",func():paused=not paused;_refresh_hud());pause_button.add_theme_font_size_override("font_size",12);pause_button.custom_minimum_size=Vector2(82,30)
	var speed_button=OptionButton.new();speed_button.custom_minimum_size=Vector2(60,30);speed_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER;speed_button.focus_mode=Control.FOCUS_ALL
	for t in ["0,5×","1×","2×","4×","8×"]:speed_button.add_item(t)
	speed_button.item_selected.connect(func(index):speed=Clock.SPEEDS[index]);controls.add_child(speed_button);speed_button.select(1)
	var menu_button=_button(header,"Menú",_menu);menu_button.custom_minimum_size=Vector2(62,42);menu_button.add_theme_font_size_override("font_size",12)
	# Bottom dock; gameplay remains visible behind every overlay.
	var dock=PanelContainer.new();shell.add_child(dock);nav_panel=dock
	var nav=GridContainer.new();nav.columns=4;nav.add_theme_constant_override("h_separation",5);nav.add_theme_constant_override("v_separation",4);dock.add_child(nav);nav_grid=nav
	for entry in [["Pueblo","home"],["Vida","life"],["Construir","build"],["Más","knowledge"]]:
		var tab=entry[0]
		bottom_buttons[tab]=_icon_button(nav,tab,entry[1],func():_open_tab(tab),true)
	council_button=Button.new();shell.add_child(council_button);council_button.hide()
	bottom_buttons["Construir"].tooltip_text="Construir (B)";bottom_buttons["Pueblo"].tooltip_text="Poblado (Tab)"
	# Drawer lives outside the layout of the world and is closed initially.
	context_panel=PanelContainer.new();shell.add_child(context_panel);_dock(context_panel,1,0,1,1,Vector4(-368,96,-12,-106))
	var drawer_style=_style(Color("24352e"),Color("958465"),12)
	drawer_style.set_border_width_all(2)
	drawer_style.content_margin_left=14;drawer_style.content_margin_right=14
	drawer_style.content_margin_top=12;drawer_style.content_margin_bottom=10
	context_panel.add_theme_stylebox_override("panel",drawer_style)
	var right=_vbox(context_panel,10)
	var title_row=_hbox(right,6)
	context_title=_label(title_row,"Pueblo",22,GOLD,true);context_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;context_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var back_button=_button(title_row,"←",_context_back);back_button.custom_minimum_size=Vector2(38,34)
	var close=_button(title_row,"×",_hide_context);close.custom_minimum_size=Vector2(38,34);close.tooltip_text="Cerrar panel"
	context_scroll=ScrollContainer.new();context_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;context_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;right.add_child(context_scroll)
	side=VBoxContainer.new();side.size_flags_horizontal=Control.SIZE_EXPAND_FILL;side.add_theme_constant_override("separation",8);context_scroll.add_child(side)
	context_panel.hide()
	var hint=PanelContainer.new();shell.add_child(hint);hint_panel=hint
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud_hint=_paragraph(hint,"Pulsa en el terreno para caminar.\nSelecciona una persona o un edificio.",12,TEXT);hud_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	guide_panel=PanelContainer.new();shell.add_child(guide_panel);_dock(guide_panel,0,0,0,0,Vector4(12,316,248,450))
	var guide_col=_vbox(guide_panel,5)
	var guide_header=_hbox(guide_col,4)
	guide_progress=_label(guide_header,"Primeros pasos",13,GOLD);guide_progress.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var dismiss_guide=_button(guide_header,"×",func():_set_guide(false));dismiss_guide.custom_minimum_size=Vector2(28,28)
	guide_text=_paragraph(guide_col,"",13,TEXT)
	guide_action=_button(guide_col,"Ver",_guide_jump);guide_action.custom_minimum_size=Vector2(0,32)
	save_status=_label(shell,last_save_text,11,MUTED);save_status.mouse_filter=Control.MOUSE_FILTER_IGNORE
	alert_button=_button(shell,"",_alert_jump);alert_button.hide();alert_button.add_theme_color_override("font_color",GOLD)
	touch_bar=HBoxContainer.new();shell.add_child(touch_bar)
	_button(touch_bar,"−",func():world.set_zoom(world.zoom/1.18,world.size*0.5))
	_button(touch_bar,"+",func():world.set_zoom(world.zoom*1.18,world.size*0.5))
	_button(touch_bar,"Hablar",_talk_nearby)
	_button(touch_bar,"Atacar",func():
		if not paused and action_cooldown<=0:action_cooldown=0.55;_notify(sim.attack()))
	_responsive_play();_refresh_hud();_update_tab_styles()

func _set_guide(enabled: bool):
	sim.s.tutorial=enabled;autosave_dirty=true;_refresh_guide()

func _guide_step() -> int:
	var flags=int(sim.s.get("guide_flags",0))
	for flag in [Sim.GUIDE_WALK,Sim.GUIDE_TALK,Sim.GUIDE_WORK,Sim.GUIDE_BUILD]:
		if (flags & flag)==0:return flag
	return 0

func _refresh_guide():
	if not is_instance_valid(guide_panel):return
	guide_panel.visible=bool(sim.s.get("tutorial",true)) and world.placing.is_empty()
	if compact_layout and context_panel.visible:guide_panel.hide()
	if not guide_panel.visible:return
	if Districts.outside(sim):
		var next=Guide.next(sim)
		guide_progress.text=next.title;guide_text.text=next.text;guide_action.text="Mochila y caminos";return
	guide_progress.text="Primeros pasos · %d/4" % sim.guide_count()
	match _guide_step():
		Sim.GUIDE_WALK:
			guide_text.text="Camina por el poblado con WASD o clic sobre suelo libre."
			guide_action.text="Centrar personaje"
		Sim.GUIDE_TALK:
			guide_text.text="Selecciona un habitante, pulsa Escribir y saluda. No necesitas instalar IA."
			guide_action.text="Ver habitantes"
		Sim.GUIDE_WORK:
			guide_text.text="Recolecta comida: acércate al recurso y espera a terminar el trabajo."
			guide_action.text="Ir a recolectar"
		Sim.GUIDE_BUILD:
			guide_text.text="Elige una vivienda y colócala en verde. Un constructor la terminará." if sim.can_govern() else "Recupera el trono para ordenar una obra."
			guide_action.text="Construir" if sim.can_govern() else "Ver poblado"
		_:
			var next=Guide.next(sim)
			guide_progress.text=next.title;guide_text.text=next.text
			guide_action.text="Abrir "+str(next.tab)

func _guide_jump():
	if Districts.outside(sim):_districts();return
	match _guide_step():
		Sim.GUIDE_WALK:_center_player()
		Sim.GUIDE_TALK:_open_tab("Habitantes")
		Sim.GUIDE_WORK:_find_work("food")
		Sim.GUIDE_BUILD:_open_tab("Construir" if sim.can_govern() else "Pueblo")
		_:
			var next=Guide.next(sim)
			if Journey.available(sim,str(next.tab),bool(preferences.values.advanced)):_open_tab(str(next.tab))
			else:_show_help()

func _center_player():
	world.follow=true

func _update_tab_styles():
	for tab in bottom_buttons:
		var active=is_instance_valid(context_panel) and context_panel.visible and selected==0 and selected_building==0 and selected_resource.is_empty() and current_tab==tab
		var button=bottom_buttons[tab]
		button.add_theme_stylebox_override("normal",_style(Color("637348") if active else Color("384e39"),GOLD if active else Color("71835a"),7))

func _hide_context():
	if not is_instance_valid(context_panel):return
	context_panel.hide();_responsive_play();_refresh_guide();selected=0;selected_building=0;selected_resource="";world.selected=0;world.selected_building=0;world.panel_open=false;_update_tab_styles()

func _open_tab(tab: String):
	if not Journey.available(sim,tab,bool(preferences.values.advanced)):_notify("Primero completa los pasos de la guía. Esta opción aparecerá después.");return
	Guide.mark(sim,tab)
	if tab=="Comarcas":_districts();return
	if tab=="Mundo":_planet();return
	if tab=="Investigación":_research_tree();return
	if context_panel.visible and current_tab==tab and selected==0 and selected_building==0 and selected_resource.is_empty():
		_hide_context();return
	_remember_context()
	current_tab=tab;selected=0;selected_building=0;selected_resource="";world.selected=0;world.selected_building=0;world.placing=""
	_show_context()

func _show_context():
	context_panel.show();_responsive_play();_refresh_guide();world.panel_open=true;_refresh_side(false);_update_tab_styles()

func _world_person(id: int):
	_remember_context()
	profile_expanded=false
	selected=id;selected_building=0;selected_resource="";world.selected=id;world.selected_building=0
	if id>0:_show_context()

func _world_building(id: int):
	_remember_context()
	selected=0;selected_building=id;selected_resource="";world.selected=0;world.selected_building=id
	if id>0:_show_context()

func _walk_to(point: Vector2) -> bool:
	if Districts.Visit.active(sim) and not Districts.Visit.arrived(sim):_notify("El viaje sigue en curso.");return false
	if paused:
		_notify("Reanuda el juego para caminar.");return false
	var p=sim.player()
	if p.is_empty():return false
	var start_cell=Vector2i(Vector2(p.x,p.y).floor())
	var dest=Vector2i(point.floor())
	if not sim.player_walkable(Vector2(dest)):
		_notify("Ese terreno no es transitable. Pulsa en un camino cercano.");return false
	var route=sim.player_nav().get_id_path(start_cell,dest)
	if route.is_empty() and start_cell!=dest:_notify("No hay un camino hasta ese lugar.");return false
	walk_route.clear();pending_work="";pending_exit=Vector2i.ZERO;pending_hunt=0;pending_tame=0;walk_actor=int(p.id)
	for cell in route:
		walk_route.append(Vector2(cell)+Vector2(0.5,0.5))
	if walk_route.is_empty():walk_route.append(Vector2(dest)+Vector2(0.5,0.5))
	world.move_marker=Vector2(dest)+Vector2(0.5,0.5);world.follow=true
	if selected>0 or selected_building>0 or not selected_resource.is_empty():_hide_context()
	return true

func _cancel_walk():
	walk_route.clear();pending_work="";pending_exit=Vector2i.ZERO;pending_hunt=0;pending_tame=0
	if is_instance_valid(world):world.move_marker=Vector2(-1,-1)

func _advance_walk(dt: float):
	if walk_route.is_empty():return
	var p=sim.player()
	if p.is_empty() or int(p.id)!=walk_actor:_cancel_walk();return
	var start=Vector2(p.x,p.y);var step=start.move_toward(walk_route[0],dt*3.8*(1.25 if sim.player_road(start) else 1.0))
	if not sim.player_walkable(step):_cancel_walk();return
	p.x=step.x;p.y=step.y
	if start.distance_squared_to(step)>0.0001:sim.guide_mark(Sim.GUIDE_WALK)
	if step.distance_to(walk_route[0])<0.02:walk_route.pop_front()
	if walk_route.is_empty():
		if not pending_work.is_empty():_notify(Manual.start(sim,pending_work))
		var direction=pending_exit;var hunt=pending_hunt;var tame=pending_tame
		_cancel_walk()
		if direction!=Vector2i.ZERO:
			var before=Districts.current(sim)
			var message=Districts.cross(sim,direction)
			if Districts.current(sim)==before:_notify(message)
			elif not Districts.outside(sim):_notify("Has vuelto al poblado.")
			_sync_district()
		if hunt>0:_notify(Fauna.hunt(sim,hunt))
		if tame>0:_notify(Fauna.tame(sim,tame))
		_refresh_hud()

func _world_resource(job: String, point: Vector2):
	_remember_context()
	selected=0;selected_building=0;selected_resource=job;resource_point=point;world.selected=0;world.selected_building=0
	_show_context()

func _resource_card():
	var job=selected_resource
	context_title.text="Bosque" if job=="wood" else "Orilla del agua" if job=="fish" else "Yacimiento de piedra"
	var image=TextureRect.new();image.texture=_icon(job);image.custom_minimum_size=Vector2(96,96);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;side.add_child(image)
	_paragraph(side,"Tus habitantes pueden trabajar aquí. También puedes ir tú y aportar materiales al clan o ganar provisiones si no gobiernas.",14,TEXT)
	var p=sim.player()
	_label(side,"Energía: %d%%" % int(p.energy),15,GOLD)
	var available=Manual.availability(sim).is_empty()
	var button=_button(side,"Acercarse y cortar madera" if job=="wood" else "Acercarse y pescar" if job=="fish" else "Acercarse y extraer piedra",func():_gather_at(job,resource_point),true)
	button.disabled=not available
	if not available:_paragraph(side,Manual.availability(sim),13)
	_button(side,"Caminar hasta el recurso",func():_gather_at("",resource_point))

func _resource_access(point: Vector2) -> Vector2:
	var p=sim.player()
	if p.is_empty():return Vector2(-1,-1)
	var origin=Vector2i(Vector2(p.x,p.y).floor())
	var cell=Vector2i(point.floor());var best=Vector2(-1,-1);var best_length=100000
	for off in [Vector2i.ZERO,Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
		var target=cell+off
		if not sim.player_walkable(Vector2(target)):continue
		var route=sim.player_nav().get_id_path(origin,target)
		if (not route.is_empty() or target==origin) and route.size()<best_length:best_length=route.size();best=Vector2(target)+Vector2(0.5,0.5)
	return best

func _gather_at(job: String, point: Vector2):
	var best=_resource_access(point)
	if best.x<0:_notify("No hay un acceso seguro a ese recurso.");return
	if _walk_to(best):pending_work=job



func _find_work(job: String):
	if paused:_notify("Reanuda el juego para trabajar.");return
	var p=sim.player()
	if p.is_empty():return
	var available=Manual.availability(sim)
	if not available.is_empty():_notify(available);return
	if job=="farm":
		if Districts.outside(sim) or p.age<16 or sim.era_for(int(p.house))<2:
			_notify(Manual.error(sim,job));return
		if Manual.error(sim,job).is_empty():
			_notify(Manual.start(sim,job));_refresh_side();_refresh_hud();return
		var fields=[]
		var start=Vector2(p.x,p.y)
		for site in sim.s.buildings:
			if site.kind=="farm" and site.house==p.house and site.progress>=1:
				var point=Vector2(site.x+0.5,site.y+0.5)
				fields.append({"point":point,"distance":start.distance_squared_to(point)})
		fields.sort_custom(func(a,b):return a.distance<b.distance)
		for field in fields:
			var access=_resource_access(field.point)
			if access.x<0:continue
			if _walk_to(access):pending_work=job
			return
		_notify("No hay un campo de cultivo terminado y accesible de tu clan.");return
	if not Manual.RESOURCE_TILES.has(job) or (job=="fish" and float(sim.s.crafting.fish.get(str(int(p.house)),100))<4):
		_notify(Manual.error(sim,job));return
	if Manual.error(sim,job).is_empty():
		_notify(Manual.start(sim,job));_refresh_side();_refresh_hud();return
	var access=Manual.resource_target(sim,job)
	if access.x>=0:
		if _walk_to(access):pending_work=job
		return
	_notify("No se encontró un recurso accesible cerca. Explora el mapa o elige otro oficio.")

func _build_shop():
	if Districts.Visit.active(sim):
		_paragraph(side,"No puedes construir en un asentamiento extranjero.",16,TEXT)
		_button(side,"Mochila y caminos",_foreign_journey,true);return
	if Districts.outside(sim):
		_paragraph(side,"Estás en una comarca exterior. Las obras y los trabajadores siguen en el poblado.",16,TEXT)
		_button(side,"Levantar campamento · 6 maderas",func():_notify(Districts.camp(sim));_sync_district(true);_refresh_side(),true)
		_button(side,"Mochila y caminos",func():_districts())
		return
	_paragraph(side,"Elige una obra y después pulsa en el mapa. El color verde indica una ubicación válida.",13,TEXT)
	if not sim.can_govern():_paragraph(side,"Necesitas recuperar el gobierno para ordenar construcciones.",14,GOLD);return
	var future=CheckButton.new();future.text="Mostrar futuras construcciones";future.button_pressed=show_locked_buildings;side.add_child(future)
	future.toggled.connect(func(enabled):show_locked_buildings=enabled;_refresh_side())
	var grid=GridContainer.new();grid.columns=2;grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",6);side.add_child(grid)
	var costs=sim.building_costs()
	for entry in _buildings_catalog():
		var kind=entry[0];var cost=costs[kind]
		var starter=Journey.buildings(sim,bool(preferences.values.advanced))
		if not starter.is_empty() and kind not in starter:continue
		var lock=Civ.building_error(sim,kind,int(sim.s.house))
		if not show_locked_buildings and not lock.is_empty():continue
		var button=_button(grid,"%s\n%d M · %d P" % [entry[1],cost[0],cost[1]],func():_begin_build(kind))
		button.autowrap_mode=TextServer.AUTOWRAP_OFF;button.custom_minimum_size=Vector2(140,112);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.size_flags_vertical=Control.SIZE_FILL
		button.add_theme_font_size_override("font_size",12);button.icon=BuildingArt.resolve(kind,int(sim.s.era));button.expand_icon=true;button.add_theme_constant_override("icon_max_width",68);button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP;button.tooltip_text=entry[2]+" M: madera. P: piedra."
		button.disabled=sim.s.resources.wood<cost[0] or sim.s.resources.stone<cost[1]
		if not lock.is_empty():button.disabled=true;button.text=entry[1]+"\nBloqueado";button.tooltip_text=lock
	_paragraph(side,"M = madera · P = piedra. Esc cancela una obra. Los caminos se pueden trazar uno tras otro.",12)

func _begin_build(kind: String):
	_cancel_walk();_hide_context();world.placing=kind;_notify("Selecciona una ubicación. Verde: disponible. Esc: cancelar.")

func _building_card(id: int):
	var b={}
	for site in sim.visible_buildings():
		if int(site.id)==id:b=site;break
	if b.is_empty():_hide_context();return
	var name_value="Hoguera" if b.kind=="hearth" else "Campamento"
	var description="Centro del asentamiento."
	for entry in _buildings_catalog():
		if entry[0]==b.kind:name_value=entry[1];description=entry[2];break
	context_title.text=Civ.building_name(str(b.kind),int(sim.s.era)) if Civ.BUILDINGS.has(b.kind) else name_value
	var pen_count=0
	if b.kind=="livestock_pen" and not Districts.outside(sim):pen_count=int(Craft.herd_distribution(sim,sim.s.buildings).get(int(b.id),0))
	var image=TextureRect.new();image.texture=BuildingArt.herd_texture(pen_count) if b.kind=="livestock_pen" else BuildingArt.resolve(str(b.kind),int(sim.s.era));image.custom_minimum_size=Vector2(140,122);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;side.add_child(image)
	_paragraph(side,description,15,TEXT)
	_label(side,"Obra terminada" if b.progress>=1.0 else "Construcción: %d%%" % int(b.progress*100),16,GOLD)
	var bar=ProgressBar.new();bar.max_value=100;bar.value=float(b.progress)*100;bar.show_percentage=false;bar.custom_minimum_size.y=12;side.add_child(bar)
	_button(side,"Caminar hasta aquí",func():_walk_to(Vector2(b.x,b.y)+Vector2(0.5,0.5)),true)
	if b.kind=="hearth" and int(b.house)==int(sim.s.house):_button(side,"Descansar",func():_notify(sim.rest_player());_refresh_side())
	if Districts.outside(sim):_button(side,"Descansar en el campamento",func():_notify(sim.rest_player());_refresh_side())
	if b.kind=="livestock_pen" and b.progress>=1 and not Districts.outside(sim):
		_paragraph(side,"Este cercado: %d / %d animales" % [pen_count,Craft.HERD_PER_PEN],14,TEXT)
		_herd_panel(int(b.house))
	if b.kind=="farm" and b.progress>=1:
		var bonus=sim.Land.bonuses(sim,b)
		_paragraph(side,"Producción: +%d%% · Agua: %s · Granero: %s" % [roundi((bonus.factor-1)*100),"Sí" if bonus.water else "No","Sí" if bonus.granary else "No"],14,GOLD)
		if not Districts.outside(sim) and int(b.house)==int(sim.player().house) and sim.player().age>=16 and sim.era_for(int(b.house))>=2:
			_button(side,"Trabajar este campo",func():
				var available=Manual.availability(sim)
				if not available.is_empty():_notify(available);return
				var point=Vector2(b.x,b.y)+Vector2(0.5,0.5)
				var p=sim.player()
				if Vector2(p.x,p.y).distance_to(point)<=3.0:_notify(Manual.start(sim,"farm"));_refresh_side()
				else:_gather_at("farm",point))
	if b.progress<1.0 and int(b.house)==int(sim.s.house):
		_button(side,"Ayudar en la obra",func():_notify(sim.help_construction());_refresh_side())
		var refund=sim.construction_refund(id)
		_button(side,"Cancelar obra · recuperar %d M / %d P" % [refund.wood,refund.stone],func():_confirm_cancel_building(id))

func _placement_requested(pos: Vector2):
	var kind=world.placing
	var message=sim.build(kind,pos)
	_notify(message)
	if message.begins_with("Obra comenzada"):world.placing=""
	_refresh_hud()
	_refresh_side()

func _refresh_hud():
	if mode!="play" or not is_instance_valid(hud):return
	var p=sim.player()
	if p.is_empty():return
	clock_label.text="Año %d · " % (int(sim.s.month/12)+1)+Clock.label(sim).replace("Día ","D")
	clock_label.tooltip_text="1×: una hora jugada = un año de partida. 0,5×: dos horas por año. 8×: un año en 7,5 minutos. Los menús pausan el tiempo."
	era_label.text="Etapa · "+Sim.ERAS[int(sim.s.era)]
	hud.text=sim.s.clan
	player_status.text="%s · %d años · %s" % [p.name,int(p.age),"Regencia" if p.age<16 and sim.can_govern() else "%d%%" % int(sim.s.legitimacy) if sim.can_govern() else "Ciudadano"]
	portrait_hud.texture=Portrait.texture(p.look,p.id==sim.s.ruler,p.age<16,0,int(sim.s.era),str(p.role))
	for key in resource_labels:
		resource_labels[key].get_parent().get_parent().get_parent().visible=key!="knowledge" or Journey.stage(sim)>=4 or bool(preferences.values.advanced)
		resource_labels[key].text=str(int(sim.s.resources[key]))
		var history=sim.s.economy.history
		resource_labels[key].get_parent().get_parent().get_parent().tooltip_text="Reserva del clan. Abre Economía para organizar el trabajo."
		if not history.is_empty():resource_labels[key].get_parent().get_parent().get_parent().tooltip_text="Último mes: %+.1f. Abre Economía para revisar producción y consumo." % float(history[0].delta[key])
	pause_button.text="Continuar" if paused else "Pausa"
	if is_instance_valid(save_status):
		var action=sim.s.get("manual_action",{})
		save_status.text=("%s · %d%%" % [Manual.TASKS[action.job],int(float(action.progress)/action.duration*100)]) if not action.is_empty() else last_save_text
	if Districts.outside(sim) and is_instance_valid(save_status):save_status.text="%d raciones · C: mochila" % int(sim.s.districts.bag.food)
	if is_instance_valid(alert_button):_refresh_alert()
	_refresh_guide()
	council_button.text="Consejo !" if not sim.s.pending.is_empty() and sim.can_govern() else "Consejo"
	if not world.placing.is_empty():hud_hint.text="Construcción activa.\nPulsa en verde · Esc cancela."
	elif paused:hud_hint.text="Simulación en pausa.\nPulsa P para continuar."
	elif sim.incoming_raiders()>0:hud_hint.text="¡Alerta! %d guerreros enemigos marchan hacia el poblado. Abre Ejército." % sim.incoming_raiders()
	elif Districts.Visit.active(sim):hud_hint.text="Selecciona habitantes para comerciar · C: regreso." if Districts.Visit.arrived(sim) else "Viaje en curso · El tiempo debe avanzar."
	elif Districts.outside(sim):hud_hint.text="Explora los bordes · C: mochila.\nRecoge materiales y vuelve al poblado."
	else:hud_hint.text="Clic: caminar o seleccionar.\nRueda: zoom · botón derecho: cámara."

func _refresh_side(keep_scroll: bool=true):
	if mode!="play" or not is_instance_valid(side) or not context_panel.visible:return
	autosave_dirty=true
	var old_scroll=context_scroll.scroll_vertical if keep_scroll else 0
	context_scroll.set_deferred("scroll_vertical",old_scroll)
	context_title.text=current_tab if selected==0 else "Habitante"
	for child in side.get_children():side.remove_child(child);child.queue_free()
	if not selected_resource.is_empty():_resource_card();return
	if selected_building>0:_building_card(selected_building);return
	if current_tab=="Construir" and selected==0:_build_shop();return
	if selected>0:
		var a=sim.person(selected)
		if not a.is_empty():_person_card(a);return
		selected=0;world.selected=0
	if current_tab=="Más":_more_panel();return
	if current_tab=="Habitantes":_residents_panel();return
	if current_tab=="Ejército":_army_panel();return
	if current_tab=="Familia":_family_panel();return
	if current_tab=="Vecinos":_neighbors_panel();return
	if current_tab=="Economía":_economy_panel();return
	if current_tab=="Civilización":_civilization_panel();return
	if current_tab=="Taller":_crafting_panel();return
	if current_tab=="Servicios":_services_panel();return
	if current_tab=="Vida":_life_panel();return
	if current_tab=="Historia":
		_label(side,"La memoria del clan",22,TEXT,true)
		for e in sim.s.events.slice(0,35):
			_label(side,"AÑO "+str(int(e.month/12)+1),11,GOLD)
			_paragraph(side,e.text,14,TEXT)
		return
	if not preferences.values.advanced and Journey.stage(sim)<4:
		_label(side,"Tu asentamiento",23,GOLD,true)
		_paragraph(side,"Empieza por conocer a tu gente y ayudar con la comida. Las demás tareas aparecerán poco a poco.",15,TEXT)
		_button(side,"Conocer a los habitantes",func():_open_tab("Habitantes"),true)
		_button(side,"Trabajar con mi personaje",func():_open_tab("Vida"))
		_button(side,"Construir una vivienda",func():_open_tab("Construir"))
		return
	_label(side,"Tu asentamiento",23,TEXT,true)
	_button(side,"Construir un edificio",func():_open_tab("Construir"),true)
	_button(side,"Ver mi personaje",func():_select_person(int(sim.s.player)))
	if not sim.can_govern():
		_section(side,"La corona perdida")
		_paragraph(side,"Te han derrocado. Puedes caminar y hablar con los habitantes, pero ya no controlas las reservas ni el consejo. Convence a adultos de que te apoyen para intentar volver.",14,TEXT)
		_label(side,"Apoyos %d / 70" % int(sim.s.support),17,GOLD)
		_button(side,"Intentar recuperar el trono",func():_notify(sim.restore_throne());_refresh_side())
	var report=sim.settlement_report()
	_label(side,"%d habitantes · %d plazas" % [report.residents,report.capacity],16,GOLD)
	_paragraph(side,"%d adultos · %d guardianes · %d obras en curso" % [report.adults,report.guards,report.works],13,TEXT)
	if sim.s.resources.food<maxi(20,int(report.residents)*2):
		_paragraph(side,"Reservas de comida bajas. Revisa la producción.",14,GOLD)
	if report.hungry>0:_paragraph(side,"%d habitantes tienen mucha hambre." % report.hungry,14,GOLD)
	if report.residents>=report.capacity:_paragraph(side,"El poblado necesita más viviendas.",14,GOLD)
	if report.works>0 and report.builders==0:_paragraph(side,"Hay obras pendientes y ningún constructor asignado.",14,GOLD)
	_section(side,"Voces del poblado")
	var politics=sim.political_report()
	_paragraph(side,"%d tranquilos · %d preocupados · %d descontentos" % [politics.content,politics.concerned,politics.hostile],13,TEXT)
	for voice in politics.voices:
		_button(side,"Escuchar a "+voice.name,func():_select_person(int(voice.id)))
	_button(side,"Taller y materiales",func():_open_tab("Taller"))
	_button(side,"Civilización y desarrollo",func():_open_tab("Civilización"))
	_button(side,"Servicios y justicia",func():_open_tab("Servicios"))
	_button(side,"Ver habitantes y oficios",func():_open_tab("Habitantes"))
	_button(side,"Ver reservas y automatización",func():_open_tab("Economía"))
	_section(side,"Una meta para este reinado")
	_paragraph(side,sim.objective_description()+" · "+sim.objective_progress(),14,TEXT)
	_label(side,"Metas completadas: %d / 5" % mini(5,int(sim.s.get("milestones",0))),12,MUTED)
	_section(side,"Reparto del almacén")
	if sim.can_govern():
		for i in range(3):
			var name=["Solidario","Equilibrado","Exigente"][i]
			_button(side,("●  " if int(sim.s.get("tax_level",1))==i else "○  ")+name,func():_notify(sim.set_tax(i));_refresh_side())
	else:
		_paragraph(side,"Provisiones propias: %d. Te alimentas de tus reservas personales." % int(sim.s.get("personal_food",0)),14,GOLD)
		for entry in [["food","Recoger alimento"],["wood","Cortar madera"],["stone","Extraer piedra"],["fish","Pescar"]]:
			_button(side,entry[1]+" para subsistir",func():_notify(Manual.start(sim,entry[0]));_refresh_side())
	_button(side,"Descansar junto a la hoguera",func():_notify(sim.rest_player());_refresh_side())
	_button(side,"Mostrar guía inicial",func():_set_guide(true))

func _residents_panel():
	_label(side,"Habitantes del poblado",21,GOLD,true)
	_button(side,"Volver al poblado",func():_open_tab("Pueblo"))
	var roles=["Gobernante","Guardián"]+Sim.CIVIL_JOBS+["Aprendiz","Regente","Otros"]
	var groups={}
	for role in roles:groups[role]=[]
	for a in sim.s.agents:
		if a.house!=sim.s.house or a.health<=0:continue
		groups[a.role if groups.has(a.role) else "Otros"].append(a)
	for role in roles:
		var residents=groups[role]
		if residents.is_empty():continue
		_symbol_row(side,role,"%s · %d" % [Civ.job_name(role,int(sim.s.era)),residents.size()],15)
		for a in residents:
			var id=int(a.id)
			_button(side,a.name+" · "+str(int(a.age))+" años",func():_select_person(id))

func _select_person(id: int):
	_remember_context()
	profile_expanded=false
	selected=id;selected_building=0;selected_resource="";world.selected=id;world.selected_building=0
	var a=sim.person(id)
	if not a.is_empty():world.follow=false;world.camera=Vector2(a.x,a.y)
	_show_context()

func _person_card(a: Dictionary):
	var row=_hbox(side,14)
	var image=TextureRect.new();image.texture=Portrait.texture(a.look,a.id==sim.s.ruler,a.age<16,0,Civ.era_for(sim,int(a.house)),str(a.role));image.custom_minimum_size=Vector2(70,96);image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;row.add_child(image)
	var title=_vbox(row,6);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_paragraph(title,a.name,20,TEXT);_paragraph(title,str(int(a.age))+" años · Generación "+str(a.generation),12,MUTED)
	_symbol_row(title,a.role,Civ.job_name(a.role,Civ.era_for(sim,int(a.house))),13)
	if a.id!=sim.s.player:
		_button(side,"Escribir a "+a.name,func():_chat(int(a.id)),true)
		if a.age>=16:
			_button(side,"Golpear",func():_notify(sim.attack(int(a.id)));_refresh_side())
			if a.house==sim.player().house:
				var member=sim.s.districts.party.has(str(int(a.id)))
				_button(side,"Dejar el grupo" if member else "Invitar al grupo",func():_notify(sim.Caravan.set_member(sim,int(a.id),not member));_refresh_side())
	if not preferences.values.advanced and not profile_expanded:
		_paragraph(side,a.reason,14,TEXT)
		_label(side,"Salud: %d · Energía: %d" % [int(a.health),int(a.energy)],14,GOLD)
		_button(side,"Ver perfil completo",func():profile_expanded=true;_refresh_side())
		return
	_section(side,"Su decisión actual")
	_label(side,a.task,17,GOLD)
	_paragraph(side,a.reason if a.id!=sim.s.player else "Tú decides sus movimientos y las decisiones de gobierno.",14,TEXT)
	if a.id!=sim.s.player:
		_section(side,"Relación personal")
		_label(side,"Confianza: %d / 100" % int(sim.relationship(int(a.id))),15,GOLD)
		if sim.player().partner==0 and a.partner==0 and a.age>=18:
			_button(side,"Proponer formar un hogar",func():_notify(sim.propose_household(int(a.id)));_refresh_side())
		_button(side,"Compartir comida · 3 alimentos",func():_notify(sim.share_meal(int(a.id)));_refresh_side())
		if sim.can_govern() and a.house==sim.s.house and a.age>=16:
			if sim.request_description(int(a.id)).is_empty():
				_button(side,"Preguntar si necesita ayuda",func():_notify(sim.ask_request(int(a.id)));_refresh_side())
			else:
				_paragraph(side,sim.request_description(int(a.id)),14,TEXT)
				_button(side,"Entregar recursos prometidos",func():_notify(sim.fulfill_request(int(a.id)));_refresh_side())
			if a.role!="Guardián":
				var jobs=[]
				for job in Sim.CIVIL_JOBS:
					if not Civ.JOBS.has(job) or int(sim.s.era)>=int(Civ.JOBS[job]):jobs.append(job)
				var jobs_input=OptionButton.new()
				for job in jobs:jobs_input.add_item(Civ.job_name(job,int(sim.s.era)))
				jobs_input.select(maxi(0,jobs.find(a.role)))
				side.add_child(jobs_input)
				_button(side,"Asignar oficio",func():_notify(sim.assign_job(int(a.id),jobs[jobs_input.selected]));_refresh_side())
		if not sim.can_govern():_button(side,"Pedir apoyo para recuperar el trono",func():_notify(sim.gather_support(a.id));_refresh_side())
		elif a.house==sim.s.house and a.age>=16:
			if a.role!="Guardián":_button(side,"Reclutar como guardián",func():_notify(sim.recruit(a.id));_refresh_side())
			else:_button(side,"Volver al trabajo civil",func():_notify(sim.dismiss(a.id));_refresh_side())

	_section(side,"Estado personal")
	for entry in [["Salud",a.health],["Saciedad",100-a.hunger],["Energía",a.energy],["Ánimo",a.mood],["Lealtad",a.loyalty],["Moral",a.get("morale",80)]]:
		var box=_hbox(side,10);var label=_label(box,entry[0],13,MUTED);label.custom_minimum_size.x=80
		var bar=ProgressBar.new();bar.max_value=100;bar.value=entry[1];bar.show_percentage=false;bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.custom_minimum_size.y=12;box.add_child(bar)
		_label(box,str(int(entry[1])),12,TEXT)
	var traits=[]
	for item in [[0,"Valiente","Prudente"],[1,"Curioso","Tradicional"],[2,"Sociable","Reservado"],[3,"Resistente","Delicado"]]:
		traits.append(item[1] if a.traits[item[0]]>0.5 else item[2])
	_paragraph(side,", ".join(traits),13,GOLD)
	if a.role=="Guardián":
		_paragraph(side,"Especialidad: "+{"guard":"Guardián","spearman":"Lancero","archer":"Arquero"}.get(a.get("unit","guard"),"Guardián"),14,GOLD)
		if sim.can_govern() and a.house==sim.s.house:
			for unit in ["spearman","archer"]:
				var kind=unit
				_button(side,"Formar como "+("lancero" if unit=="spearman" else "arquero"),func():_notify(sim.specialize(int(a.id),kind));_refresh_side())
	if a.role=="Guardián":_paragraph(side,"Equipo nivel %d · Experiencia militar %.1f" % [int(a.get("equipment",0)),float(a.skills[2])],13,TEXT)

	_section(side,"Hogar y relaciones")
	var partner=sim.person(int(a.partner))
	if not partner.is_empty():_button(side,"Pareja: "+partner.name,func():_select_person(int(partner.id)))
	for contact in sim.social_contacts(int(a.id)):
		_button(side,"%s · %s %d" % [contact.name,"Afinidad" if contact.score>=0 else "Conflicto",int(contact.score)],func():_select_person(int(contact.id)))
	if a.id!=sim.s.player:
		_section(side,"Qué le importa")
		var mind=a.get("mind",{})
		_paragraph(side,"Aspira a "+CitizenMind.goal_label(str(mind.get("goal","craft")))+".",15,GOLD)
		_paragraph(side,"«"+sim.citizen_opinion(int(a.id))+"»",14,TEXT)
		var grievance=float(mind.get("grievance",0))
		_paragraph(side,"Descontento: "+("Alto" if grievance>=60 else "Moderado" if grievance>=25 else "Bajo"),13,MUTED)
	_section(side,"Qué está considerando")
	for thought in a.thoughts:_label(side,thought.task+" · "+str(thought.value),13,MUTED)
	_section(side,"Recuerdos")
	for memory in a.memories:_paragraph(side,"Año "+str(int(memory.month/12)+1)+" · "+memory.text,13,MUTED)
	if a.memories.is_empty():_paragraph(side,"Sus primeras experiencias todavía están por llegar.",13)
	if sim.can_govern() and a in sim.living_children(int(sim.s.player)):
		_section(side,"Educación y sucesión")
		_button(side,"Designar heredero",func():_notify(sim.designate(a.id));_refresh_side())
		_button(side,"Formación diplomática · 8 alimentos",func():_notify(sim.educate(a.id,false)))
		_button(side,"Formación militar · 8 alimentos",func():_notify(sim.educate(a.id,true)))

func _army_panel():
	_label(side,"La guardia del clan",23,TEXT,true)
	var stats=sim.army_report()
	if sim.incoming_raiders()>0:_paragraph(side,"Alerta: %d guerreros rivales marchan hacia tus tierras." % sim.incoming_raiders(),15,GOLD)
	_label(side,"%d soldados · %d en campaña" % [int(stats.soldiers),int(stats.field)],18,GOLD)
	_paragraph(side,"Moral media %d / 100 · Fuerza aproximada %d" % [int(stats.morale),int(stats.power)],14,TEXT)
	_paragraph(side,"Cada soldado deja de trabajar en el campo o en su taller. En campaña consume dos alimentos al mes; si falta comida, cae la moral y puede retirarse.",14)
	if not sim.can_govern():
		_paragraph(side,"Ya no controlas al ejército. Recupera el trono para impartir órdenes.",14,GOLD)
		return
	_section(side,"Instrucción")
	_button(side,"Entrenar guardia · cada 3 meses",func():_notify(sim.train_army());_refresh_side())
	_paragraph(side,"2 alimentos y 1 madera por soldado en casa. El equipo fabricado permite equipar a la guardia. A partir de los metales también necesita un campo de entrenamiento. No se entrena a soldados desplegados.",13)
	_section(side,"Órdenes de campaña")
	for order in ["Avanzar","Defender","Retirada"]:
		_button(side,("●  " if sim.s.get("war_order","Avanzar")==order else "○  ")+order,func():_notify(sim.war_command(order));_refresh_side())
	for r in sim.s.relations:
		if r.status=="war":
			var target_id=int(r.house)
			_button(side,"Marchar contra "+sim.s.families[target_id-1].name,func():_notify(sim.war_command("Avanzar",target_id));_refresh_side())
			_label(side,"Control del campamento: %d%%" % int(r.get("siege",0)),14,GOLD)
			var siege_bar=ProgressBar.new();siege_bar.max_value=100;siege_bar.value=float(r.get("siege",0));siege_bar.show_percentage=false;side.add_child(siege_bar)
	_paragraph(side,"Para someter un campamento, conserva al menos dos soldados con moral suficiente cerca de él y reduce sus defensores. Retirarte hace perder el control ganado.",13)
	_section(side,"Soldados")
	for a in sim.s.agents:
		if a.house==sim.s.house and a.role=="Guardián":
			_button(side,a.name+" · %d moral · equipo %d" % [int(a.get("morale",80)),int(a.get("equipment",0))],func():_select_person(a.id))
	_section(side,"Reclutamiento")
	_paragraph(side,"Selecciona a cualquier adulto en la pestaña Pueblo y pulsa «Reclutar». El precio de incorporar a alguien son 7 alimentos y 5 maderas.",13)

func _economy_panel():
	_label(side,"El almacén del clan",23,TEXT,true)
	_paragraph(side,"Balance neto del último mes: incluye producción, consumo, obras, comercio y decisiones. Los habitantes siguen trabajando mientras avanzas.",14)
	var names={"food":"Alimentos","wood":"Madera","stone":"Piedra","knowledge":"Conocimiento"}
	var history=sim.s.economy.history
	for key in Sim.ECON_KEYS:
		var amount=float(sim.s.resources[key])
		var change=float(history[0].delta[key]) if not history.is_empty() else 0.0
		var line=_hbox(side,8)
		_label(line,names[key],15,TEXT)
		var fill=Control.new();fill.size_flags_horizontal=Control.SIZE_EXPAND_FILL;line.add_child(fill)
		_label(line,"%d (%s%.1f)" % [int(amount),"+" if change>=0 else "",change],14,Color("b4cc9b") if change>=0 else Color("e0a092"))
	_section(side,"Organización del trabajo")
	for job in Sim.CIVIL_JOBS:
		var count=0
		for a in sim.s.agents:
			if a.house==sim.s.house and a.role==job and a.health>0:count+=1
		_label(side,job+" · "+str(count),14,MUTED)
	if sim.can_govern():
		_button(side,"Consejo automático: "+("Activo" if sim.s.economy.auto_jobs else "Desactivado"),func():_notify(sim.toggle_auto_jobs());_refresh_side())
		_paragraph(side,"Si falta un recurso, el consejo puede trasladar a un trabajador de un oficio con excedente. Nunca recluta ni cambia a tu personaje.",13)
	_section(side,"Últimos seis meses")
	if history.is_empty():_paragraph(side,"Aún no ha terminado el primer mes.",13)
	for entry in history.slice(0,6):
		_paragraph(side,"Mes %d · comida %.1f · madera %.1f · piedra %.1f" % [int(entry.month),entry.delta.food,entry.delta.wood,entry.delta.stone],13)

func _life_panel():
	var p=sim.player()
	_label(side,"Una vida en el valle",23,TEXT,true)
	_paragraph(side,"Puedes trabajar, visitar a tu familia y participar en las obras. Acércate a los recursos antes de recogerlos.",14)
	_label(side,p.name+" · %d años · %s" % [int(p.age),p.role],16,GOLD)
	for entry in [["Salud",p.health],["Energía",p.energy],["Saciedad",100-p.hunger]]:
		_label(side,"%s: %d / 100" % [entry[0],int(entry[1])],14,TEXT)
	if Districts.Visit.active(sim):
		_button(side,"Cambiar apariencia",_appearance)
		_button(side,"Mochila y caminos",_foreign_journey,true)
		if Districts.Visit.arrived(sim):_button(side,"Descansar junto a la hoguera",func():_notify(sim.rest_player());_refresh_side())
		return
	_section(side,"Trabajar personalmente")
	_paragraph(side,"Un turno cada seis horas del mundo. Lo recogido permanece en la mochila hasta regresar al poblado." if Districts.outside(sim) else "Un turno cada seis horas del mundo. El trabajo requiere unos segundos junto al recurso. Si gobiernas, la producción va al almacén. Si eres ciudadano, recibes provisiones personales.",13)
	for entry in [["food","Recoger alimento"],["wood","Cortar madera"],["stone","Extraer piedra"],["fish","Pescar"]]:
		_button(side,entry[1],func():_find_work(entry[0]))
	if not Districts.outside(sim) and p.age>=16 and sim.era_for(int(p.house))>=2:_button(side,"Trabajar un campo de cultivo",func():_find_work("farm"))
	if sim.can_govern():_button(side,"Ayudar en una construcción cercana",func():_notify(sim.help_construction());_refresh_side())
	_button(side,"Cambiar apariencia",_appearance)
	_button(side,"Cazar un animal cercano",_find_hunt)
	_button(side,"Descansar en el campamento" if Districts.outside(sim) else "Descansar junto a la hoguera",func():_notify(sim.rest_player());_refresh_side())
	if not sim.can_govern():_label(side,"Provisiones personales: %d" % int(sim.s.personal_food),14,GOLD)
	if not preferences.values.advanced and Journey.stage(sim)<4:return
	_section(side,"Personas cercanas a ti")
	for contact in sim.social_contacts(int(p.id)):
		_button(side,"%s · %d" % [contact.name,int(contact.score)],func():_select_person(int(contact.id)))
	var partner=sim.person(int(p.partner))
	if not partner.is_empty():_button(side,"Visitar a "+partner.name,func():_select_person(int(partner.id)))
	for id in p.children:
		var child=sim.person(int(id))
		if not child.is_empty():_button(side,"Hijo/a: "+child.name,func():_select_person(int(child.id)))
	_section(side,"Mi personaje")
	_button(side,"Ver perfil completo",func():_select_person(int(p.id)))

func _family_panel():
	_label(side,"Tu familia y tu linaje",23,TEXT,true)
	_paragraph(side,"Tu pareja comparte hogar contigo. Tus hijos vivos pueden sucederte; un hijo menor continúa bajo regencia. Los demás familiares no sustituyen a un hijo si el linaje queda sin descendencia.",14,TEXT)
	_paragraph(side,"Solo personalizaste al fundador. Quienes le sucedan heredarán una identidad formada durante su vida.",14)
	var king=sim.player()
	var partner=sim.person(int(king.partner));_paragraph(side,"Pareja: "+str(partner.get("name","Sin pareja actual")),15,GOLD)
	var children=sim.living_children(int(king.id));_paragraph(side,"Hijos vivos: %d" % children.size(),15,TEXT)
	var heir=sim.person(int(sim.s.heir))
	if not heir.is_empty():_paragraph(side,"Siguiente heredero: %s · %d años" % [heir.name,int(heir.age)],15,GOLD)
	_label(side,"Capítulo "+str(sim.s.chapter)+" · "+king.name,16,GOLD)
	if not sim.can_govern():_paragraph(side,"Tu linaje está fuera del poder. Sigues viviendo como ciudadano.",14,GOLD)
	for a in sim.s.agents:
		if a.royal and a.house==king.house:
			var relation=("Gobernante" if sim.can_govern() else "Ciudadano") if a.id==sim.s.player else "Heredero designado" if a.id==sim.s.heir else "Pareja" if a.id==king.partner else "Hijo/a" if int(a.id) in king.children else "Progenitor" if int(a.id) in king.parents else "Familia"
			_button(side,a.name+" · "+str(int(a.age))+" años",func():_select_person(a.id))
			_paragraph(side,relation+" · Generación "+str(a.generation),12,GOLD)
	_section(side,"El siguiente reinado")
	_paragraph(side,"Al morir continúas como uno de tus hijos vivos. Si no quedan hijos vivos, acaba la partida. Un menor conserva su identidad bajo regencia.",14,GOLD)
	_paragraph(side,"Los herederos pueden asumir el gobierno desde los 16 años. Al abdicar continúas como el sucesor y conservas poblado, relaciones y decisiones.",14)
	_button(side,"Abdicar en un hijo adulto",func():_confirm_abdication())
	if sim.can_govern():_button(side,"Dejar la corona y vivir como ciudadano",_confirm_citizen)
	_section(side,"Quienes estuvieron aquí")
	for dead in sim.s.memorial.slice(0,8):_paragraph(side,dead.name+" · "+str(dead.age)+" años",13)

func _neighbors_panel():
	for link in sim.s.frontiers:
		var status={"peace":"paz","war":"guerra","vassal":"acuerdo de tributo"}.get(link.status,"paz")
		_paragraph(side,sim.s.families[int(link.a)-1].name+" y "+sim.s.families[int(link.b)-1].name+" · "+status,14,GOLD)
	_label(side,"Más allá de tu hoguera",22,TEXT,true)
	_paragraph(side,"Cada clan tiene un nombre, un gobernante y unas relaciones que cambian con tus decisiones.",14)
	for relation in sim.s.relations:
		var family=sim.s.families[int(relation.house)-1]
		_section(side,family.name)
		var leader=sim.person(int(family.leader))
		_paragraph(side,"Gobierna "+leader.get("name","el consejo")+" · Opinión "+str(int(relation.opinion)),13,TEXT)
		var stock=sim._rival_stock(int(relation.house))
		_paragraph(side,"Reservas: %d alimentos · %d madera · %d piedra" % [int(stock.food),int(stock.wood),int(stock.stone)],13,MUTED)
		_label(side,{"peace":"En paz","trade":"Acuerdo comercial","war":"En guerra","vassal":"Acepta tu autoridad"}.get(relation.status,"En paz"),14,GOLD)
		var target=int(relation.house)
		var report=sim.clan_report(target)
		_paragraph(side,"%d habitantes · %d guardianes · %d desplegados" % [report.population,report.guards,report.field],13,TEXT)
		var intentions={"recover":"Recuperar reservas","prosper":"Desarrollar el poblado","trade":"Comerciar","defend":"Defender sus hogares","raid":"Preparar una ofensiva","peace":"Buscar la paz","tribute":"Pagar tributo","quiet":"Observar la frontera"}
		_label(side,"Consejo: "+str(intentions.get(report.intent,"Observar")),14,GOLD)
		_paragraph(side,str(report.reason),13,TEXT)
		if report.truce_until>int(sim.s.month):_paragraph(side,"Tregua: quedan %d meses. Romperla cuesta legitimidad." % (report.truce_until-int(sim.s.month)),13,GOLD)
		if report.population==0 or not sim.can_govern():continue
		if relation.status=="war":
			if report.peace_offer:_button(side,"Aceptar su tregua · sin coste",func():_notify(sim.peace(target));_refresh_side(),true)
			else:_button(side,"Negociar la paz · 12 alimentos",func():_notify(sim.peace(target));_refresh_side())
			_button(side,"Ver ejército",func():_open_tab("Ejército"))
		elif not relation.captured:
			if relation.status!="trade":_button(side,"Proponer intercambios",func():_notify(sim.trade(target));_refresh_side())
			_button(side,"Enviar provisiones · 10 alimentos",func():_notify(sim.diplomatic_gift(target));_refresh_side())
			_button(side,"Declarar guerra · 15 alimentos",func():_war_confirmation(target))

func _dialog(title: String, width: int = 540) -> VBoxContainer:
	if is_instance_valid(modal):
		modal.hide();modal_history.append(modal)
		if modal_history.size()>8:modal_history.pop_front().queue_free()
	else:pending_modal_pause=paused
	paused=true
	if mode=="play" and is_instance_valid(world):world.set_background_idle(true)
	modal=Window.new();modal.title=title
	var available=Vector2i(get_viewport_rect().size)-Vector2i(24,24)
	modal.size=Vector2i(mini(width,available.x),mini(560,available.y));modal.min_size=Vector2i(mini(380,available.x),mini(260,available.y));modal.transient=true;modal.exclusive=true
	modal.wrap_controls=false
	add_child(modal)
	var margin=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["margin_left","margin_right","margin_top","margin_bottom"]:margin.add_theme_constant_override(key,24)
	modal.add_child(margin)
	var back=ColorRect.new();back.color=PANEL;back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);back.mouse_filter=Control.MOUSE_FILTER_IGNORE;modal.add_child(back);modal.move_child(back,0)
	var scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;margin.add_child(scroll)
	var col=_vbox(scroll,12);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if not modal_history.is_empty():_button(col,"← Atrás",_modal_back)
	modal.close_requested.connect(_close_dialog)
	modal.popup_centered();Language.refresh.call_deferred(self)
	return col

func _close_dialog():
	for window in modal_history:
		if is_instance_valid(window):window.queue_free()
	modal_history.clear()
	if is_instance_valid(modal):modal.hide();modal.queue_free();modal=null
	paused=pending_modal_pause
	if mode=="play" and is_instance_valid(world):world.set_background_idle(false)
	_refresh_hud();_refresh_side()

func _council():
	if not sim.can_govern():_notify("El consejo ya no te obedece. Recupera el trono para decidir.");return
	var content=_dialog("El consejo del clan",570)
	if sim.s.pending.is_empty():
		_label(content,"La hoguera está en calma",25,TEXT,true)
		_paragraph(content,"Los próximos asuntos surgirán de las reservas, las relaciones y la vida de tu familia. Mientras tanto, puedes caminar, construir o hablar con tus vecinos.",16,TEXT)
		_button(content,"Volver al poblado",_close_dialog,true)
	else:
		var dilemma=sim.s.pending
		_label(content,dilemma.speaker.to_upper(),12,GOLD)
		_paragraph(content,dilemma.title,25,TEXT)
		_paragraph(content,dilemma.body,16,TEXT)
		for i in range(dilemma.choices.size()):
			var button=_button(content,dilemma.choices[i].text,func():
				var error=sim.choice_error(i)
				if not error.is_empty():_notify(error);return
				_notify(sim.resolve_choice(i));_close_dialog();_save())
			button.disabled=not sim.choice_error(i).is_empty()
			_paragraph(content,sim.choice_error(i) if button.disabled else sim.choice_summary(i),12,GOLD if button.disabled else MUTED)
			button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			button.custom_minimum_size.y=53

func _confirm_abdication():
	if sim.eligible_heirs().is_empty():_notify("Para abdicar necesitas un hijo vivo que haya cumplido dieciséis años.");return
	var content=_dialog("Una nueva generación")
	_label(content,"El legado cambia de manos",25,TEXT,true)
	_paragraph(content,"Continuarás como "+sim.eligible_heirs()[0].name+". La identidad del sucesor no se puede editar: es el resultado de su vida en el clan.",16,TEXT)
	_button(content,"Entregar el gobierno",func():_notify(sim.abdicate());world.follow=true;selected=0;_close_dialog();_save(),true)
	_button(content,"Seguir gobernando",_close_dialog)

func _war_confirmation(house: int):
	if not sim.can_govern():_notify("Necesitas recuperar tu autoridad antes de movilizar la guardia.");return
	var content=_dialog("Preparar una incursión")
	_label(content,"El coste de una guerra",25,TEXT,true)
	_paragraph(content,"Enviarás a tus guardianes hacia "+sim.s.families[house-1].name+". Cada soldado deja de producir, necesita alimento en campaña y puede perder moral o morir. Abre la pestaña Ejército para entrenar y dar órdenes.",16,TEXT)
	_button(content,"Movilizar a los guardianes",func():_notify(sim.declare_war(house));_close_dialog(),true)
	_button(content,"Mantener la paz",_close_dialog)


func _menu():
	var content=_dialog("Partida")
	_label(content,"Partida en pausa",25,TEXT,true)
	if Journey.available(sim,"Mundo",bool(preferences.values.advanced)):_button(content,"Mundo y exploración",func():_close_dialog();_planet())
	var eco=CheckButton.new();eco.text="Modo ahorro (30 FPS)";eco.button_pressed=Engine.max_fps==30;eco.toggled.connect(func(on):preferences.set_value("eco",on);Engine.max_fps=30 if on else 60);content.add_child(eco)
	_button(content,"Ajustes de pantalla y accesibilidad",_settings)
	_button(content,"Guardados y recuperación",_save_browser)
	_button(content,"Controles y ayuda",func():_close_dialog();_show_help())
	_button(content,"Guardar y continuar",func():
		if _save():_close_dialog())
	_button(content,"Volver al menú principal",func():
		if _save():_close_dialog();_main_menu())
	_button(content,"Cerrar el juego",func():
		if _save():get_tree().quit())
	_button(content,"Volver",_close_dialog)

func _save(quiet: bool=false) -> bool:
	if sim.s.is_empty() or smoke_mode:return false
	sim.s.month_progress=month_clock
	if Save.save_state(sim,Save.autosave_path(save_slot) if quiet else Save.slot_path(save_slot)):
		autosave_dirty=false;save_clock=0;last_save_text="" if quiet else "Guardado · "+Time.get_time_string_from_system().left(5)
		if not quiet:_notify("Partida %d guardada. Se conservan hasta dos copias anteriores." % save_slot)
		return true
	_notify(Save.last_error+" La partida sigue abierta.")
	if is_instance_valid(modal):modal.title="No se pudo guardar · "+Save.last_error
	return false

func _notify(text: String):
	toast.text=text;toast_time=5.0;toast_panel.show()

func _process(dt):
	# Spanish is the canonical UI language. Explicit locale switches still
	# refresh the entire tree; only English needs periodic dynamic translation.
	if Language.locale=="en":
		language_clock+=dt
		if language_clock>=0.2:language_clock=0;Language.refresh(self)
	if toast_time>0:
		toast_time-=dt
		if toast_time<=0:toast.text="";toast_panel.hide()
	if mode!="play" or sim.s.is_empty():return
	_sync_district()
	if bool(sim.s.get("game_over",false)):
		paused=true
		if not game_over_shown:_game_over()
		return
	action_cooldown=maxf(0,action_cooldown-dt)
	if not paused and not is_instance_valid(modal):
		var direction=Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):direction.y-=1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):direction.y+=1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):direction.x-=1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):direction.x+=1
		var pads=Input.get_connected_joypads()
		if not pads.is_empty():
			var axis=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
			if axis.length()>0.22:direction+=axis
		if direction.length_squared()>0:
			_cancel_walk();sim.move_player(direction,minf(dt,0.08));world.follow=true
		else:_advance_walk(minf(dt,0.08))
		# Fixed simulation steps reduce route churn and keep high-speed combat consistent.
		step_clock=minf(1.0,step_clock+minf(dt,0.25)*speed)
		while step_clock>=0.1:
			step_clock-=0.1
			sim.advance_movement(0.1)
			Clock.advance(sim,0.1)
			month_clock=float(sim.s.get("month_progress",0))
		_sync_district()
		autosave_dirty=true
		if not str(sim.s.get("last_work_message","")).is_empty():_notify(sim.s.last_work_message);sim.s.erase("last_work_message")
	ui_clock+=dt;save_clock+=dt
	if ui_clock>=0.5:ui_clock=0;_refresh_hud()
	if save_clock>=30:
		save_clock=0
		if not smoke_mode and not is_instance_valid(modal) and autosave_dirty:
			_save(true)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_F11:
		_toggle_fullscreen();return
	if mode!="play":return
	if bool(sim.s.get("game_over",false)):return
	if is_instance_valid(modal):
		if (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B):_close_dialog()
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_START:_menu()
		elif event.button_index==JOY_BUTTON_B:_hide_context();world.placing="";_cancel_walk()
		elif event.button_index==JOY_BUTTON_X:_talk_nearby()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F:world.follow=true
		if event.keycode==KEY_M:_open_tab("Mundo")
		if event.keycode==KEY_C:_open_tab("Comarcas")
		if event.keycode==KEY_B:_open_tab("Construir")
		if event.keycode==KEY_TAB:_open_tab("Pueblo")
		if event.keycode==KEY_ESCAPE:
			if not world.placing.is_empty():world.placing="";_notify("Orden de construcción cancelada.")
			elif is_instance_valid(modal):_close_dialog()
			elif is_instance_valid(context_panel) and context_panel.visible:_hide_context()
			elif not walk_route.is_empty():_cancel_walk()
			else:_menu()
		if event.keycode==KEY_P:paused=not paused;_refresh_hud()
		if event.keycode==KEY_E and not paused:_talk_nearby()
		if event.keycode==KEY_SPACE and not paused and action_cooldown<=0:action_cooldown=0.55;_notify(sim.attack())
		

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and preferences.values.auto_pause and not smoke_mode:
		if not is_instance_valid(modal) and not paused:paused=true;_refresh_hud()
	if what==NOTIFICATION_APPLICATION_PAUSED and mode=="play" and not smoke_mode:_save(true)
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if mode=="play" and not smoke_mode and not sim.s.is_empty():
			if not _save():return
		get_tree().quit()

func _screen_changed():
	var pixels=get_tree().root.size
	get_tree().root.content_scale_size=pixels
	call_deferred("_relayout")

func _relayout():
	if mode=="play" and is_instance_valid(nav_grid):_responsive_play()
	elif mode=="creator" and is_instance_valid(creator_body):_responsive_creator()
	elif mode=="title" and is_instance_valid(title_layout):_responsive_title()
	toast_panel.offset_left=-minf(300,size.x*0.5-12);toast_panel.offset_right=minf(300,size.x*0.5-12)

# Keep the atlas visible behind a centered, wider menu on tall screens.
# Resizing never rebuilds the menu or reloads saved-game summaries.
func _responsive_title():
	var vertical_layout=size.y>size.x
	title_layout.alignment=BoxContainer.ALIGNMENT_CENTER if vertical_layout else BoxContainer.ALIGNMENT_BEGIN
	title_panel.size_flags_horizontal=Control.SIZE_SHRINK_CENTER if vertical_layout else Control.SIZE_SHRINK_BEGIN
	title_panel.custom_minimum_size.x=minf(480.0,maxf(0.0,size.x-64.0)) if vertical_layout else 300.0
	title_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if vertical_layout else HORIZONTAL_ALIGNMENT_LEFT
	title_tagline.horizontal_alignment=title_heading.horizontal_alignment

func _responsive_creator():
	var narrow=size.x<980
	creator_body.vertical=narrow
	creator_form_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if narrow else ScrollContainer.SCROLL_MODE_AUTO
	creator_right.custom_minimum_size=Vector2(0,640) if narrow else Vector2(370,0)
	creator_map_panel.custom_minimum_size.y=440 if narrow else 0

func _responsive_play():
	compact_layout=size.x<1000
	var top_height=136.0 if compact_layout else 76.0
	var dock_height=124.0 if compact_layout else 74.0
	nav_grid.columns=2 if compact_layout else 4
	if compact_layout and resource_row.get_parent()==header_row:
		header_row.remove_child(resource_row);header_column.add_child(resource_row)
	elif not compact_layout and resource_row.get_parent()!=header_row:
		header_column.remove_child(resource_row);header_row.add_child(resource_row);header_row.move_child(resource_row,1)
	for button in nav_grid.get_children():button.custom_minimum_size=Vector2(44,48)
	_dock(header_panel,0,0,1,0,Vector4(10,8,-10,top_height))
	_dock(nav_panel,0,1,1,1,Vector4(10,-dock_height,-10,-10))
	# Portrait uses a bottom sheet; landscape retains a side drawer.
	# Leave the top of the world visible and never cover the primary dock.
	var portrait_layout=size.y>size.x
	var drawer_height=minf(520.0,size.y*0.48)
	if portrait_layout:
		var drawer_width=minf(600.0,size.x-24.0)
		_dock(context_panel,0.5,1,0.5,1,Vector4(-drawer_width*0.5,-dock_height-8-drawer_height,drawer_width*0.5,-dock_height-8))
	else:
		var drawer_width=minf(372.0,size.x-24.0)
		_dock(context_panel,1,0,1,1,Vector4(-drawer_width-10,top_height+8,-10,-dock_height-8))
	world.compact=compact_layout
	world.reduced_motion=preferences.values.reduced_motion
	world.minimap_top=top_height+16
	world.minimap_visible=false
	_dock(hint_panel,0,0,0,0,Vector4(12,top_height+160,246,top_height+220))
	hint_panel.visible=false
	var guide_top=top_height+12
	_dock(guide_panel,0,0,0,0,Vector4(12,guide_top,282,guide_top+132))
	guide_panel.visible=bool(sim.s.get("tutorial",true)) and not (compact_layout and context_panel.visible)
	_dock(save_status,1,1,1,1,Vector4(-280,-dock_height-24,-14,-dock_height-6))
	save_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_dock(alert_button,0.5,0,0.5,0,Vector4(-190,top_height+10,190,top_height+56))
	if compact_layout:_dock(alert_button,0,1,1,1,Vector4(12,-dock_height-60,-12,-dock_height-14))
	touch_bar.visible=(preferences.values.touch_controls or DisplayServer.is_touchscreen_available()) and not (compact_layout and context_panel.visible)
	_dock(touch_bar,0,1,0,1,Vector4(12,-dock_height-58,260,-dock_height-10))
	if compact_layout and context_panel.visible:_dock(alert_button,0,0,1,0,Vector4(12,top_height+10,-12,top_height+56))
	elif touch_bar.visible and compact_layout:_dock(alert_button,0,0,1,0,Vector4(12,top_height+184,-12,top_height+230))
	var toast_bottom=-dock_height-32.0
	if portrait_layout and context_panel.visible:
		toast_bottom=-dock_height-8-drawer_height-12
	toast_panel.offset_top=toast_bottom-58;toast_panel.offset_bottom=toast_bottom

func _toggle_fullscreen():
	var enabled=DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_FULLSCREEN
	preferences.set_value("fullscreen",enabled)
	if DisplayServer.get_name()!="headless":DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)

func _settings():
	var content=_dialog("Ajustes",560)
	_paragraph(content,"A tu manera",28,GOLD)
	var languages=_hbox(content,8)
	for entry in [["es","Español"],["en","English"]]:
		var code=str(entry[0]);_button(languages,entry[1],func():_language(code))
	var options=[["advanced","Mostrar todas las opciones"],["eco","Ahorrar energía · 30 FPS"],["large_text","Texto e interfaz más grandes"],["touch_controls","Mostrar controles táctiles"],["reduced_motion","Reducir animaciones"],["auto_pause","Pausar al cambiar de aplicación"]]
	for option in options:
		var key=option[0]
		var check=CheckButton.new();check.text=option[1];check.custom_minimum_size.y=44;check.button_pressed=preferences.values[key]
		check.toggled.connect(func(enabled):
			preferences.set_value(key,enabled)
			Engine.max_fps=30 if preferences.values.eco else 60
			get_tree().root.content_scale_factor=1.13 if preferences.values.large_text else 1.0
			_relayout())
		content.add_child(check)
	_button(content,"Alternar pantalla completa · F11",_toggle_fullscreen)
	_paragraph(content,"En pantalla táctil: toca para seleccionar o caminar; arrastra para mover el mapa y separa dos dedos para ampliar. Con mando: palanca izquierda para caminar, X para hablar y Start para abrir el menú.",14)
	_section(content,"Conversaciones")
	_paragraph(content,"La IA integrada responde sin descargas ni esperas de red. Ollama es opcional, para lenguaje más libre.",14)
	var external=CheckButton.new();external.text="Usar Ollama (opcional)";external.button_pressed=bool(preferences.values.local_external);content.add_child(external)
	external.toggled.connect(func(enabled):preferences.set_value("local_external",enabled))
	_paragraph(content,"Si Ollama tarda más de 6 segundos al conversar, se usa la respuesta integrada. Prepara el modelo aquí antes de jugar.",13,MUTED)
	var model=LineEdit.new();model.text=str(preferences.values.local_model);model.placeholder_text="Nombre del modelo local instalado";model.custom_minimum_size=Vector2(230,44);content.add_child(model)
	# Commit a typed model name on completion, not one disk write per letter.
	model.max_length=100
	var commit_model=func():preferences.set_value("local_model",model.text.strip_edges())
	model.text_submitted.connect(func(_value):commit_model.call())
	model.focus_exited.connect(commit_model)
	var compact_model=CheckButton.new();compact_model.text="Reducir retención del modelo local";compact_model.custom_minimum_size.y=44
	compact_model.button_pressed=bool(preferences.values.local_low_memory)
	compact_model.toggled.connect(func(enabled):preferences.set_value("local_low_memory",enabled))
	content.add_child(compact_model)
	_paragraph(content,"Reduce el historial enviado y libera antes el modelo de la memoria. Puede aumentar la espera al volver a conversar.",13,MUTED)
	var model_status=_paragraph(content,"Modelo en pausa temporal; puedes volver a probarlo aquí." if Narrator.cooldown_remaining(model.text)>0 else "",13)
	var model_test={"request":null}
	var choose=OptionButton.new();choose.custom_minimum_size.y=44;choose.hide();content.add_child(choose)
	choose.item_selected.connect(func(index):model.text=choose.get_item_text(index);preferences.set_value("local_model",model.text))
	var detect=func():
		if is_instance_valid(model_test.request):return
		var window=modal;var request=Narrator.new();add_child(request);model_test.request=request;model_status.text="Buscando modelos en este equipo…"
		var on_hide=func():
			if not window.visible and is_instance_valid(request):request.abort()
		window.visibility_changed.connect(on_hide)
		var names=await request.models()
		if is_instance_valid(window):window.visibility_changed.disconnect(on_hide)
		model_test.request=null;request.queue_free()
		if not is_instance_valid(window) or window!=modal or not window.visible:return
		choose.clear()
		if names.is_empty():model_status.text="No hay modelos locales disponibles. Instala y ejecuta Ollama con un modelo de lenguaje para activar esta opción.";choose.hide();return
		for name_value in names:choose.add_item(name_value)
		if model.text.is_empty():model.text=names[0];preferences.set_value("local_model",model.text)
		choose.select(names.find(model.text))
		choose.show();model_status.text="Selecciona un modelo";Language.refresh(self)
	var detect_button=_button(content,"Buscar modelos instalados",detect)
	var prepare_button=_button(content,"Preparar y probar modelo",func():pass,true)
	var cancel_test=_button(content,"Cancelar prueba",func():
		if is_instance_valid(model_test.request):model_test.request.abort())
	cancel_test.hide()
	prepare_button.pressed.connect(func():
		if is_instance_valid(model_test.request):return
		var chosen=model.text.strip_edges()
		commit_model.call()
		if chosen.is_empty():model_status.text="Selecciona un modelo en Ajustes.";return
		var window=modal;var narrator=Narrator.new();narrator.low_memory=bool(preferences.values.local_low_memory);add_child(narrator);model_test.request=narrator
		prepare_button.disabled=true;detect_button.disabled=true;model.editable=false;choose.disabled=true;cancel_test.show()
		model_status.text="Cargando y probando el modelo local…"
		var on_hide=func():
			if not window.visible and is_instance_valid(narrator):narrator.abort()
		window.visibility_changed.connect(on_hide)
		var ok=await narrator.prepare(chosen)
		if is_instance_valid(window):window.visibility_changed.disconnect(on_hide)
		var detail=narrator.timing_text() if ok else narrator.last_error
		Narrator.note_result(chosen,ok,narrator.last_error)
		model_test.request=null;narrator.queue_free()
		if not is_instance_valid(window):return
		prepare_button.disabled=false;detect_button.disabled=false;model.editable=true;choose.disabled=false;cancel_test.hide()
		if not window.visible or window!=modal:return
		model_status.text=("Modelo preparado. " if ok else "")+detail;Language.refresh(self))
	_button(content,"Listo",func():commit_model.call();_close_dialog(),true)

func _save_browser():
	var content=_dialog("Mis historias",590)
	_paragraph(content,"Cada clan, su historia",26,GOLD)
	for slot in [1,2,3]:
		var info=Save.slot_summary(sim,slot)
		_section(content,"Historia %d" % slot)
		if info.is_empty():
			_paragraph(content,"No hay una historia válida en esta ranura.",14)
			continue
		_paragraph(content,"%s · año %d · capítulo %d" % [info.clan,int(info.month/12)+1,info.chapter],17,TEXT)
		var stamp="Guardado de una versión anterior"
		if int(info.saved_at)>0:stamp=Time.get_datetime_string_from_unix_time(int(info.saved_at)).replace("T"," · ")+" UTC"
		_paragraph(content,stamp+(" · copia recuperable" if info.recovered else ""),12)
		_button(content,"Continuar esta historia",func():_load_confirmation(slot))
		_button(content,"Borrar esta historia",func():_delete_confirmation(slot))
		var backup=Save.file_summary(sim,Save.slot_path(slot)+".bak")
		if backup.is_empty():backup=Save.file_summary(sim,Save.slot_path(slot)+".bak2")
		if not backup.is_empty():
			_button(content,"Recuperar guardado manual anterior · año %d" % (int(backup.month/12)+1),func():_load_confirmation(slot,backup.path))
	_button(content,"Volver",_close_dialog)

func _delete_confirmation(slot: int):
	var content=_dialog("Borrar historia %d" % slot,500)
	_paragraph(content,"Se borrarán el guardado, el autoguardado y sus copias de esta ranura.",17,TEXT)
	var remove=func():
		if not Save.delete_slot(slot):_notify(Save.last_error);return
		_notify("La historia se ha borrado.")
		if mode=="play" and save_slot==slot:_close_dialog();_main_menu()
		else:_save_browser()
	_button(content,"Borrar esta historia",remove)
	_button(content,"Cancelar",_save_browser,true)

func _load_confirmation(slot: int, path: String=""):
	# Read the selected version before saving the open game can rotate its backups.
	var replacement=Sim.new()
	var loaded=Save.load_slot(replacement,slot) if path.is_empty() else Save.load_file(replacement,path)
	if not loaded:_notify(Save.last_error);return
	var recovered=not Save.last_error.is_empty()
	if mode=="play":
		var content=_dialog("Cambiar de historia",500)
		_paragraph(content,"Se guardará la partida actual antes de cargar la elegida.",18,TEXT)
		_button(content,"Guardar y cargar",func():
			if _save():_apply_history(replacement,slot,recovered),true)
		_button(content,"Cancelar",_close_dialog)
	else:_apply_history(replacement,slot,recovered)

func _apply_history(replacement, slot: int, recovered: bool):
	_close_dialog();sim=replacement;save_slot=slot;_play()
	if recovered:
		paused=true;_refresh_hud()
		_notify("Copia anterior recuperada. La partida está en pausa para que puedas revisarla.")

func _talk_nearby():
	if paused or is_instance_valid(modal):return
	if Districts.Visit.active(sim):
		var id=Districts.Visit.nearest(sim)
		if id>0:_foreign_resident(id)
		else:_notify("Acércate a un habitante para interactuar.")
		return
	if Districts.outside(sim):_notify("Vuelve al poblado para conversar con sus habitantes.");return
	var p=sim.player();var nearest=0;var distance=4.0
	for a in sim.visible_agents():
		if a.id==p.id or a.health<=0 or sim.Planet.away(sim,int(a.id)):continue
		var d=Vector2(p.x,p.y).distance_to(Vector2(a.x,a.y))
		if d<distance:distance=d;nearest=int(a.id)
	if nearest>0:_chat(nearest)
	else:_notify("Acércate a un habitante para hablar.")

func _refresh_alert():
	if Journey.stage(sim)<4 and not preferences.values.advanced:alert_button.hide();return
	alert_kind=""
	var message=""
	if sim.incoming_raiders()>0:alert_kind="Ejército";message="Guerreros en la frontera · ver guardia"
	elif not sim.s.society.fires.is_empty():alert_kind="Servicios";message="Hay edificios ardiendo · organizar brigadas"
	else:
		var report=sim.settlement_report()
		if report.hungry>0:alert_kind="Economía";message="Hay familias con hambre · revisar comida"
		elif sim.s.resources.food<report.residents*2:alert_kind="Economía";message="Queda poca comida · revisar producción"
		elif not sim.s.pending.is_empty() and sim.can_govern():alert_kind="Consejo";message="El consejo te espera · tomar una decisión"
		elif int(sim.s.month)%12==8:alert_kind="Economía";message="El invierno se acerca · revisar reservas"
	alert_button.text=message;alert_button.visible=not message.is_empty()

func _alert_jump():
	if alert_kind=="Consejo":_council()
	elif not alert_kind.is_empty():_open_tab(alert_kind)


func _confirm_cancel_building(id: int):
	var refund=sim.construction_refund(id)
	if refund.is_empty():return
	var content=_dialog("Cancelar construcción",490)
	_paragraph(content,"Recuperarás %d maderas y %d piedras. El trabajo y los materiales ya utilizados se pierden." % [refund.wood,refund.stone],18,TEXT)
	_button(content,"Cancelar esta obra",func():_notify(sim.cancel_construction(id));_close_dialog();_hide_context(),true)
	_button(content,"Seguir construyendo",_close_dialog)


func _buildings_catalog() -> Array:
	var entries=[]
	for kind in Catalog.building_keys():entries.append([kind,Civ.building_name(kind,int(sim.s.era)),Catalog.building(kind).text])
	return entries

func _symbol_row(parent,key: String,title: String,font_size: int=16):
	var row=_hbox(parent,8)
	var icon=TextureRect.new();icon.texture=ItemIcons.texture(key);icon.custom_minimum_size=Vector2(32,32);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(icon)
	_paragraph(row,title,font_size,TEXT)

func _civilization_panel():
	var era=int(sim.s.era)
	_label(side,Catalog.GROUPS[era],14,GOLD)
	_symbol_row(side,Catalog.era_icon(era),Sim.ERAS[era],23)
	_paragraph(side,Catalog.DESCRIPTIONS[era],14,TEXT)
	if era<Sim.ERAS.size()-1:
		_section(side,"Después · "+Sim.ERAS[era+1])
		_paragraph(side,"Años del poblado: %d / %d\nConocimiento acumulado: %d / %d" % [int(sim.s.month/12),Civ.YEARS[era],int(Civ.knowledge_total(sim)),int(Civ.KNOWLEDGE[era])],14,TEXT)
		for requirement in Civ.transition_requirements(sim,int(sim.s.house)):_paragraph(side,("✓ " if requirement.done else "· ")+requirement.text,13,GOLD if requirement.done else MUTED)
	else:_paragraph(side,"La historia sigue en la Edad Contemporánea. Puedes investigar tecnologías y completar proyectos sin fecha final de victoria.",14,TEXT)
	_section(side,"Meta de esta etapa")
	_paragraph(side,Civ.goal(era),15,GOLD)
	_button(side,"Taller, recetas y materiales",func():_open_tab("Taller"),true)
	_button(side,"Servicios y justicia",func():_open_tab("Servicios"))
	_button(side,"Árbol de investigación",_research_tree,true)
	var job=sim.s.research.jobs.get(str(int(sim.s.house)),{})
	if not job.is_empty():_paragraph(side,Catalog.TECHS[job.key].name+" · %d%%" % int(float(job.progress)/Research.duration(job.key)*100),14,GOLD)
	_section(side,"Prioridad del consejo")
	for entry in [["subsistence","Subsistencia · alimento"],["society","Comunidad · conocimiento"],["warfare","Defensa · preparación militar"]]:
		var focus=entry[0]
		var button=_button(side,("● " if sim.s.civilization.focus==focus else "○ ")+entry[1],func():_notify(sim.set_research_focus(focus));_refresh_side())
		button.disabled=not sim.can_govern()
	_section(side,"Las edades y sus fases")
	var group=""
	for i in range(Sim.ERAS.size()):
		if Catalog.GROUPS[i]!=group:group=Catalog.GROUPS[i];_section(side,group)
		_symbol_row(side,Catalog.era_icon(i),("● " if i==era else "✓ " if i<era else "· ")+Sim.ERAS[i],14)
	_button(side,"Leer la crónica del clan",func():_open_tab("Historia"))

func _herd_panel(house: int):
	var herd=Craft.herd_report(sim,house)
	_section(side,"Ganadería")
	_paragraph(side,"Rebaño del clan: %d / %d animales" % [herd.count,herd.capacity],16,GOLD)
	_paragraph(side,"Alimentación mensual: %d de grano." % herd.feed,14,TEXT)
	_paragraph(side,"Animales disponibles para trabajo o transporte: %d" % herd.available,14,TEXT)
	_paragraph(side,"Los pastores aprovechan un animal por trabajo. Conservan dos para la reproducción.",13,MUTED)
	if house==int(sim.s.house) and sim.can_govern() and not Districts.outside(sim):
		var error=Craft.herd_restock_error(sim,house)
		var button=_button(side,"Incorporar 2 animales · 6 grano / 4 alimentos",func():_notify(Craft.restock_herd(sim,house));_refresh_side())
		button.disabled=not error.is_empty()
		if button.disabled:button.tooltip_text=Language.text(error)

func _crafting_panel():
	_label(side,"El taller del poblado",23,GOLD,true)
	_paragraph(side,"Los artesanos reservan materiales al empezar y necesitan trabajar junto al edificio. Elegir una prioridad no fabrica nada al instante.",14,TEXT)
	_button(side,"Asignar oficios",func():_open_tab("Habitantes"))
	_section(side,"Reservas de materiales")
	for key in Catalog.MATERIALS:_symbol_row(side,key,"%s · %.1f" % [Catalog.MATERIALS[key],Craft.amount(sim,int(sim.s.house),key)],13)
	if Craft.herd_capacity(sim,int(sim.s.house))>0:_herd_panel(int(sim.s.house))
	_section(side,"Trabajos en curso")
	var active=0
	for key in sim.s.crafting.jobs:
		var job=sim.s.crafting.jobs[key]
		if int(job.house)!=int(sim.s.house):continue
		var a=sim.person(int(key));active+=1
		_paragraph(side,str(a.get("name","Artesano"))+" · "+Catalog.RECIPES[job.recipe].name,14,TEXT)
		var bar=ProgressBar.new();bar.max_value=Catalog.RECIPES[job.recipe].seconds;bar.value=job.progress;bar.custom_minimum_size.y=12;bar.show_percentage=false;side.add_child(bar)
	if active==0:_paragraph(side,"No hay fabricación en curso. Revisa oficio, materiales y edificio.",13)
	_section(side,"Recetas")
	for id in Catalog.RECIPES:
		var recipe=Catalog.RECIPES[id];var resource=recipe.outputs.keys()[0]
		_symbol_row(side,resource,recipe.name,16)
		_paragraph(side,"Entrada · "+Craft.format_values(recipe.inputs)+"\nSalida · "+Craft.format_values(recipe.outputs)+"\nLugar · "+Civ.building_name(recipe.building,int(sim.s.era))+" · %d s de trabajo" % int(recipe.seconds),12,TEXT)
		var error=Craft.error(sim,int(sim.s.house),id)
		if not error.is_empty():_paragraph(side,error,12,GOLD)
		var target=id
		var button=_button(side,"Prioridad actual" if sim.s.crafting.priority.get(str(int(sim.s.house)),"")==id else "Priorizar receta",func():_notify(sim.set_recipe_priority(target));_refresh_side())
		button.disabled=not sim.can_govern() or int(sim.s.era)<int(recipe.era)
	_button(side,"Dejar que los artesanos elijan",func():_notify(sim.clear_recipe_priority());_refresh_side())

func _services_panel():
	_label(side,"Cuidar el poblado",23,GOLD,true)
	_paragraph(side,"Los servicios necesitan trabajadores. Asigna los oficios desde la ficha de un adulto. Cambiar de oficio retira su trabajo anterior.",14,TEXT)
	for role in Civ.JOBS:
		var count=0
		for a in sim.s.agents:
			if a.house==sim.s.house and a.health>0 and a.role==role:count+=1
		if int(sim.s.era)>=int(Civ.JOBS[role]):_symbol_row(side,role,Civ.job_name(role,int(sim.s.era))+" · "+str(count),14)
	_button(side,"Asignar habitantes",func():_open_tab("Habitantes"))
	_paragraph(side,"Fauna disponible: %d%%. Se recupera con el tiempo; demasiados cazadores agotan el bosque." % int(sim.s.civilization.wildlife.get(str(int(sim.s.house)),100)),13)
	_section(side,"Incendios")
	var fires=0
	for fire in sim.s.society.fires:
		if fire.house!=sim.s.house:continue
		var b=Society.building(sim,int(fire.building))
		if b.is_empty():continue
		fires+=1
		_button(side,"Fuego · "+Civ.building_name(b.kind,int(sim.s.era)),func():_world_building(int(b.id)))
		_paragraph(side,"Intensidad %d · estado del edificio %d%%" % [int(fire.heat),int(b.get("integrity",100))],13,GOLD)
	if fires==0:_paragraph(side,"No hay incendios activos en el poblado.",14)
	_section(side,"Justicia y custodia")
	var occupied=0
	for case in sim.s.society.cases:
		if case.house!=sim.s.house:continue
		if case.status=="custody":occupied+=1
	_label(side,"Plazas ocupadas: %d / %d" % [occupied,Society.prison_capacity(sim,int(sim.s.house))],15,GOLD)
	var cases=0
	for case in sim.s.society.cases:
		if case.house!=sim.s.house or case.status=="closed":continue
		cases+=1
		var a=sim.person(int(case.suspect));var id=int(case.id)
		_section(side,"Expediente %d · %s" % [id,"Hurto" if case.kind=="theft" else "Agresión"])
		_paragraph(side,"Persona investigada: "+str(a.get("name","ausente"))+" · pruebas %d/100" % int(case.evidence),14,TEXT)
		if case.status=="custody":_paragraph(side,"Cumple sentencia. Salida en %d meses." % int(case.remaining),14,GOLD)
		elif sim.can_govern():
			_button(side,"Mediar y reparar · 2 alimentos",func():_notify(Society.decide_case(sim,id,"mediate"));_refresh_side())
			var sentence=_button(side,"Dictar custodia · tres meses",func():_confirm_sentence(id))
			sentence.disabled=case.evidence<70 or occupied>=Society.prison_capacity(sim,int(sim.s.house))
			_button(side,"Archivar el expediente",func():_notify(Society.decide_case(sim,id,"release"));_refresh_side())
	if cases==0:_paragraph(side,"No hay expedientes abiertos.",14)
	_button(side,"Construir servicios",func():_open_tab("Construir"))

func _confirm_sentence(id: int):
	var content=_dialog("Resolver expediente",500)
	_paragraph(content,"La persona dejará de trabajar durante tres meses y necesitará alimento mientras cumple la sentencia. La resolución quedará en la crónica.",17,TEXT)
	_button(content,"Dictar sentencia",func():_notify(Society.decide_case(sim,id,"sentence"));_close_dialog(),true)
	_button(content,"Volver",_close_dialog)

func _confirm_citizen():
	var content=_dialog("La vida fuera de la corona",520)
	_paragraph(content,"El consejo elegirá a otro gobernante. Seguirás controlando a tu personaje, conservarás a tu familia y tendrás que trabajar para alimentarte. Podrás reunir apoyos para intentar volver.",17,TEXT)
	_button(content,"Continuar como ciudadano",func():_notify(sim.renounce_crown());_close_dialog();_refresh_side();_save(),true)
	_button(content,"Conservar la corona",_close_dialog)

func _game_over():
	game_over_shown=true;paused=true
	if not smoke_mode:_save(true)
	var content=_dialog("El final de un linaje",550)
	_paragraph(content,"La última hoguera",29,GOLD)
	_paragraph(content,str(sim.s.game_over_reason),18,TEXT)
	_paragraph(content,"Año %d · capítulo %d · %d nacimientos · %d decisiones de los habitantes" % [int(sim.s.month/12)+1,int(sim.s.chapter),int(sim.s.stats.births),int(sim.s.stats.decisions)],14)
	_button(content,"Guardar crónica y volver al inicio",func():
		if _save():_close_dialog();_main_menu(),true)
	_button(content,"Revisar la historia",func():pending_modal_pause=true;_close_dialog();_open_tab("Historia"))

func _sync_district(force: bool=false):
	if not is_instance_valid(world):return
	var key=Districts.view_key(sim)
	if not force and key==district_view_key:return
	district_view_key=key;context_history.clear();_cancel_walk();_hide_context();selected=0;selected_building=0;selected_resource=""
	world.selected=0;world.selected_building=0;world.placing="";world.move_marker=Vector2(-1,-1);world.follow=true
	world.attach(sim);autosave_dirty=true;_refresh_hud()

func _exit_to(direction: Vector2i):
	_close_dialog()
	if paused:_notify("Reanuda el juego para emprender el camino.");return
	var error=Districts.departure_error(sim)
	if not error.is_empty():_notify(error);return
	var p=sim.player();var best=Vector2(-1,-1);var distance=INF
	var grid=sim.player_nav();var origin=Vector2i(Vector2(p.x,p.y).floor())
	for n in range(44 if direction.x!=0 else 64):
		var cell=Vector2i(0 if direction.x<0 else 63,n) if direction.x!=0 else Vector2i(n,0 if direction.y<0 else 43)
		if not sim.player_walkable(Vector2(cell)):continue
		var path=grid.get_id_path(origin,cell)
		if (not path.is_empty() or cell==origin) and path.size()<distance:distance=path.size();best=Vector2(cell)+Vector2(0.5,0.5)
	if best.x<0:_notify("No hay un sendero transitable hasta ese borde. Prueba otra salida.");return
	if _walk_to(best):pending_exit=direction

func _districts(preferred: Vector2i=Vector2i.ZERO):
	Guide.mark(sim,"Comarcas")
	Districts.ensure(sim)
	if Districts.Visit.active(sim):_foreign_journey();return
	var content=_dialog("Comarcas · mochila y caminos",640)
	_paragraph(content,Districts.label(sim),24,GOLD,true)
	_paragraph(content,"Camina hasta un borde para pasar a la comarca vecina. El poblado sigue trabajando mientras viajas. Las salidas conservan el terreno, la fauna y los campamentos que ya has visitado.",15,TEXT)
	_label(content,"Comarcas descubiertas · %d" % sim.s.districts.cells.size(),15,GOLD)
	var grid=GridContainer.new();grid.columns=3;grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_child(grid)
	for y in range(-1,2):
		for x in range(-1,2):
			var direction=Vector2i(x,y);var name_value=""
			for key in Districts.DIRECTIONS:
				if Districts.DIRECTIONS[key]==direction:name_value=key
			if not name_value.is_empty():
				var next=Districts.code(Districts.coordinates(Districts.current(sim))+direction)
				var suffix="Poblado" if next==Districts.HOME else "Visitada" if sim.s.districts.cells.has(next) else "Por descubrir"
				var button=_button(grid,name_value+"\n"+suffix,func():_exit_to(direction),direction==preferred)
				button.custom_minimum_size=Vector2(90,70);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			else:_label(grid,"Estás aquí" if direction==Vector2i.ZERO else "",13,GOLD)
	if Districts.outside(sim):
		_section(content,"Mochila · %d/%d" % [ceili(Districts.bag_size(sim)),int(sim.Caravan.capacity(sim.s.districts))])
		for key in Districts.BAG_KEYS:
			if sim.s.districts.bag[key]>0:_symbol_row(content,key,"%s · %.1f" % [Catalog.MATERIALS.get(key,{"food":"Alimento","wood":"Madera","stone":"Piedra"}.get(key,key)),sim.s.districts.bag[key]],14)
		_paragraph(content,"Se consume una ración por día. Los materiales se entregan al regresar. La caza necesita el equipo que llevas contigo.",14)
		_button(content,"Levantar campamento · 6 maderas",func():_notify(Districts.camp(sim));_sync_district(true);_districts(),true)
		_button(content,"Descansar · 1 ración",func():_notify(sim.rest_player());_districts())
	else:_paragraph(content,"Provisiones de salida: %d alimentos. Incluyen al grupo y al buey. Se prepara también una herramienta y una pieza de equipo disponibles." % int(sim.Caravan.provisions(sim)),14)
	_section(content,"Grupo y transporte")
	_paragraph(content,"Acompañantes: %d/3 · Capacidad: %d" % [sim.s.districts.get("party",{}).size(),int(sim.Caravan.capacity(sim.s.districts))],14)
	if not Districts.outside(sim):
		_button(content,"Preparar carreta · 20 madera y 2 herramientas",func():_notify(sim.Caravan.upgrade(sim,"cart"));_districts())
		_button(content,"Preparar buey y carreta · 1 animal, 30 madera, 2 herramientas y 8 grano",func():_notify(sim.Caravan.upgrade(sim,"ox_cart"));_districts())
	_button(content,"Atlas del mundo",func():_planet())
	_button(content,"Seguir caminando",_close_dialog,true)

func _more_panel():
	if Journey.available(sim,"Mundo",bool(preferences.values.advanced)):_button(side,"Explorar",func():_planet(),true)
	if Journey.available(sim,"Familia",bool(preferences.values.advanced)):_button(side,"Familia",func():_open_tab("Familia"))
	if (Journey.stage(sim)>=4 or preferences.values.advanced) and not sim.s.pending.is_empty():_button(side,"Consejo",_council)
	_paragraph(side,"Tu comunidad",23,GOLD,true)
	for entry in [["Civilización","Desarrollo histórico"],["Ejército","Guardia y campañas"],["Servicios","Cuidados y justicia"],["Historia","Crónica del linaje"]]:
		var tab=str(entry[0])
		if Journey.available(sim,tab,bool(preferences.values.advanced)):_button(side,str(entry[1]),func():_open_tab(tab))
	_button(side,"Cómo avanzar · cuaderno",_show_help,true)
	_button(side,"Centrar mi personaje · F",_center_player)

func _planet(code: String=""):
	Guide.mark(sim,"Mundo")
	Planet.ensure(sim)
	var content=_dialog("Mundo · caminos por descubrir",940)
	_button(content,"Explorar a pie · comarcas del poblado",func():_districts(),true)
	var head=_hbox(content,8)
	_paragraph(head,"El mundo conocido",25,GOLD,true)
	var atlas=WorldMap.new();atlas.planet_sim=sim;atlas.chosen=Vector2(sim.s.region.lon,sim.s.region.lat);atlas.active_country=sim.s.planet.origin if code.is_empty() else code
	atlas.custom_minimum_size=Vector2(240,290);content.add_child(atlas)
	var details=_vbox(content,7)
	atlas.country_picked.connect(func(id):_planet_details(details,id,atlas))
	var row=_hbox(content,6)
	_button(row,"Ver la Tierra",func():atlas.reset_view())
	_button(row,"Mi territorio",func():atlas.active_country=sim.s.planet.origin;atlas.queue_redraw();_planet_details(details,sim.s.planet.origin,atlas))
	_planet_details(details,atlas.active_country,atlas)
	_section(content,"Expediciones en marcha")
	if sim.s.planet.missions.is_empty():_paragraph(content,"No hay expediciones. Descubre primero un territorio fronterizo.",14)
	for mission in sim.s.planet.missions:
		var names=PackedStringArray()
		for id in mission.people:
			var traveler=sim.person(int(id))
			if not traveler.is_empty():names.append(str(traveler.name))
		_paragraph(content,Planet.country(mission.target).name+" · "+str(Planet.MISSION_NAMES.get(mission.kind,mission.kind))+" · %.1f días restantes" % (float(mission.remaining)/Clock.DAY_SECONDS),14,TEXT)
		_paragraph(content,"Viajan: %s · %.1f raciones restantes" % [", ".join(names),float(mission.supplies)],13,MUTED)
	if not sim.s.planet.chronicle.is_empty():
		_section(content,"Crónica de viajes")
		for entry in sim.s.planet.chronicle.slice(0,5):_paragraph(content,str(entry),13,TEXT)
	_paragraph(content,"Cierra el mapa para que el viaje continúe. La vista del poblado sigue siendo local; el mundo lejano se simula por territorios y clanes.",13)
	_button(content,"Volver al poblado",_close_dialog,true)

func _planet_details(parent,code: String,atlas):
	for child in parent.get_children():parent.remove_child(child);child.queue_free()
	var country=Planet.country(code)
	if country.is_empty():return
	var region=sim.s.planet.regions[code]
	_label(parent,country.name if region.known else "Tierras por descubrir · "+country.name,22,GOLD,true)
	if code=="ATA":_paragraph(parent,"Un continente sin clanes asentados en esta campaña.",14);return
	var route={}
	var travel_time=0.0
	if code!=sim.s.planet.origin:
		route=Planet.route(sim,code)
		travel_time=Planet.duration_for_route(sim,route)
		if not route.is_empty():
			var names=PackedStringArray()
			for id in route.path:names.append(str(Planet.country(id).name))
			_paragraph(parent,"Ruta: %s · %.0f km de ida · %.1f días ida y vuelta" % [" → ".join(names),float(route.km),travel_time/Clock.DAY_SECONDS],13,TEXT)
	if not region.known:
		var error="No hay una ruta conocida desde el poblado hasta ese destino." if route.is_empty() else ""
		_paragraph(parent,error if not error.is_empty() else "Un explorador necesita %d alimentos y 5 maderas. Viaje: %.1f días del mundo." % [Planet.cost_for_duration(travel_time,"explore"),travel_time/Clock.DAY_SECONDS],14,TEXT)
		var send=_button(parent,"Enviar explorador",func():_notify(Planet.dispatch(sim,code));_close_dialog(),true);send.disabled=not error.is_empty() or Planet.mission_pending(sim,code,"explore")
	else:
		for i in range(region.clans.size()):
			var clan=region.clans[i];var index=i
			_section(parent,clan.name)
			_paragraph(parent,"%d habitantes · %s · %s" % [int(clan.population),Catalog.ERAS[int(clan.era)],"Territorio propio" if clan.owner=="player" else {"peace":"En paz","trade":"Comercio","ally":"Alianza","war":"En guerra"}.get(clan.status,"En paz")],14,TEXT)
			if code==sim.s.planet.origin:
				if i>0:_button(parent,"Tratar con este vecino",func():_close_dialog();_open_tab("Vecinos"))
			else:
				_button(parent,"Consultar habitantes",func():_foreign_census(code,index))
				var visit=_button(parent,"Viajar personalmente",func():_foreign_plan(code,index))
				visit.disabled=route.is_empty() or Districts.outside(sim) or clan.status=="war"
				if clan.owner=="player":
					_button(parent,"Fortificar · nivel %d/5" % int(clan.fort),func():_notify(Planet.diplomacy(sim,code,index,"fortify"));_planet_details(parent,code,atlas))
					continue
				_paragraph(parent,"Relación: %.0f/100 · Alimentos: %.0f · Madera: %.0f" % [float(clan.attitude),float(clan.food),Planet.timber_stock(clan)],13,TEXT)
				if clan.status=="trade":
					_paragraph(parent,"Cuota diaria: %.1f alimentos por la misma cantidad de madera." % Planet.trade_rate(clan),13,GOLD)
					_paragraph(parent,"El intercambio se detiene si faltan reservas o espacio.",12,MUTED)
					if sim.can_govern():
						var quota_row=_hbox(parent,4)
						for rate_option in Planet.TRADE_RATES:
							var rate=float(rate_option)
							var quota_button=_button(quota_row,"Pausa" if rate==0.0 else "%.1f" % rate,func():
								_notify(Planet.set_trade_rate(sim,code,index,rate));_planet_details(parent,code,atlas))
							quota_button.disabled=rate==Planet.trade_rate(clan)
				if clan.status!="war" and clan.attitude<100:
					var envoy=_button(parent,"Enviar delegación · %d alimentos" % Planet.cost_for_duration(travel_time,"envoy"),func():_envoy_plan(code,index))
					envoy.disabled=route.is_empty() or Planet.mission_pending(sim,code,"envoy",index)
				for pair in [["trade","Proponer comercio · 12 alimentos"],["ally","Proponer alianza · 12 alimentos"],["peace","Negociar tregua · 15 alimentos"]]:
					var action=str(pair[0])
					if (action=="peace")!=(clan.status=="war") or action==clan.status:continue
					_button(parent,str(pair[1]),func():_notify(Planet.diplomacy(sim,code,index,action));_planet_details(parent,code,atlas))
				var campaign=_button(parent,"Preparar campaña · 3 guardianes",func():_campaign_plan(code,index))
				campaign.disabled=route.is_empty() or Planet.mission_pending(sim,code,"campaign",index)
	var borders=Planet.frontier(sim)
	if not borders.is_empty():
		_section(parent,"Fronteras alcanzables")
		for c in borders.slice(0,6):
			var id=str(c.id)
			_button(parent,"Explorar "+c.name,func():atlas.active_country=id;atlas.queue_redraw();_planet_details(parent,id,atlas))

func _foreign_plan(code: String,index: int):
	var plan=Districts.Visit.plan(sim,code,index)
	if plan.is_empty():_notify("No hay una ruta conocida hasta este asentamiento.");return
	var content=_dialog("Viaje personal",560)
	_paragraph(content,sim.s.planet.regions[code].clans[index].name,23,GOLD,true)
	_paragraph(content,"%.0f km de ida · %.1f días por trayecto" % [plan.km,plan.duration/Clock.DAY_SECONDS],16,TEXT)
	_paragraph(content,"El tiempo avanza durante el trayecto. Al llegar, camina por el asentamiento, consulta sus habitantes y comercia con su almacén. Puedes volver cuando quieras; reserva alimento para el regreso.",15,TEXT)
	_section(content,"Provisiones para la estancia")
	_paragraph(content,"Consumo previsto: %d raciones al día para el grupo." % int(plan.daily_rations),14,TEXT)
	for option in Districts.Visit.STAY_OPTIONS:
		var days=int(option)
		var budget=Districts.Visit.plan(sim,code,index,days)
		var error=Districts.Visit.departure_error(sim,code,index,days)
		var button=_button(content,"%d días de estancia · %d raciones" % [days,int(budget.food)],func():_start_foreign_visit(code,index,days),days==4)
		button.disabled=not error.is_empty()
		if button.disabled:button.tooltip_text=Language.text(error);_paragraph(content,error,13,MUTED)

func _start_foreign_visit(code: String,index: int,stay_days: int=4):
	_notify(Districts.Visit.depart(sim,code,index,stay_days))
	if Districts.Visit.active(sim):
		_close_dialog();paused=false;_sync_district()

func _foreign_journey():
	var content=_dialog("Viaje personal",560)
	var v=Districts.Visit.state(sim)
	_paragraph(content,Districts.Visit.host(sim).name,23,GOLD,true)
	_paragraph(content,Districts.label(sim),16,TEXT)
	_section(content,"Mochila · %d/%d" % [ceili(Districts.bag_size(sim)),int(sim.Caravan.capacity(sim.s.districts))])
	for key in Districts.BAG_KEYS:
		if sim.s.districts.bag[key]>0:_symbol_row(content,key,"%s · %.1f" % [Catalog.MATERIALS.get(key,{"food":"Alimento","wood":"Madera","stone":"Piedra"}.get(key,key)),sim.s.districts.bag[key]],14)
	var supply=Districts.Visit.supply_report(sim)
	_section(content,"Plan de abastecimiento")
	_paragraph(content,"Consumo previsto: %d raciones al día para el grupo." % int(supply.daily_rations),14,TEXT)
	_paragraph(content,"Reserva para el resto del trayecto: %d raciones." % int(supply.required),15,GOLD if supply.shortfall>0 else TEXT)
	if supply.shortfall>0:
		_paragraph(content,"Faltan %.1f raciones. El grupo podría pasar hambre." % supply.shortfall,14,GOLD)
	else:_paragraph(content,"Margen de provisiones: %d días completos." % int(supply.spare_days),14,TEXT)
	if Districts.Visit.arrived(sim):
		_paragraph(content,"Viaje de regreso: %.1f días del mundo." % (float(v.duration)/Clock.DAY_SECONDS),15,TEXT)
		var rest_button=_button(content,"Descansar junto a la hoguera",func():_notify(sim.rest_player());_close_dialog())
		rest_button.disabled=supply.food<1
		if rest_button.disabled:rest_button.tooltip_text=Language.text("Necesitas una ración de la mochila para descansar.")
		_button(content,"Emprender regreso",func():_notify(Districts.Visit.begin_return(sim));_close_dialog();paused=false;_sync_district(),true)
	_button(content,"Continuar viaje" if not Districts.Visit.arrived(sim) else "Seguir caminando",func():_close_dialog();paused=false,true)

# Use the same portrait cache as the world. The header is constructed only
# when the player opens a resident card or chat, not every frame.
func _foreign_identity_header(content: VBoxContainer,row: Dictionary,profile: Dictionary):
	var line=_hbox(content,12)
	var face=TextureRect.new()
	face.name="ForeignPortrait"
	face.texture=Portrait.texture(row.look,false,int(profile.age)<16,0,int(Districts.Visit.host(sim).era))
	face.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	face.custom_minimum_size=Vector2(56,74);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(face)
	var identity=_vbox(line,3);identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_paragraph(identity,str(profile.name),24,GOLD,true)
	_paragraph(identity,"%d años · %s" % [int(profile.age),profile.clan],15,TEXT)
	_paragraph(identity,"%s · %s" % [profile.role,profile.trait],14,MUTED)

func _foreign_economy():
	if not Districts.Visit.arrived(sim):return
	var clan=Districts.Visit.host(sim)
	var target=str(Districts.Visit.state(sim).target)
	var day=int(sim.s.planet.last_day)+1
	var forecast=Planet.production_forecast(clan,Planet.food_season(day,float(Planet.country(target).lat)))
	var content=_dialog("Economía del clan",520)
	_paragraph(content,str(clan.name),22,GOLD,true)
	_paragraph(content,"Población: %d" % int(clan.population),15,TEXT)
	_section(content,"Previsión del próximo día")
	_paragraph(content,"Alimentos producidos: %.1f" % forecast.gross_food,16,TEXT)
	_paragraph(content,"Consumo de alimentos: %.1f" % forecast.consumption,16,TEXT)
	_paragraph(content,"Balance de alimentos: %.1f" % forecast.food_delta,16,GOLD if forecast.food_delta<0 else TEXT)
	_paragraph(content,"Madera producida: %.1f" % forecast.gross_wood,16,TEXT)
	_section(content,"Reservas previstas")
	_paragraph(content,"Alimentos: %.0f · Madera: %.0f" % [forecast.food_after,forecast.wood_after],16,TEXT)
	if forecast.shortage:_paragraph(content,"El clan prioriza la comida por escasez.",14,GOLD)
	if forecast.at_war:_paragraph(content,"La guerra reduce la producción.",14,GOLD)
	_paragraph(content,"Estimación antes de comercio, tributos, gastos de guerra y cambios de población.",13,MUTED)
	_button(content,"Volver",_modal_back,true)

func _foreign_resident(id: int):
	var row=Districts.Visit.resident(sim,id)
	if row.is_empty():return
	var point=Districts.Visit.position(sim,row);var p=sim.player()
	if Vector2(p.x,p.y).distance_to(point)>4.0:
		if _walk_to(point):_notify("Caminas hacia el habitante. Selecciónalo de nuevo al llegar.")
		return
	var content=_dialog("Habitante extranjero",520)
	var clan=Districts.Visit.host(sim)
	var profile=ForeignDialogue.profile(sim,id,true)
	_foreign_identity_header(content,row,profile)
	var family=profile.family
	_section(content,"Familia")
	if not family.partner.is_empty():_paragraph(content,"Pareja: %s" % family.partner,14,TEXT)
	if not family.parent.is_empty():
		var label="Progenitor registrado: %s" if family.parent_present else "Progenitor que ya no reside aquí: %s"
		_paragraph(content,label % family.parent,14,TEXT)
	if not family.second_parent.is_empty():
		var label="Progenitor registrado: %s" if family.second_parent_present else "Progenitor que ya no reside aquí: %s"
		_paragraph(content,label % family.second_parent,14,TEXT)
	if not family.children.is_empty():_paragraph(content,"Descendientes directos: %s" % ", ".join(family.children),14,TEXT)
	if not family.siblings.is_empty():_paragraph(content,"Hermanos registrados: %s" % ", ".join(family.siblings),14,TEXT)
	if family.parent.is_empty() and family.partner.is_empty() and family.children.is_empty() and family.siblings.is_empty():
		_paragraph(content,"No hay parentescos registrados.",14,MUTED)
	var talk_error=Districts.Visit.conversation_error(sim,id)
	if talk_error.is_empty():_button(content,"Conversar",func():_foreign_chat(id),true)
	_button(content,"Economía del clan",_foreign_economy)
	var error=Districts.Visit.interaction_error(sim,id)
	if not error.is_empty():
		_paragraph(content,error,15,GOLD);_button(content,"Seguir caminando",_close_dialog);return
	_section(content,"Trabajo por provisiones")
	var contract=Districts.Visit.work_quote(sim,id)
	if contract.has("wage"):
		var wage=int(contract.wage);var wood=int(contract.wood)
		var work_button=_button(content,"Producir %d maderas · cobrar %d raciones" % [wood,wage],func():
			_notify(Districts.Visit.accept_work(sim,id,wage,wood));_close_dialog())
		work_button.disabled=not contract.error.is_empty()
		_paragraph(content,"Consume 12 de energía y tu turno de trabajo.",13,MUTED)
		if work_button.disabled:_paragraph(content,contract.error,13,MUTED)
	_section(content,"Comercio")
	_paragraph(content,"Alimentos: %.0f · Madera: %.0f" % [float(clan.food),Planet.timber_stock(clan)],15,TEXT)
	_paragraph(content,"Trueque · los precios dependen de las reservas del clan.",14,MUTED)
	for buy in ["wood","food"]:
		var resource=str(buy)
		for count in [1,5]:
			var lots=int(count)
			var quote=Districts.Visit.barter_quote(sim,id,resource,lots)
			if not quote.has("cost"):
				_paragraph(content,quote.error,14,MUTED)
				break
			var cost=int(quote.cost);var quantity=int(quote.quantity)
			var label="Cambiar %d alimentos por %d maderas" if resource=="wood" else "Cambiar %d maderas por %d alimentos"
			var offer=_button(content,label % [cost,quantity],func():_notify(Districts.Visit.trade(sim,id,resource,cost,lots));_close_dialog(),resource=="wood" and lots==1)
			offer.disabled=not quote.error.is_empty()
			if offer.disabled:
				offer.tooltip_text=Language.text(quote.error)
				_paragraph(content,quote.error,13,MUTED)
	_button(content,"Seguir caminando",_close_dialog)

func _chat_history(parent) -> VBoxContainer:
	var scroll=ScrollContainer.new();scroll.name="ChatHistoryScroll";scroll.custom_minimum_size.y=148
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;parent.add_child(scroll)
	var history=_vbox(scroll,6);history.name="ChatHistory";history.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return history

func _chat_scroll_end(history):
	if not is_instance_valid(history):return
	var scroll=history.get_parent()
	if not is_instance_valid(scroll):return
	await get_tree().process_frame
	if is_instance_valid(scroll):scroll.scroll_vertical=int(scroll.get_v_scroll_bar().max_value)

func _chat_suggestions(parent,input: LineEdit,foreign: bool=false):
	var choices=HFlowContainer.new();parent.add_child(choices)
	for prompt in (["¿En qué trabajas?","¿Cómo va la comida?","Háblame de tu familia"] if foreign else ["¿Cómo estás?","¿En qué trabajas?","¿Puedo ayudarte?"]):
		var question=str(prompt)
		_button(choices,question,func():
			if input.editable:
				input.text=Language.text(question);input.grab_focus();input.caret_column=input.text.length())

func _selected_chat_model() -> String:
	var name_value=str(preferences.values.local_model).strip_edges().left(100)
	return name_value if preferences.values.local_external and Narrator.cooldown_remaining(name_value)==0 else ""

func _model_fallback_hint() -> String:
	if preferences.values.local_external and Narrator.cooldown_remaining(str(preferences.values.local_model))>0:
		return Language.text("IA integrada · Ollama en pausa temporal")
	return ""

func _foreign_chat(id: int):
	var error=Districts.Visit.conversation_error(sim,id)
	if not error.is_empty():_notify(error);return
	var profile=ForeignDialogue.profile(sim,id)
	var content=_dialog("Conversación · "+str(profile.name),620)
	_foreign_identity_header(content,Districts.Visit.resident(sim,id),profile)
	var history=_chat_history(content)
	var status=_paragraph(content,"",14)
	var input=LineEdit.new();input.name="ChatInput";input.placeholder_text="Escribe a "+str(profile.name)+"…";input.max_length=300;content.add_child(input)
	_chat_suggestions(content,input,true)
	var send=_button(content,"Enviar",func():pass,true)
	var pending={"request":null,"started":0}
	var cancel=_button(content,"Cancelar espera",func():
		if is_instance_valid(pending.request):pending.request.abort())
	cancel.hide()
	var timer=Timer.new();timer.wait_time=1.0;content.add_child(timer)
	timer.timeout.connect(func():
		if is_instance_valid(pending.request):status.text=Language.text(pending.request.generation_status(int((Time.get_ticks_msec()-int(pending.started))/1000.0))))
	var render=func():
		for child in history.get_children():history.remove_child(child);child.queue_free()
		for turn in ForeignDialogue.history(sim,id):
			var bubble=PanelContainer.new();history.add_child(bubble);bubble.add_theme_stylebox_override("panel",_style(Color("31453b") if turn.who=="player" else Color("1b2d27"),Color("526451"),3))
			var column=_vbox(bubble,2);_label(column,turn.speaker,12,GOLD);_paragraph(column,turn.text,16,TEXT)
		_chat_scroll_end(history)
	render.call()
	var submit=func():
		var message=input.text.strip_edges()
		if message.is_empty() or send.disabled:return
		var model=_selected_chat_model()
		if model.is_empty():
			if ForeignDialogue.record(sim,id,message,ForeignDialogue.quick_reply(sim,id,message)):
				input.clear();autosave_dirty=true;status.text=_model_fallback_hint();render.call();input.grab_focus()
			else:status.text=Language.text("Ese habitante no está aquí.")
			return
		var session=sim;var actor=int(sim.s.player);var window=modal;var v=Districts.Visit.state(sim);var destination=str(v.target);var clan_index=int(v.clan)
		var turns=ForeignDialogue.history(sim,id);turns.append({"who":"player","text":message})
		send.disabled=true;input.editable=false;cancel.show();status.text=Language.text("Esperando al modelo local… %d s" % 0)
		var narrator=Narrator.new();narrator.low_memory=bool(preferences.values.local_low_memory);narrator.response_timeout=6.0;add_child(narrator);pending.request=narrator;pending.started=Time.get_ticks_msec();timer.start()
		var on_hide=func():
			if not window.visible and is_instance_valid(narrator):narrator.abort()
		window.visibility_changed.connect(on_hide)
		var reply=await narrator.converse_foreign(model,ForeignDialogue.profile(sim,id),turns)
		if is_instance_valid(window):window.visibility_changed.disconnect(on_hide)
		var detail=narrator.last_error;pending.request=null;narrator.queue_free()
		Narrator.note_result(model,not reply.is_empty(),detail)
		if not is_instance_valid(window) or session!=sim or int(sim.s.player)!=actor:return
		timer.stop();send.disabled=false;input.editable=true;cancel.hide()
		if window!=modal or not window.visible:status.text=Language.text("Petición cancelada.");return
		if reply.is_empty():
			if detail=="Petición cancelada.":status.text=Language.text(detail);input.grab_focus();return
			reply=ForeignDialogue.quick_reply(sim,id,message)
		var current=Districts.Visit.state(sim)
		if current.get("target")!=destination or int(current.get("clan",-1))!=clan_index or not ForeignDialogue.record(sim,id,message,reply):
			status.text=Language.text("Ese habitante no está aquí.");return
		input.clear();autosave_dirty=true;status.text=_model_fallback_hint();render.call();input.grab_focus()
	send.pressed.connect(submit);input.text_submitted.connect(func(_text):submit.call())
	_button(content,"Cerrar conversación",_close_dialog);input.grab_focus()

func _foreign_census(code: String,index: int):
	var census=Planet.census(sim,code,index)
	if census.is_empty():_notify("Este asentamiento aún no está disponible.");return
	autosave_dirty=true
	var clan=sim.s.planet.regions[code].clans[index]
	var content=_dialog("Censo del asentamiento",600)
	_paragraph(content,clan.name,23,GOLD,true)
	_paragraph(content,"%d habitantes · Alimentos: %.0f · Madera: %.0f" % [int(clan.population),float(clan.food),Planet.timber_stock(clan)],15,TEXT)
	_paragraph(content,"Registro de habitantes del atlas. Viaja personalmente para explorar este asentamiento.",14,MUTED)
	_section(content,"Plano del asentamiento")
	_paragraph(content,"Plano generado a partir del censo y la época. Selecciona un habitante para consultar su identidad.",14,MUTED)
	var preview=SettlementPreview.new();content.add_child(preview)
	preview.attach(SettlementLayout.build(int(sim.s.seed),code,index,clan))
	var resident_label=_paragraph(content,"Selecciona un punto del plano.",15,TEXT)
	preview.resident_selected.connect(func(person):
		resident_label.text="%s · %d años · %s" % [person[2],Planet.Settlement.age(person,Clock.day(sim)),Planet.Settlement.identity(code,index,person)])
	_section(content,"Habitantes registrados")
	var rows=_vbox(content,6)
	_foreign_census_page(rows,code,index,census,0)

func _foreign_census_page(parent,code: String,index: int,census: Dictionary,page: int):
	for child in parent.get_children():parent.remove_child(child);child.queue_free()
	var pages=maxi(1,ceili(float(census.people.size())/20))
	page=clampi(page,0,pages-1)
	if census.people.is_empty():_paragraph(parent,"No quedan habitantes registrados.",14,TEXT)
	for person in census.people.slice(page*20,(page+1)*20):
		var age=Planet.Settlement.age(person,Clock.day(sim))
		_paragraph(parent,"%s · %d años · %s" % [person[2],age,Planet.Settlement.identity(code,index,person)],15,TEXT)
	var row=_hbox(parent,8)
	var previous=_button(row,"Anterior",func():_foreign_census_page(parent,code,index,census,page-1));previous.disabled=page==0
	_paragraph(row,"Página %d de %d" % [page+1,pages],14,TEXT)
	var following=_button(row,"Siguiente",func():_foreign_census_page(parent,code,index,census,page+1));following.disabled=page>=pages-1

func _envoy_plan(code: String,index: int):
	var content=_dialog("Delegación diplomática",560)
	var clan=sim.s.planet.regions[code].clans[index]
	_paragraph(content,clan.name,23,GOLD,true)
	_paragraph(content,"Viajará un adulto disponible, escogido por su habilidad diplomática. Coste: %d alimentos y 5 maderas. Diez alimentos son un obsequio; el resto son provisiones. La relación puede mejorar al regreso si el clan no está en guerra." % Planet.mission_cost(sim,code,"envoy"),15,TEXT)
	_paragraph(content,"Viaje de ida y vuelta: %.1f días del mundo." % (Planet.duration(sim,code)/Clock.DAY_SECONDS),14,TEXT)
	_button(content,"Confirmar delegación",func():_notify(Planet.dispatch(sim,code,"envoy",index));_close_dialog(),true)
	_button(content,"Volver al mapa",_modal_back)

func _campaign_plan(code: String,index: int):
	var content=_dialog("Campaña a un territorio extranjero",600)
	_paragraph(content,"Marchar hacia "+Planet.country(code).name,23,GOLD,true)
	_paragraph(content,"Partirán tres guardianes disponibles. Coste: %d alimentos y 5 maderas, con raciones de viaje. Dejarán de defender y trabajar en el poblado durante el viaje. El resultado depende de sus habilidades, equipo y las defensas rivales; pueden volver heridos o morir." % Planet.mission_cost(sim,code,"campaign"),16,TEXT)
	var report=Planet.campaign_forecast(sim,code,index)
	if not report.error.is_empty():
		_paragraph(content,report.error,15,GOLD)
	else:
		_section(content,"Previsión de la campaña")
		var names=[]
		for id in report.people:names.append(str(sim.person(int(id)).name))
		_paragraph(content,"Guardianes: %s" % ", ".join(names),15,TEXT)
		_paragraph(content,"Viaje de ida y vuelta: %.1f días del mundo." % (float(report.duration)/Clock.DAY_SECONDS),14,TEXT)
		_paragraph(content,"Fuerza propia: %.1f · Defensa rival: %.1f" % [report.strength,report.defense],15,TEXT)
		_paragraph(content,"Probabilidad estimada de victoria: %.1f%%" % (float(report.probability)*100.0),18,GOLD,true)
		_paragraph(content,"Estimación con las fuerzas actuales. El enemigo y los guardianes pueden cambiar durante el viaje.",13,MUTED)
	var send=_button(content,"Enviar campaña",func():
		_notify(Planet.dispatch(sim,code,"campaign",index,report.get("people",[]),int(report.get("cost",-1))));_close_dialog(),true)
	send.disabled=not report.error.is_empty()
	_button(content,"Volver al mapa",_modal_back)

func _chat(id: int):
	if Districts.outside(sim):_notify("Vuelve al poblado para conversar con sus habitantes.");return
	var a=sim.person(id)
	if a.is_empty() or a.health<=0:return
	if sim.Planet.away(sim,id):_notify("Esa persona no está disponible para conversar.");return
	Dialogue.ensure(sim)
	var content=_dialog("Conversación · "+a.name,620)
	var portrait_row=_hbox(content,10)
	var face=TextureRect.new();face.texture=Portrait.texture(a.look,a.id==sim.s.ruler,a.age<16,0,sim.era_for(int(a.house)),str(a.role));face.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;face.custom_minimum_size=Vector2(48,64);face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;portrait_row.add_child(face)
	var identity=_vbox(portrait_row,2);identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_label(identity,a.name,24,GOLD,true);_paragraph(identity,Civ.job_name(a.role,sim.era_for(int(a.house))),14)
	var personal=_paragraph(content,"",14,MUTED)
	var history=_chat_history(content)
	var status=_paragraph(content,"Habla con naturalidad. Sus respuestas dependen de su carácter y de vuestra relación.",14)
	var input=LineEdit.new();input.name="ChatInput";input.placeholder_text="Escribe a "+a.name+"…";input.max_length=300;input.custom_minimum_size=Vector2(230,46);content.add_child(input)
	_chat_suggestions(content,input)
	var send=_button(content,"Enviar",func():pass,true)
	var pending={"request":null,"started":0}
	var cancel=_button(content,"Cancelar espera",func():
		if is_instance_valid(pending.request):pending.request.abort())
	cancel.hide()
	var timer=Timer.new();timer.wait_time=1.0;content.add_child(timer)
	timer.timeout.connect(func():
		if is_instance_valid(pending.request):
			var elapsed=int((Time.get_ticks_msec()-int(pending.started))/1000.0)
			status.text=Language.text(pending.request.generation_status(elapsed)))
	var render=func():
		var summary="Confianza: %d" % int(sim.relationship(id))
		if sim.s.districts.party.has(str(id)):summary+=" · "+Language.text("En tu grupo de viaje")
		var favor=sim.request_description(id)
		if not favor.is_empty():summary+="\n"+Language.text("Encargo: ")+Language.text(favor)
		personal.text=summary
		for child in history.get_children():history.remove_child(child);child.queue_free()
		for turn in sim.s.dialogue.threads.get(str(id),[]).slice(-8):
			var bubble=PanelContainer.new();history.add_child(bubble);bubble.add_theme_stylebox_override("panel",_style(Color("31453b") if turn.who=="player" else Color("1b2d27"),Color("526451"),3))
			var column=_vbox(bubble,2);_label(column,str(turn.get("speaker",sim.player().name if turn.who=="player" else a.name)),12,GOLD);_paragraph(column,turn.text,16,TEXT)
			if not str(turn.get("outcome","")).is_empty():_paragraph(column,Language.text("Resultado: ")+Language.text(str(turn.outcome)),13,GOLD)
		_chat_scroll_end(history)
	render.call()
	var submit=func():
		if input.text.strip_edges().is_empty() or send.disabled:return
		var message=input.text;input.clear();var model=_selected_chat_model();var answer={}
		if model.is_empty():
			answer=sim.chat(id,message)
			if answer.has("error"):status.text=answer.error;input.text=message;return
			status.text=answer.reaction
		else:
			send.disabled=true;input.editable=false;input.text=message;cancel.show();status.text=Language.text("Esperando al modelo local… %d s" % 0)
			var window=modal;var session=sim;var actor=int(sim.s.player)
			var turns=sim.s.dialogue.threads.get(str(id),[]).filter(func(turn):return int(turn.get("actor",actor))==actor);turns.append({"who":"player","text":message})
			var narrator=Narrator.new();narrator.low_memory=bool(preferences.values.local_low_memory);narrator.response_timeout=6.0;add_child(narrator);pending.request=narrator;pending.started=Time.get_ticks_msec();timer.start()
			var on_hide=func():
				if not window.visible and is_instance_valid(narrator):narrator.abort()
			window.visibility_changed.connect(on_hide)
			var value=await narrator.converse(model,Dialogue.context(sim,id),turns)
			if is_instance_valid(window):window.visibility_changed.disconnect(on_hide)
			var detail=narrator.last_error;pending.request=null;narrator.queue_free()
			Narrator.note_result(model,not value.is_empty(),detail)
			if not is_instance_valid(window) or session!=sim or int(sim.s.player)!=actor:return
			timer.stop();send.disabled=false;input.editable=true;cancel.hide()
			if window!=modal or not window.visible:
				status.text=Language.text("Petición cancelada.");return
			if value.is_empty() and detail=="Petición cancelada.":status.text=Language.text(detail);input.grab_focus();return
			input.clear()
			answer=sim.chat(id,message) if value.is_empty() else Dialogue.apply_model(sim,id,message,value)
			if answer.has("error"):status.text=answer.error;input.text=message;return
			status.text=answer.reaction
		if status.text.is_empty():status.text=_model_fallback_hint()
		autosave_dirty=true;render.call();Language.refresh(self);input.grab_focus()
	send.pressed.connect(submit);input.text_submitted.connect(func(_text):submit.call())
	_button(content,"Volver",_close_dialog);input.grab_focus()

func _find_hunt():
	if sim.visible_fauna().animals.is_empty():_notify("No hay animales visibles en esta zona.");return
	var plan=Fauna.approach(sim)
	if plan.is_empty():_notify("No hay animales accesibles desde aquí.");return
	_animal_card(int(plan.id))

func _animal_card(id: int):
	for animal in sim.visible_fauna().animals:
		if int(animal.id)!=id:continue
		var info=Fauna.SPECIES[animal.species]
		var content=_dialog(info.name,500)
		_label(content,info.name,25,GOLD,true)
		var icon=TextureRect.new();icon.texture=Fauna.texture(animal.species);icon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.custom_minimum_size=Vector2(128,96);icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;content.add_child(icon)
		_paragraph(content,"Especie de esta región y fase. La caza necesita estar a tres casillas, 18 de energía y una pieza de equipo fabricada. Aporta %d alimentos y %d pieles." % [info.food,info.hide],16,TEXT)
		_button(content,"Acercarme",func():
			_close_dialog()
			var plan=Fauna.approach(sim,id)
			if plan.is_empty():_notify("No hay animales accesibles desde aquí.");return
			_walk_to(plan.point))
		var hunt_error=Fauna.hunt_error(sim,id,false)
		var hunt=func():
			_close_dialog()
			var error=Fauna.hunt_error(sim,id,false)
			if not error.is_empty():_notify(error);return
			if Fauna.hunt_error(sim,id).is_empty():_notify(Fauna.hunt(sim,id));_refresh_hud();return
			var plan=Fauna.approach(sim,id)
			if plan.is_empty():_notify("No hay animales accesibles desde aquí.");return
			if _walk_to(plan.point):pending_hunt=id
		var hunt_button=_button(content,"Acercarse y cazar",hunt,true)
		hunt_button.disabled=not hunt_error.is_empty()
		if hunt_button.disabled:_paragraph(content,hunt_error,13,MUTED)
		if animal.species in Fauna.DOMESTICABLE and not Districts.outside(sim):
			_paragraph(content,"Domesticación: 3 de grano, 20 de energía y un turno de trabajo. El animal pasa al rebaño.",14,TEXT)
			var error=Fauna.tame_error(sim,id,false)
			var tame_button=_button(content,"Acercarse y domesticar",func():
				_close_dialog()
				if Fauna.tame_error(sim,id).is_empty():_notify(Fauna.tame(sim,id));_refresh_hud();return
				var plan=Fauna.approach(sim,id)
				if plan.is_empty():_notify("No hay animales accesibles desde aquí.");return
				if _walk_to(plan.point):pending_tame=id)
			tame_button.disabled=not error.is_empty()
			if tame_button.disabled:_paragraph(content,error,13,MUTED)
		_button(content,"Dejarlo en paz",_close_dialog)
		return

func _research_tree():
	Guide.mark(sim,"Investigación")
	Research.ensure(sim)
	var content=_dialog("Árbol de investigación",960)
	_paragraph(content,"Elige el desarrollo del clan",25,GOLD,true)
	_paragraph(content,"Arrastra el árbol para recorrer sus ramas. Pulsa un nodo para ver recursos, dependencias y desbloqueos. El tiempo se reanuda al cerrar.",14)
	var scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(240,300);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;content.add_child(scroll)
	var tree=ResearchTree.new();scroll.add_child(tree);tree.attach(sim);tree.picked.connect(_research_detail)
	var job=sim.s.research.jobs.get(str(int(sim.s.house)),{})
	if not job.is_empty():
		_paragraph(content,Catalog.TECHS[job.key].name+" · %d%% · avanza con sabios o el consejo" % int(float(job.progress)/Research.duration(job.key)*100),15,GOLD)
		_button(content,"Cancelar y recuperar la parte sin usar",func():_notify(Research.cancel(sim));_research_tree())
	if Civ.has_tech(sim,int(sim.s.house),"dyeing"):
		_section(content,"Estandarte · dos telas teñidas")
		for i in range(Research.COLORS.size()):
			var index=i
			var button=_button(content,Research.COLOR_NAMES[i],func():_notify(Research.color_banner(sim,index));_research_tree())
			button.add_theme_color_override("font_color",Color(Research.COLORS[i]))
	_button(content,"Volver al poblado",_close_dialog,true)

func _research_detail(key: String):
	var tech=Catalog.TECHS[key];var content=_dialog(tech.name,600)
	_symbol_row(content,key,tech.name,23);_paragraph(content,tech.text,16,TEXT)
	_paragraph(content,"Fase: "+Catalog.ERAS[int(tech.era)]+" · "+str(tech.get("branch","Conocimiento")),14,GOLD)
	for parent in tech.requires:_paragraph(content,("✓ " if Civ.has_tech(sim,int(sim.s.house),parent) else "· ")+Catalog.TECHS[parent].name,14)
	var costs=tech.get("stock",{}).duplicate();costs["knowledge"]=tech.cost
	_paragraph(content,"Recursos: "+Craft.format_values(costs),15,TEXT)
	_paragraph(content,"Trabajo base: %d segundos a 1×. Los sabios aceleran la investigación; el consejo puede avanzar más despacio." % int(Research.duration(key)),14)
	var error=Research.error(sim,key)
	if int(tech.cost)==0:error="Se incorpora con la fase correspondiente." if not Civ.has_tech(sim,int(sim.s.house),key) else "Ya se conoce."
	if not error.is_empty():_paragraph(content,error,14,GOLD)
	var button=_button(content,"Iniciar investigación",func():_notify(Research.start(sim,key));_research_tree(),true);button.disabled=not error.is_empty() or not sim.can_govern()
	_button(content,"Volver al árbol",_research_tree)
