extends Control
# Read-only map of the generated foreign village. Clicking a resident selects
# their census identity, not a local agent with an overlapping numerical ID.
signal resident_selected(person: Array)
const Layout=preload("res://scripts/settlement_layout.gd")
const Art=preload("res://scripts/building_art.gd")
var layout={}
var ground: ImageTexture
var selected_id=0

func _ready():
	custom_minimum_size=Vector2(0,300)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func attach(value: Dictionary):
	layout=value;selected_id=0
	var image=Image.create(Layout.W,Layout.H,false,Image.FORMAT_RGBA8)
	for y in range(Layout.H):
		for x in range(Layout.W):
			var color=Color("8ca36b")
			match int(layout.terrain[y*Layout.W+x]):
				1:color=Color("4d704c")
				2:color=Color("a2a294")
			if x>=2 and x<=61 and y in [8,15,22,29,36]:color=Color("b8a47a")
			image.set_pixel(x,y,color)
	ground=ImageTexture.create_from_image(image)
	queue_redraw()

func _map_rect() -> Rect2:
	var scale_value=minf(size.x/Layout.W,size.y/Layout.H)
	var extent=Vector2(Layout.W,Layout.H)*scale_value
	return Rect2((size-extent)*0.5,extent)

func _draw():
	if ground==null:return
	var bounds=_map_rect();var unit=bounds.size.x/Layout.W
	if unit<=0:return
	draw_rect(Rect2(Vector2.ZERO,size),Color("203429"))
	draw_texture_rect(ground,bounds,false)
	for building in layout.buildings:
		var texture=Art.resolve(building.kind,int(layout.era))
		if texture==null:continue
		var width=unit*(3.0 if building.kind=="farm" else 2.7)
		var height=width*float(texture.get_height())/maxf(1,texture.get_width())
		var foot=bounds.position+(Vector2(building.cell)+Vector2(0.5,1.0))*unit
		draw_texture_rect(texture,Rect2(foot-Vector2(width/2.0,height),Vector2(width,height)),false)
	for row in layout.residents:
		var point=bounds.position+(Vector2(row.cell)+Vector2(0.5,0.5))*unit
		var radius=maxf(1.5,unit*0.32)
		if int(row.person[0])==selected_id:draw_circle(point,radius+2.0,Color("f4cd76"))
		draw_circle(point,radius,Color("30392c"))
		draw_circle(point,maxf(1.0,radius-1.0),Color("efe5cf"))
	draw_rect(bounds,Color("b9b395"),false,1.0)

func _gui_input(event: InputEvent):
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed or ground==null:return
	var bounds=_map_rect();var unit=bounds.size.x/Layout.W
	if unit<=0 or not bounds.has_point(event.position):return
	var cursor=(event.position-bounds.position)/unit
	var closest=[];var distance=1.2
	for row in layout.residents:
		var d=cursor.distance_to(Vector2(row.cell)+Vector2(0.5,0.5))
		if d<distance:closest=row.person;distance=d
	if closest.is_empty():return
	selected_id=int(closest[0]);queue_redraw();resident_selected.emit(closest.duplicate());accept_event()
