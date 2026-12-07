extends Control

signal agent_selected(id: int)
signal foreign_selected(id: int)
signal terrain_clicked(position: Vector2)
signal move_requested(position: Vector2)
signal building_selected(id: int)
signal resource_selected(job: String, position: Vector2)
signal message(text: String)
const Civ=preload("res://scripts/civilization.gd")
const Art=preload("res://scripts/building_art.gd")
const Portrait = preload("res://scripts/portrait.gd")
const Sim = preload("res://scripts/simulation.gd")
const Fauna=preload("res://scripts/fauna.gd")
const Language=preload("res://scripts/language.gd")
const IDLE_MOTION={"moving":false,"facing":"down","distance":0.0}
signal animal_selected(id: int)
signal border_reached(direction: Vector2i)

var compact=false
var reduced_motion=false
var minimap_visible=true
var minimap_top=104.0
var touches={}
var touch_origin=Vector2.ZERO
var touch_camera=Vector2.ZERO
var touch_moved=false
var simulation
var ground: ImageTexture
# One sorted bucket per terrain row. Built only when changing maps.
var scenery_rows=[]
var camera=Vector2(20,23)
var zoom=1.35
var motion={}
var overview_cache={}
var follow=true
var selected=0
var selected_building=0
var panel_open=false
var move_marker=Vector2(-1,-1)
var focus_shift=0.0
var placing=""
var pan_drag=false
var drag_origin=Vector2.ZERO
var camera_origin=Vector2.ZERO
var show_names=true
var clock=0.0
var dirty_timer=0.0
# A paused world behind a modal only needs occasional refreshes; dialog
# controls keep their normal frame rate and the camera resumes on close.
var background_idle=false
const BACKGROUND_REDRAW_INTERVAL=0.2

func _ready():
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	custom_minimum_size=Vector2.ZERO
	resized.connect(queue_redraw)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func attach(value):
	simulation=value
	motion.clear();overview_cache.clear()
	var p=simulation.player()
	camera=Vector2(p.x,p.y)
	ground=_terrain_texture()
	queue_redraw()

func _terrain_texture() -> ImageTexture:
	# Baked at native tile resolution. Forest and stone have original varied sprites.
	scenery_rows.clear()
	for y in range(Sim.H):scenery_rows.append([])
	var tile_size=Sim.TILE
	var im=Image.create(Sim.W*tile_size,Sim.H*tile_size,false,Image.FORMAT_RGBA8)
	var tiles=simulation.visible_terrain()
	var biome=simulation.s.region.biome
	var location_key=simulation.Districts.current(simulation)
	var foreign=simulation.Districts.Visit.active(simulation)
	if foreign:
		var v=simulation.Districts.Visit.state(simulation);var country=simulation.Planet.country(v.target)
		location_key="%s:%d" % [v.target,int(v.clan)]
		biome=simulation.Geo.describe(float(country.lon),float(country.lat)).biome
	var grass=Color("83a266")
	if biome=="Árido":grass=Color("b7a375")
	if biome=="Boreal":grass=Color("8a9d86")
	if biome=="Tropical":grass=Color("6b9b65")
	if biome=="Subtropical":grass=Color("91a36b")
	var random=RandomNumberGenerator.new();random.seed=int(simulation.s.seed)^hash(location_key)
	var noise=FastNoiseLite.new();noise.seed=int((int(simulation.s.seed)^hash(location_key)) % 2147483647);noise.frequency=0.075
	var trees=[];var rocks=[]
	for i in range(4):trees.append(load("res://assets/terrain/tree%d.png" % i) as Texture2D)
	for i in range(3):rocks.append((load("res://assets/terrain/rock%d.png" % i) as Texture2D).get_image())
	for y in range(Sim.H):
		for x in range(Sim.W):
			var terrain=int(tiles[y*Sim.W+x])
			var p=Vector2i(x*tile_size,y*tile_size)
			var shade=noise.get_noise_2d(x,y)*0.12
			var color=grass.lightened(shade) if shade>=0 else grass.darkened(-shade)
			if terrain==1:color=color.darkened(0.09)
			if terrain==2:color=color.lerp(Color("959b83"),0.3)
			if terrain==3:color=Color("518b9a").lightened(maxf(0,shade))
			var street=foreign and x>=2 and x<=61 and y in [8,15,22,29,36]
			if street:color=color.lerp(Color("b8a47a"),0.8)
			im.fill_rect(Rect2i(p,Vector2i(tile_size,tile_size)),color)
			if terrain!=3:
				for j in range(5):
					var dot=p+Vector2i(random.randi_range(2,24),random.randi_range(3,24))
					im.fill_rect(Rect2i(dot,Vector2i(2,1)),color.lightened(0.12) if j%2==0 else color.darkened(0.10))
				if terrain==0 and random.randf()<0.27:
					var tuft=p+Vector2i(random.randi_range(4,22),random.randi_range(5,22))
					var flower=random.randf()<0.22
					var bloom=Color("e9d58d") if not flower or random.randf()<0.6 else Color("dba3a1")
					if not street:
						if biome=="Árido":
							im.fill_rect(Rect2i(tuft,Vector2i(3,2)),color.darkened(0.23))
							im.fill_rect(Rect2i(tuft+Vector2i(3,-1),Vector2i(3,1)),color.lightened(0.20))
						else:
							im.fill_rect(Rect2i(tuft,Vector2i(1,4)),color.darkened(0.23));im.fill_rect(Rect2i(tuft+Vector2i(-2,1),Vector2i(2,2)),color.darkened(0.16))
							im.fill_rect(Rect2i(tuft+Vector2i(1,2),Vector2i(2,2)),color.lightened(0.11))
							if biome=="Tropical":im.fill_rect(Rect2i(tuft+Vector2i(-3,-1),Vector2i(2,2)),color.darkened(0.30))
							if flower:im.fill_rect(Rect2i(tuft-Vector2i(1,1),Vector2i(3,2)),bloom)
			else:
				# Baked ripples add texture without allocating per-frame particles.
				for j in range(2):
					var ripple=p+Vector2i(6+posmod(x*7+y*11+j*5,12),6+posmod(x*3+y*7+j*9,13))
					im.fill_rect(Rect2i(ripple,Vector2i(7,1)),color.lightened(0.17))
					im.fill_rect(Rect2i(ripple+Vector2i(2,2),Vector2i(4,1)),color.darkened(0.10))
				for off in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					var q=Vector2i(x,y)+off
					if q.x<0 or q.y<0 or q.x>=Sim.W or q.y>=Sim.H:continue
					if int(tiles[q.y*Sim.W+q.x])==3:continue
					var edge=Rect2i(p+Vector2i(0 if off.x<0 else 24,0),Vector2i(4,28)) if off.x!=0 else Rect2i(p+Vector2i(0,0 if off.y<0 else 24),Vector2i(28,4))
					im.fill_rect(edge,Color("c4bd89"))
					var shallows=Rect2i(p+Vector2i(4 if off.x<0 else 20,0),Vector2i(4,28)) if off.x!=0 else Rect2i(p+Vector2i(0,4 if off.y<0 else 20),Vector2i(28,4))
					im.fill_rect(shallows,Color("76a6a7"))
					# Short alternating edge strokes break the uniform shore line.
					for j in range(3):
						var along=3+j*8+posmod(x+y+j,3)
						var stroke=Rect2i(p+Vector2i(3 if off.x<0 else 24,along),Vector2i(2,4)) if off.x!=0 else Rect2i(p+Vector2i(along,3 if off.y<0 else 24),Vector2i(4,2))
						im.fill_rect(stroke,Color("aabca0"))
	# Decorate in depth order, independent from navigation and the save state.
	for y in range(Sim.H):
		for x in range(Sim.W):
			var terrain=int(tiles[y*Sim.W+x])
			if terrain==1:
				var sprite=trees[random.randi_range(0,3)]
				scenery_rows[y].append({"cell":Vector2i(x,y),"y":float(y)+1.0,"kind":"tree","texture":sprite,"pos":Vector2(x*tile_size-2+random.randi_range(-3,3),y*tile_size-8+random.randi_range(-2,2))})
			elif terrain==2:
				var sprite=rocks[random.randi_range(0,2)]
				_blend_sprite(im,sprite,Vector2i(x*tile_size+random.randi_range(-3,3),y*tile_size+5))
	return ImageTexture.create_from_image(im)

# Cull row buckets first, then sorted columns. Use the actual terrain cell
# for rural clearing, rather than recovering it from the jittered sprite.
static func append_visible_trees(rows: Array,bounds: Rect2,cleared: Dictionary,out: Array):
	var first=maxi(0,floori(bounds.position.y)-1)
	var end=mini(rows.size(),ceili(bounds.end.y)+1)
	for y in range(first,end):
		for tree in rows[y]:
			if tree.cell.x<floori(bounds.position.x)-1:continue
			if tree.cell.x>ceili(bounds.end.x)+1:break
			if bounds.has_point(tree.pos/Sim.TILE) and not cleared.has(tree.cell):out.append(tree)

func _blend_sprite(target: Image, sprite: Image, pos: Vector2i):
	if sprite.get_format()!=Image.FORMAT_RGBA8:sprite.convert(Image.FORMAT_RGBA8)
	var area=Rect2i(pos,sprite.get_size()).intersection(Rect2i(Vector2i.ZERO,target.get_size()))
	if area.has_area():target.blend_rect(sprite,Rect2i(area.position-pos,area.size),area.position)

func _focus_point() -> Vector2:
	return size*0.5-Vector2(focus_shift,0)

func _clamp_camera():
	if size.x<=0 or size.y<=0:return
	# Never expose large empty bands at the edges of the playable region.
	var world_size=Vector2(Sim.W,Sim.H)
	var unit=Sim.TILE*zoom
	var before=_focus_point()/unit
	var after=(size-_focus_point())/unit
	for axis in range(2):
		if before[axis]+after[axis]>=world_size[axis]:camera[axis]=world_size[axis]*0.5+(before[axis]-after[axis])*0.5
		else:camera[axis]=clampf(camera[axis],before[axis],world_size[axis]-after[axis])

func set_background_idle(enabled: bool):
	if background_idle==enabled:return
	background_idle=enabled
	dirty_timer=0.0
	queue_redraw()

func _process(dt):
	if simulation==null:return
	if background_idle:
		dirty_timer+=dt
		if dirty_timer>=BACKGROUND_REDRAW_INTERVAL:
			dirty_timer=0.0
			queue_redraw()
		return
	if motion.size()>180:
		for id in motion.keys():
			if simulation.person(int(id)).is_empty():motion.erase(id)
	if not reduced_motion:clock+=dt
	for a in simulation.visible_agents():
		var pos=Vector2(a.x,a.y);var id=int(a.id)
		if not motion.has(id):motion[id]={"pos":pos,"facing":"down","distance":0.0,"moving":false,"last_move":-1.0}
		var move=motion[id];var delta=pos-Vector2(move.pos)
		if delta.length_squared()>0.000001:
			move.facing=("right" if delta.x>0 else "left") if absf(delta.x)>absf(delta.y) else ("down" if delta.y>0 else "up")
			move.distance+=minf(0.5,delta.length());move.pos=pos;move.last_move=clock
		move.moving=clock-float(move.last_move)<0.16
	dirty_timer+=dt
	if pan_drag and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):pan_drag=false
	focus_shift=lerpf(focus_shift,170.0 if panel_open and not compact else 0.0,minf(1,dt*9))
	var p=simulation.player()
	if not p.is_empty():
		var point=Vector2(p.x,p.y)
		if follow:camera=camera.lerp(point,minf(1,dt*8))
	_clamp_camera()
	if dirty_timer>=0.016:
		dirty_timer=0;queue_redraw()

func _minimap_rect() -> Rect2:
	return Rect2(18,minimap_top,194,133)

func _draw_minimap(buildings: Array,agents: Array):
	var rect=_minimap_rect()
	var dimensions=Vector2(Sim.W,Sim.H)
	draw_rect(rect.grow(4),Color("192b26"))
	draw_texture_rect(ground,rect,false,Color(0.8,0.8,0.8))
	for b in buildings:
		if b.kind in ["hearth","camp"]:
			var point=rect.position+Vector2(b.x,b.y)/dimensions*rect.size
			draw_circle(point,3.5,Color("efd391") if b.house==simulation.s.house else Color("bd9190"))
	for a in agents:
		if a.role=="Guardián" and int(a.raid)>0:
			draw_circle(rect.position+Vector2(a.x,a.y)/dimensions*rect.size,1.5,Color("ede3c7"))
	var p=simulation.player()
	if not p.is_empty():draw_circle(rect.position+Vector2(p.x,p.y)/dimensions*rect.size,3,Color.WHITE)
	var extent=size/(Sim.TILE*zoom)/dimensions*rect.size
	var camera_rect=Rect2(rect.position+(camera-_focus_point()/(Sim.TILE*zoom))/dimensions*rect.size,extent).intersection(rect)
	if camera_rect.has_area():draw_rect(camera_rect,Color("e7c98d"),false,1.0)
	draw_rect(rect,Color("ae9b6c"),false,1.0)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("233b32"))
	if simulation==null or ground==null:return
	var visit=simulation.Districts.Visit
	if visit.active(simulation) and not visit.arrived(simulation):
		var label=Language.text(simulation.Districts.label(simulation))
		var v=visit.state(simulation);var progress=1.0-float(v.remaining)/float(v.duration)
		var width=clampf(size.x-40,1.0,340.0);var middle=size*0.5
		draw_string(get_theme_default_font(),middle-Vector2(width/2,36),label,HORIZONTAL_ALIGNMENT_CENTER,width,18,Color("efe3c1"))
		draw_rect(Rect2(middle-Vector2(width/2,0),Vector2(width,12)),Color("465847"))
		draw_rect(Rect2(middle-Vector2(width/2,0),Vector2(width*progress,12)),Color("d6bd79"))
		return
	if not visit.active(simulation):
		if zoom<maxf(size.x/(Sim.W*Sim.TILE),size.y/(Sim.H*Sim.TILE)):_draw_overview()
		if zoom<0.6:return
	# All passes share the same view bounds and world lists for this draw.
	var tile_scale=Sim.TILE*zoom
	var focus=_focus_point()
	var offset=focus-camera*tile_scale
	var bounds=Rect2(camera-focus/tile_scale,size/tile_scale)
	var ground_bounds=bounds.grow(2.0)
	var visible_world=bounds.grow(6.0)
	var buildings=simulation.visible_buildings()
	var herd_counts=simulation.Craft.herd_distribution(simulation,buildings) if not simulation.Districts.outside(simulation) else {}
	var agents=simulation.visible_agents()
	draw_set_transform(offset,0,Vector2.ONE*zoom)
	draw_texture_rect(ground,Rect2(0,0,Sim.W*Sim.TILE,Sim.H*Sim.TILE),false)
	for b in buildings:
		if b.kind in ["road","farm"] and ground_bounds.has_point(Vector2(b.x,b.y)):_building(b)
	# Gentle animated river glints, only on visible water cells.
	var terrain_tiles=simulation.visible_terrain()
	for y in range(maxi(0,int(visible_world.position.y)),mini(Sim.H,ceili(visible_world.end.y))):
		for x in range(maxi(0,int(visible_world.position.x)),mini(Sim.W,ceili(visible_world.end.x))):
			if int(terrain_tiles[y*Sim.W+x])!=3 or posmod(x+y,3)!=0:continue
			var phase=sin(clock*1.7+x*0.7+y*0.4)
			var glint=Vector2(x*Sim.TILE+5+phase*3,y*Sim.TILE+12)
			draw_line(glint,glint+Vector2(10,0),Color(0.72,0.85,0.83,0.20+phase*0.10),1.0)
	var drawn=[]
	if visit.arrived(simulation):
		var layout=visit.layout(simulation)
		for b in layout.buildings:
			if visible_world.has_point(Vector2(b.cell)):drawn.append({"y":building_depth(float(b.cell.y)),"kind":"foreign_building","data":b,"era":layout.era})
		for row in layout.residents:
			var point=visit.position(simulation,row)
			if visible_world.has_point(point):drawn.append({"y":point.y,"kind":"foreign_resident","data":row,"era":layout.era,"point":point})
	var cleared_cells={}
	for field in buildings:
		if field.kind not in ["farm","livestock_pen"]:continue
		var area=simulation.Land.footprint(Vector2(field.x,field.y))
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):cleared_cells[Vector2i(x,y)]=true
	append_visible_trees(scenery_rows,visible_world,cleared_cells,drawn)
	for b in buildings:
		if b.kind not in ["road","farm"] and visible_world.has_point(Vector2(b.x,b.y)):drawn.append({"y":building_depth(float(b.y)),"kind":"building","data":b})
	for a in agents:
		if a.health>0 and not (a.id!=simulation.s.player and not simulation.Caravan.away(simulation,int(a.id)) and simulation.Planet.away(simulation,int(a.id))) and visible_world.has_point(Vector2(a.x,a.y)):drawn.append({"y":float(a.y),"kind":"agent","data":a})
	# Animals share the same painter's order as residents and structures.
	for animal in simulation.visible_fauna().animals:
		var point=Vector2(animal.x,animal.y)
		if visible_world.has_point(point):drawn.append({"y":point.y,"kind":"animal","data":animal,"point":point})
	drawn.sort_custom(depth_before)
	for entry in drawn:
		if entry.kind=="tree":draw_texture(entry.texture,entry.pos);continue
		if entry.kind=="animal":
			var foot=Vector2(entry.point)*Sim.TILE
			draw_texture_rect(Fauna.texture(entry.data.species),Rect2(foot-Vector2(16,21),Vector2(32,24)),false)
			continue
		if entry.kind=="building":
			_building(entry.data,int(herd_counts.get(int(entry.data.id),0)))
			continue
		if entry.kind=="foreign_building":
			var b=entry.data;var texture=Art.resolve(b.kind,int(entry.era))
			if texture!=null:draw_texture_rect(texture,Art.world_rect(b.kind,int(entry.era),Vector2(b.cell)),false)
			continue
		if entry.kind=="foreign_resident":
			var row=entry.data;var child=simulation.Planet.Settlement.age(row.person,simulation.Clock.day(simulation))<16
			var phase=visit.street_phase(simulation,row)
			var pose=0 if reduced_motion or absf(cos(phase))<0.15 else 1+posmod(int(phase*3),4)
			var texture=Portrait.texture(row.look,false,child,pose,int(entry.era),"","right" if cos(phase)>=0 else "left")
			var foot=Vector2(entry.point)*Sim.TILE;var scale=0.88 if child else 1.12
			draw_texture_rect(texture,Rect2(foot-Vector2(12,29)*scale,Vector2(24,32)*scale),false)
			continue
		var a=entry.data
		var pos=Vector2(a.x,a.y)*Sim.TILE
		var move=motion.get(int(a.id),IDLE_MOTION)
		var pose=1+int(float(move.distance)*3)%4 if move.moving and not reduced_motion else 0
		var texture=Portrait.texture(a.look,a.id==simulation.s.ruler,a.age<16,pose,Civ.era_for(simulation,int(a.house)),str(a.role),move.facing)
		var scale=0.88 if a.age<12 else 1.12
		var rect=Rect2(pos-Vector2(12,29)*scale,Vector2(24,32)*scale)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-10,1),pos+Vector2(-6,-2),pos+Vector2(6,-2),pos+Vector2(10,1),pos+Vector2(6,4),pos+Vector2(-6,4)]),Color(0.05,0.10,0.06,0.20))
		draw_texture_rect(texture,rect,false)
		if a.id==selected or a.id==simulation.s.player:
			draw_arc(pos+Vector2(0,2),14 if a.id==selected else 10,0,TAU,24,Color("f5d78b"),1.2)
		if a.health<90:
			draw_rect(Rect2(pos+Vector2(-12,-49),Vector2(24,3)),Color("22372e"))
			draw_rect(Rect2(pos+Vector2(-12,-49),Vector2(24*a.health/100.0,3)),Color("d9a281"))
		if a.get("unit","guard")=="archer":
			draw_arc(pos+Vector2(14,-17),10,-PI/2,PI/2,12,Color("c1a16c"),2);draw_line(pos+Vector2(14,-27),pos+Vector2(14,-7),Color("e0d8ba"),1)
		if a.role=="Guardián":
			if int(a.raid)>0:
				var campaign_color=Color("dfb66f") if a.house==simulation.s.house else Color("eb8274")
				draw_arc(pos+Vector2(0,3),13,0,TAU,20,campaign_color,2.0)
				draw_colored_polygon(PackedVector2Array([pos+Vector2(-5,-56),pos+Vector2(5,-56),pos+Vector2(0,-49)]),campaign_color)
			draw_line(pos+Vector2(12,-8),pos+Vector2(19,-24),Color("d5cab0"),2)
			if int(a.get("equipment",0))>0:draw_line(pos+Vector2(15,-25),pos+Vector2(20,-30),Color("c8c8bb"),2)
		if a.hunger>=75:draw_string(get_theme_default_font(),pos+Vector2(-2,-53),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("f6db90"))
		var tool_kind=simulation.Manual.tool(simulation,a)
		if tool_kind in ["wood","stone","hammer","farm"]:
			var tool=pos+Vector2(17,-16+sin(clock*5+float(a.id))*3)
			draw_line(tool,tool+Vector2(6,-10),Color("72563a"),2)
			if tool_kind=="wood":draw_colored_polygon(PackedVector2Array([tool+Vector2(4,-12),tool+Vector2(12,-13),tool+Vector2(11,-5),tool+Vector2(5,-8)]),Color("a9b8a9"))
			elif tool_kind=="stone":draw_line(tool+Vector2(0,-9),tool+Vector2(13,-13),Color("c0c7b5"),2)
			elif tool_kind=="farm":draw_line(tool+Vector2(6,-10),tool+Vector2(12,-5),Color("c0c7b5"),3)
			else:draw_rect(Rect2(tool+Vector2(1,-13),Vector2(10,5)),Color("a6aea0"))

		if tool_kind=="fish":
			var hook=pos+Vector2(35,8)
			for y in range(maxi(0,int(a.y)-2),mini(Sim.H,int(a.y)+3)):
				for x in range(maxi(0,int(a.x)-2),mini(Sim.W,int(a.x)+3)):
					if int(terrain_tiles[y*Sim.W+x])==3:hook=Vector2(x+0.5,y+0.5)*Sim.TILE
			var tip=pos+Vector2(23,-25+sin(clock*3)*2)
			draw_line(pos+Vector2(9,-10),tip,Color("9e8154"),2);draw_line(tip,hook,Color("e0d7b2"),1)
			draw_circle(hook,2,Color("dbb171"));draw_arc(hook,5+sin(clock*3),0,TAU,12,Color("aac9bd"),1)
		if a.task=="Reclusión":draw_string(get_theme_default_font(),pos+Vector2(10,-44),"III",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("c0c5bd"))
		if a.task=="Apagar":draw_rect(Rect2(pos+Vector2(12,-12),Vector2(6,8)),Color("709da9"))
		if a.task=="Descansar":draw_string(get_theme_default_font(),pos+Vector2(10,-34),"z",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e5e4ca"))
		if a.task=="Defender":draw_line(pos+Vector2(9,-8),pos+Vector2(19,-24),Color("d4d3b8"),2)
	if simulation.Districts.outside(simulation) and simulation.s.districts.get("vehicle","foot")!="foot":
		var p=simulation.player();var cart=Vector2(p.x-1.5,p.y+1)*Sim.TILE
		draw_rect(Rect2(cart-Vector2(13,12),Vector2(26,18)),Color("987545"));draw_line(cart+Vector2(-14,8),cart+Vector2(15,8),Color("d0b47a"),3)
		for x in [-13,13]:draw_circle(cart+Vector2(x,8),5,Color("3e3c30"));draw_circle(cart+Vector2(x,8),2,Color("a99a6c"))
		if simulation.s.districts.vehicle=="ox_cart":draw_texture_rect(Fauna.texture("ox"),Rect2(cart+Vector2(20,-12),Vector2(32,24)),false)
	if move_marker.x>=0:
		var marker=move_marker*Sim.TILE
		draw_arc(marker,9+sin(clock*5)*2,0,TAU,24,Color("f4dfa2"),2)
		draw_circle(marker,2.5,Color("f4dfa2"))
	var placement_reason=""
	if not placing.is_empty():
		var cell=world_position(get_local_mouse_position()).floor()
		var extent=Vector2(1,1)*Sim.TILE if placing in ["road","wall","gate"] else Vector2(3,2)*Sim.TILE
		var footprint=cell*Sim.TILE if placing in ["road","wall","gate"] else cell*Sim.TILE+Vector2(-28,-8)
		if placing in simulation.Land.RURAL:footprint=Vector2(simulation.Land.footprint(cell).position)*Sim.TILE
		placement_reason=simulation.placement_error(placing,cell)
		var tint=Color("a9d28b") if placement_reason.is_empty() else Color("d87e73")
		draw_rect(Rect2(footprint,extent),Color(tint.r,tint.g,tint.b,0.30))
		draw_rect(Rect2(footprint,extent),tint,false,1.5)
		var ghost=Art.resolve(placing,int(simulation.s.era))
		if ghost!=null and placing!="road":
			draw_texture_rect(ghost,Art.world_rect(placing,int(simulation.s.era),cell),false,Color(tint.r,tint.g,tint.b,0.65))
	draw_set_transform(Vector2.ZERO)
	if show_names:
		for a in agents:
			if a.id==selected and a.health>0 and visible_world.has_point(Vector2(a.x,a.y)):
				var anchor=offset+Vector2(a.x,a.y)*tile_scale
				var font=get_theme_default_font()
				var width=font.get_string_size(a.name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
				var baseline=anchor+Vector2(-width*0.5,-40*zoom)
				draw_rect(Rect2(baseline-Vector2(5,15),Vector2(width+10,20)),Color(0.08,0.13,0.11,0.86))
				draw_string(font,baseline,a.name,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("fff1cb"))
				break
	# Subtle season tint keeps the same terrain readable on older graphics hardware.
	var season=int(posmod(int(simulation.s.month),12)/3)
	if season==2:draw_rect(Rect2(Vector2.ZERO,size),Color(0.72,0.48,0.20,0.055))
	if season==3:draw_rect(Rect2(Vector2.ZERO,size),Color(0.65,0.77,0.89,0.07))
	if minimap_visible:_draw_minimap(buildings,agents)
	
	if not placing.is_empty():
		draw_rect(Rect2(size.x*0.5-180,94,360,36),Color(0.08,0.13,0.11,0.95))
		draw_string(get_theme_default_font(),Vector2(size.x*0.5-165,118),"Pulsa para construir · Esc para cancelar",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("e9cc8b"))
		var reason=placement_reason
		if not reason.is_empty():
			draw_rect(Rect2(size.x*0.5-245,136,490,35),Color(0.17,0.10,0.08,0.94))
			draw_string(get_theme_default_font(),Vector2(size.x*0.5-235,158),reason,HORIZONTAL_ALIGNMENT_LEFT,470,12,Color("f0b7a7"))

# Draw and select from the same ground baseline, not the resting spot.
static func building_depth(y: float) -> float:
	return y+1.0

static func depth_before(a: Dictionary,b: Dictionary) -> bool:
	if float(a.y)!=float(b.y):return float(a.y)<float(b.y)
	return a.kind in ["building","foreign_building","tree"] and b.kind not in ["building","foreign_building","tree"]

func _building(b: Dictionary,herd_count: int=0):
	var p=Vector2(b.x,b.y)*Sim.TILE
	var texture=Art.herd_texture(herd_count) if b.kind=="livestock_pen" else Art.resolve(str(b.kind),Civ.era_for(simulation,int(b.house)),int(posmod(int(simulation.s.month),12)/3))
	if texture==null:return
	var alpha=0.55 if float(b.progress)<1.0 else 1.0
	if b.kind=="road":
		draw_texture_rect(texture,Rect2(p,Vector2(28,28)),false,Color(1,1,1,alpha))
		return
	var rect=Art.world_rect(str(b.kind),Civ.era_for(simulation,int(b.house)),Vector2(b.x,b.y))
	if b.kind not in ["farm","livestock_pen","hearth"]:draw_ellipse_shadow(Vector2(b.x+0.5,b.y+1)*Sim.TILE)
	draw_texture_rect(texture,rect,false,Color(1,1,1,alpha))
	if int(b.id)==selected_building:draw_arc(p+Vector2(0,29),25,0,TAU,32,Color("ffe3a0"),2)
	if float(b.progress)<1:
		draw_rect(Rect2(p+Vector2(-24,23),Vector2(48,5)),Color("20352e"))
		draw_rect(Rect2(p+Vector2(-24,23),Vector2(48*float(b.progress),5)),Color("e9c58a"))
	for fire in simulation.s.society.fires:
		if int(fire.building)!=int(b.id):continue
		for i in range(4):
			var flame=p+Vector2(-16+i*11,-20-sin(clock*7+i)*5)
			draw_colored_polygon(PackedVector2Array([flame+Vector2(-7,15),flame+Vector2(0,-15),flame+Vector2(8,15)]),Color("e89444"))
			draw_line(flame+Vector2(0,12),flame+Vector2(1,-2),Color("f5d079"),4)
	if float(b.get("integrity",100))<100:
		draw_rect(Rect2(p+Vector2(-24,29),Vector2(48,3)),Color("4d3d32"))
		draw_rect(Rect2(p+Vector2(-24,29),Vector2(48*float(b.integrity)/100.0,3)),Color("d6a573"))
	if b.kind=="hearth" and float(b.progress)>=1.0 and not reduced_motion:
		# Small rising sparks, no particle nodes or post-processing.
		for i in range(3):
			var t=fposmod(clock*0.65+i*0.33,1.0)
			var spark=p+Vector2(14+sin(t*5+i)*5,10-t*18)
			draw_rect(Rect2(spark,Vector2(2,2)),Color(1.0,0.72,0.30,(1.0-t)*0.75))
	if b.kind in ["hearth","camp"]:
		var house_id=int(b.house)
		var color=Color(simulation.s.families[clampi(house_id-1,0,simulation.s.families.size()-1)].color)
		draw_line(p+Vector2(34,14),p+Vector2(34,-48),Color("c5b089"),2)
		draw_colored_polygon(PackedVector2Array([p+Vector2(35,-48),p+Vector2(60,-43),p+Vector2(35,-32)]),color)

func draw_ellipse_shadow(p: Vector2):
	draw_colored_polygon(PackedVector2Array([p+Vector2(-30,0),p+Vector2(-20,-5),p+Vector2(20,-5),p+Vector2(30,0),p+Vector2(20,5),p+Vector2(-20,5)]),Color(0.05,0.10,0.06,0.24))

func world_position(screen: Vector2) -> Vector2:
	return (screen-_focus_point())/(Sim.TILE*zoom)+camera

func _gui_input(event):
	if simulation==null:return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index]=event.position
			if touches.size()==1:touch_origin=event.position;touch_camera=camera;touch_moved=false
			else:touch_moved=true
		else:
			touches.erase(event.index)
			if touches.is_empty() and not touch_moved:_tap(event.position)
		accept_event();return
	if event is InputEventScreenDrag and touches.has(event.index):
		if touches.size()==2:
			var keys=touches.keys()
			var before=Vector2(touches[keys[0]]).distance_to(touches[keys[1]])
			touches[event.index]=event.position
			var after=Vector2(touches[keys[0]]).distance_to(touches[keys[1]])
			if before>8:set_zoom(zoom*after/before,(Vector2(touches[keys[0]])+Vector2(touches[keys[1]]))*0.5)
			touch_moved=true
		else:
			touches[event.index]=event.position
			if event.position.distance_to(touch_origin)>10:touch_moved=true
			if touch_moved:camera=touch_camera-(event.position-touch_origin)/(Sim.TILE*zoom);follow=false;_clamp_camera()
		accept_event();return
	if event is InputEventMagnifyGesture:set_zoom(zoom*event.factor,event.position);accept_event();return
	if event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION:return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			set_zoom(zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.89),event.position)
			accept_event();return
		if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			pan_drag=event.pressed;drag_origin=event.position;camera_origin=camera
			if event.pressed:follow=false
			accept_event();return
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			_tap(event.position,event.ctrl_pressed);accept_event()
	elif event is InputEventMouseMotion and pan_drag:
		camera=camera_origin-(event.position-drag_origin)/(Sim.TILE*zoom);_clamp_camera();accept_event()


func set_zoom(value: float, point: Vector2):
	var before=world_position(point)
	zoom=clampf(value,0.28,2.6)
	camera+=before-world_position(point);follow=false;_clamp_camera();queue_redraw()

func _tap(position: Vector2, force_move: bool=false):
	var visit=simulation.Districts.Visit
	if visit.active(simulation) and not visit.arrived(simulation):return
	var mini_map=_minimap_rect()
	if minimap_visible and mini_map.has_point(position):
		camera=(position-mini_map.position)/mini_map.size*Vector2(Sim.W,Sim.H)
		follow=false;_clamp_camera();return
	var point=world_position(position)
	if not placing.is_empty():terrain_clicked.emit(point);return
	if force_move:move_requested.emit(point);return
	# Match rendered sprite bounds, not just the foot position.
	var pixel=point*Sim.TILE
	if visit.arrived(simulation):
		var resident_id=0;var depth=-INF
		for row in visit.layout(simulation).residents:
			var foot=visit.position(simulation,row)*Sim.TILE
			if Rect2(foot-Vector2(17,35),Vector2(34,40)).has_point(pixel) and foot.y>depth:resident_id=int(row.person[0]);depth=foot.y
		if resident_id>0:foreign_selected.emit(resident_id);return
	var selected_agent=0;var front=-INF
	for a in simulation.visible_agents():
		if a.health<=0 or (a.id!=simulation.s.player and not simulation.Caravan.away(simulation,int(a.id)) and simulation.Planet.away(simulation,int(a.id))):continue
		var scale=0.88 if a.age<12 else 1.12
		var pos=Vector2(a.x,a.y)*Sim.TILE
		if Rect2(pos-Vector2(12,29)*scale,Vector2(24,32)*scale).grow(4).has_point(pixel) and a.y>front:
			selected_agent=int(a.id);front=float(a.y)
	var agent_depth=front
	var building_id=0;front=-INF
	for b in simulation.visible_buildings():
		if b.kind=="road":continue
		var depth=building_depth(float(b.y))
		if Art.world_rect(str(b.kind),Civ.era_for(simulation,int(b.house)),Vector2(b.x,b.y)).has_point(pixel) and depth>front:
			building_id=int(b.id);front=depth

	if selected_agent>0 and (building_id==0 or agent_depth>=front):
		selected=selected_agent;selected_building=0;agent_selected.emit(selected);return
	if building_id>0:
		selected=0;selected_building=building_id;building_selected.emit(building_id);return
	for animal in simulation.visible_fauna().animals:
		if Rect2(Vector2(animal.x,animal.y)*Sim.TILE-Vector2(18,23),Vector2(36,26)).has_point(pixel):animal_selected.emit(int(animal.id));return
	selected=0;selected_building=0
	if point.x<1 or point.y<1 or point.x>Sim.W-1 or point.y>Sim.H-1:
		var direction=Vector2i(-1,0) if point.x<1 else Vector2i(1,0) if point.x>Sim.W-1 else Vector2i(0,-1) if point.y<1 else Vector2i(0,1)
		border_reached.emit(direction);return
	if visit.arrived(simulation):move_requested.emit(point);return
	var cell=Vector2i(point.floor())
	if cell.x>=0 and cell.y>=0 and cell.x<Sim.W and cell.y<Sim.H:
		var tile=int(simulation.visible_terrain()[cell.y*Sim.W+cell.x])
		if tile in [1,2]:resource_selected.emit("wood" if tile==1 else "stone",Vector2(cell)+Vector2(0.5,0.5));return
		if tile==3:resource_selected.emit("fish",Vector2(cell)+Vector2(0.5,0.5));return
	move_requested.emit(point)

func _draw_overview():
	var current=simulation.Districts.coordinates(simulation.Districts.current(simulation))
	var state=simulation.s.get("districts",{});var areas=state.get("cells",{})
	var offset=_focus_point()-camera*Sim.TILE*zoom
	draw_set_transform(offset,0,Vector2.ONE*zoom)
	var colors=[Color("89a56d"),Color("526e47"),Color("969783"),Color("568e9e")]
	for y in range(-2,3):
		for x in range(-2,3):
			var key=simulation.Districts.code(current+Vector2i(x,y));var origin=Vector2(x*Sim.W,y*Sim.H)*Sim.TILE
			var rect=Rect2(origin,Vector2(Sim.W,Sim.H)*Sim.TILE)
			var known=key==simulation.Districts.HOME or areas.has(key)
			if known:
				if not overview_cache.has(key):
					var tiles=simulation.s.terrain if key==simulation.Districts.HOME else areas[key].terrain
					var im=Image.create(Sim.W,Sim.H,false,Image.FORMAT_RGBA8)
					for yy in range(Sim.H):
						for xx in range(Sim.W):im.set_pixel(xx,yy,colors[int(tiles[yy*Sim.W+xx])])
					overview_cache[key]=ImageTexture.create_from_image(im)
				draw_texture_rect(overview_cache[key],rect,false)
			else:draw_rect(rect,Color("243a30"))
			draw_rect(rect,Color("a1b18a") if known else Color("344c3b"),false,2.0/zoom)
			var text=Language.text("Poblado") if key==simulation.Districts.HOME else Language.text(simulation.Districts.direction_name(key)) if known else Language.text("Sin explorar")
			draw_string(get_theme_default_font(),origin+Vector2(15,35)/zoom,text,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(14/zoom),Color("eee3bf") if known else Color("9caa94"))
	var p=simulation.player();draw_circle(Vector2(p.x,p.y)*Sim.TILE,6/zoom,Color("ffe5a3"))
	draw_set_transform(Vector2.ZERO)


