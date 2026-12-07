extends Control
const Language=preload("res://scripts/language.gd")
signal picked(key: String)
const Catalog=preload("res://scripts/history_catalog.gd")
const Civ=preload("res://scripts/civilization.gd")
const Research=preload("res://scripts/research.gd")
const Icons=preload("res://scripts/item_icons.gd")
var sim
var boxes={}
var links={}
var press=Vector2.ZERO
var scroll_origin=Vector2.ZERO
var dragging=false
var moved=false

func attach(value):
	sim=value;Research.ensure(sim)
	var layers={}
	for key in Catalog.TECHS:
		var parents=Catalog.TECHS[key].requires.duplicate()
		var auto=Catalog.AUTO_TECH.find(key)
		if parents.is_empty() and auto>0:parents=[Catalog.AUTO_TECH[auto-1]]
		if key=="writing" and parents.is_empty():parents=["ironworking"]
		links[key]=parents
	var remaining=Catalog.TECHS.keys()
	for iteration in range(Catalog.TECHS.size()):
		for key in remaining.duplicate():
			var ready=true;var depth=0
			for parent in links[key]:
				if not layers.has(parent):ready=false;break
				depth=maxi(depth,int(layers[parent])+1)
			if ready:layers[key]=depth;remaining.erase(key)
	var rows={};var max_depth=0;var max_row=0
	for key in Catalog.TECHS:
		var depth=int(layers.get(key,0));var row=int(rows.get(depth,0));rows[depth]=row+1
		boxes[key]=Rect2(20+depth*222,20+row*110,202,88);max_depth=maxi(max_depth,depth);max_row=maxi(max_row,row)
	custom_minimum_size=Vector2((max_depth+1)*222+20,(max_row+1)*110+30)
	mouse_filter=Control.MOUSE_FILTER_STOP;queue_redraw()

func _draw():
	if sim==null:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("192b26"))
	for key in links:
		for parent in links[key]:
			var a=boxes[parent].get_center()+Vector2(101,0);var b=boxes[key].get_center()-Vector2(101,0)
			draw_polyline(PackedVector2Array([a,a+Vector2(10,0),Vector2(b.x-10,a.y),Vector2(b.x-10,b.y),b]),Color("596b55"),2)
	var font=get_theme_default_font()
	for key in boxes:
		var rect=boxes[key];var tech=Catalog.TECHS[key]
		var known=Civ.has_tech(sim,int(sim.s.house),key)
		var active=sim.s.research.jobs.get(str(int(sim.s.house)),{}).get("key","")==key
		var possible=Civ.research_error(sim,key).is_empty()
		draw_style_box(_box_style(Color("435743") if known else Color("4a4631") if active else Color("2c4137"),Color("e1be76") if active or possible else Color("69765b")),rect)
		draw_texture_rect(Icons.texture(key),Rect2(rect.position+Vector2(10,11),Vector2(26,26)),false)
		var words=Language.text(str(tech.name)).split(" ");var first="";var second=""
		for word in words:
			if font.get_string_size(first+(" " if not first.is_empty() else "")+word,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=145 and second.is_empty():first+=(" " if not first.is_empty() else "")+word
			else:second+=(" " if not second.is_empty() else "")+word
		draw_string(font,rect.position+Vector2(43,23),first,HORIZONTAL_ALIGNMENT_LEFT,153,14,Color("efe5ca"))
		draw_string(font,rect.position+Vector2(43,41),second,HORIZONTAL_ALIGNMENT_LEFT,153,14,Color("efe5ca"))
		draw_string(font,rect.position+Vector2(12,70),Language.text("Conocida" if known else "En curso" if active else "Disponible" if possible else "Ver requisitos"),HORIZONTAL_ALIGNMENT_LEFT,180,13,Color("d7bd83"))

func _box_style(bg: Color,border: Color) -> StyleBoxFlat:
	var style=StyleBoxFlat.new();style.bg_color=bg;style.border_color=border;style.set_border_width_all(1);style.set_corner_radius_all(4);return style

func _gui_input(event):
	var scroll=get_parent() as ScrollContainer
	if scroll==null:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging=true;moved=false;press=event.position+get_global_position();scroll_origin=Vector2(scroll.scroll_horizontal,scroll.scroll_vertical)
		else:
			if dragging and not moved:
				for key in boxes:
					if boxes[key].has_point(event.position):picked.emit(key);break
			dragging=false
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		var delta=event.position+get_global_position()-press
		if delta.length()>8:moved=true
		if moved:scroll.scroll_horizontal=int(scroll_origin.x-delta.x);scroll.scroll_vertical=int(scroll_origin.y-delta.y)
		accept_event()
	elif event is InputEventScreenTouch:
		var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=event.pressed;mouse.position=event.position;_gui_input(mouse)
	elif event is InputEventScreenDrag:
		var motion=InputEventMouseMotion.new();motion.position=event.position;_gui_input(motion)
