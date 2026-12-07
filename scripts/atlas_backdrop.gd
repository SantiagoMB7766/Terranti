extends Control
const Planet=preload("res://scripts/planet.gd")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE;resized.connect(queue_redraw)
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("142b31"))
	var scale_value=maxf(size.x/370.0,size.y/195.0)
	var center=size*Vector2(0.62,0.50)
	for c in Planet.countries():
		for ring in c.rings:
			var points=PackedVector2Array()
			for p in ring:points.append(center+Vector2(float(p[0])-15,-float(p[1])-5)*scale_value)
			if points.size()<3:continue
			# Outlines tolerate multi-part coastlines without triangulation artefacts.
			draw_polyline(points,Color("6b8274"),1,true)
	for lon in range(-180,181,30):
		var x=center.x+(lon-15)*scale_value
		draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.58,0.68,0.59,0.08),1)
	for lat in range(-60,91,30):
		var y=center.y+(-lat-5)*scale_value
		draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.58,0.68,0.59,0.08),1)
	draw_rect(Rect2(0,0,minf(390,size.x-48),size.y),Color(0.06,0.13,0.15,0.96))
	var compass=Vector2(size.x-80,80)
	draw_arc(compass,30,0,TAU,48,Color("b5a479"),1)
	draw_colored_polygon(PackedVector2Array([compass+Vector2(0,-27),compass+Vector2(-7,12),compass,compass+Vector2(7,12)]),Color("d4c28e"))
