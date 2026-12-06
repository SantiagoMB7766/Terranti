extends Control

signal country_picked(code: String)
const Planet=preload("res://scripts/planet.gd")
var planet_sim
var active_country=""

signal location_picked(lon: float, lat: float)
signal feedback(text: String)
const Geo = preload("res://scripts/geography.gd")
var atlas = preload("res://assets/world_atlas.png")
var chosen = Vector2(-3.7,40.4)
var read_only = false
var zoom = 1.0
var pan = Vector2.ZERO
var dragging = false
var drag_start = Vector2.ZERO
var original_pan = Vector2.ZERO
var moved = false
var touches={}

func _ready():
	custom_minimum_size=Vector2(260,280)
	clip_contents=true
	mouse_default_cursor_shape=Control.CURSOR_ARROW if read_only else Control.CURSOR_POINTING_HAND
	resized.connect(queue_redraw)
	queue_redraw()

func map_rect() -> Rect2:
	var w=minf(size.x-24,(size.y-24)*2.0)
	var extent=Vector2(w,w/2.0)*zoom
	return Rect2((size-extent)*0.5+pan,extent)

func geo_to_screen(lon: float, lat: float) -> Vector2:
	return _project(lon,lat,map_rect())

static func _project(lon: float,lat: float,r: Rect2) -> Vector2:
	return r.position+Vector2((lon+180)/360.0,(90-lat)/180.0)*r.size

func set_location(lon: float, lat: float):
	if planet_sim!=null:
		active_country=Planet.locate(lon,lat);country_picked.emit(active_country);chosen=Vector2(lon,lat);queue_redraw();return
	if not Geo.is_land(lon,lat):return
	chosen=Vector2(lon,lat)
	location_picked.emit(lon,lat)
	queue_redraw()

func reset_view():zoom=1.0;pan=Vector2.ZERO;queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("112a34"))
	var r=map_rect()
	draw_texture_rect(atlas,r,false)
	if planet_sim!=null:_draw_regions()
	for lon in range(-150,181,30):
		var p=geo_to_screen(lon,0)
		draw_line(Vector2(p.x,r.position.y),Vector2(p.x,r.end.y),Color(0.8,0.9,0.8,0.08),1)
	for lat in range(-60,81,30):
		var p=geo_to_screen(0,lat)
		draw_line(Vector2(r.position.x,p.y),Vector2(r.end.x,p.y),Color(0.8,0.9,0.8,0.08),1)
	var font=get_theme_default_font()
	for place in [["AMÉRICA",-100,41],["EUROPA",17,53],["ÁFRICA",20,3],["ASIA",91,47],["OCEANÍA",134,-26]]:
		var p=geo_to_screen(place[1],place[2])
		draw_string(font,p-Vector2(28,0),place[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("dfdfc3"))
	var point=geo_to_screen(chosen.x,chosen.y)
	draw_circle(point,12,Color(0.94,0.82,0.52,0.15))
	draw_arc(point,8,0,TAU,32,Color("f0d195"),1.5)
	draw_circle(point,3,Color("f5df9a"))
	draw_line(point+Vector2(-16,0),point+Vector2(-10,0),Color("e8c884"),1)
	draw_line(point+Vector2(10,0),point+Vector2(16,0),Color("e8c884"),1)
	draw_string(font,Vector2(18,size.y-20),("Pulsa un territorio · Rueda: ampliar · Arrastra para navegar" if planet_sim!=null else "El origen de tu linaje" if read_only else "Rueda: ampliar · Arrastrar: mover · Pulsa en tierra para asentarte"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("b3c6b3"))

func _gui_input(event):
	if read_only:return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index]=event.position
			if touches.size()==1:dragging=true;drag_start=event.position;original_pan=pan;moved=false
			else:dragging=false;moved=true
		else:
			touches.erase(event.index)
			if touches.is_empty() and dragging:
				var mouse=InputEventMouseButton.new();mouse.position=event.position;mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=false;_gui_input(mouse)
		accept_event();return
	if event is InputEventScreenDrag and touches.has(event.index):
		if touches.size()==2:
			var keys=touches.keys()
			var before=Vector2(touches[keys[0]]).distance_to(touches[keys[1]])
			touches[event.index]=event.position
			var after=Vector2(touches[keys[0]]).distance_to(touches[keys[1]])
			if before>8:_zoom_at(zoom*after/before,(Vector2(touches[keys[0]])+Vector2(touches[keys[1]]))*0.5)
			moved=true
		elif dragging:
			touches[event.index]=event.position
			var mouse=InputEventMouseMotion.new();mouse.position=event.position;_gui_input(mouse)
		accept_event();return
	if event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION:return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			_zoom_at(zoom*(1.22 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.82),event.position)
			accept_event()
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging=true;drag_start=event.position;original_pan=pan;moved=false
			else:
				if dragging and not moved:
					var r=map_rect()
					var uv=(event.position-r.position)/r.size
					if uv.x>=0 and uv.x<=1 and uv.y>=0 and uv.y<=1:
						var lon=uv.x*360-180
						var lat=90-uv.y*180
						if Geo.is_land(lon,lat):set_location(lon,lat)
						else:feedback.emit("Has elegido agua. Escoge tierra firme para fundar el clan.")
				dragging=false
	elif event is InputEventMouseMotion and dragging:
		if event.position.distance_to(drag_start)>5:moved=true
		if moved:pan=original_pan+event.position-drag_start;queue_redraw()


func _zoom_at(value: float, position: Vector2):
	var before=map_rect()
	var relative=(position-before.position)/before.size
	zoom=clampf(value,1.0,7.0)
	var after=map_rect()
	pan+=position-(after.position+relative*after.size)
	if zoom<=1.0:pan=Vector2.ZERO
	queue_redraw()

func _draw_regions():
	var bounds=map_rect()
	var half_width=bounds.size.x/2
	for c in Planet.countries():
		var region=planet_sim.s.planet.regions[c.id]
		var known=bool(region.known)
		var color=Color("789175") if known else Color("14272c")
		if c.id==active_country:color=Color("c5a96c") if known else Color("405b5a")
		for ring in c.rings:
			var polygon=PackedVector2Array()
			var crosses=false
			for point in ring:
				var p=_project(point[0],point[1],bounds)
				if not polygon.is_empty() and absf(p.x-polygon[-1].x)>half_width:crosses=true
				polygon.append(p)
			if crosses or polygon.size()<3:continue
			draw_colored_polygon(polygon,color)
			draw_polyline(polygon,Color("9d9b7a") if known else Color("233a3e"),1.0)
		if known:
			var p=_project(c.lon,c.lat,bounds)
			for i in range(region.clans.size()):
				var clan=region.clans[i];draw_circle(p+Vector2((i-1)*5,-3 if i==1 else 1),2,Color("e6c581") if clan.owner=="player" else Color("d1d5b5"))
		if c.id==active_country or (known and zoom>2):draw_string(get_theme_default_font(),_project(c.lon,c.lat,bounds)+Vector2(5,-12),c.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("f2e4bf"))
