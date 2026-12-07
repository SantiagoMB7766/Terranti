extends Control
const Planet=preload("res://scripts/planet.gd")
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE;resized.connect(queue_redraw)
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("151e1c"))
	var scale_value=maxf(size.x/365.0,size.y/210.0)
	var center=size*Vector2(0.69,0.50)
	for c in Planet.countries():
		for ring in c.rings:
			var points=PackedVector2Array()
			for p in ring:points.append(center+Vector2(float(p[0])-15,-float(p[1])-5)*scale_value)
			if points.size()<3:continue
			# Outlines tolerate multi-part coastlines without triangulation artefacts.
			draw_polyline(points,Color("42554d"),1,true)
	for lon in range(-180,181,30):
		var x=center.x+(lon-15)*scale_value
		draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.58,0.68,0.59,0.08),1)
	for lat in range(-60,91,30):
		var y=center.y+(-lat-5)*scale_value
		draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.58,0.68,0.59,0.08),1)
	# Static tonal veil, no shader or animated full-screen pass.
	if size.x>size.y:
		var width=minf(510,size.x*0.56)
		for i in range(12):
			draw_rect(Rect2(width*i/12.0,0,width/12.0+1,size.y),Color(0.082,0.118,0.11,0.97-0.8*float(i)/11.0))
	else:draw_rect(Rect2(Vector2.ZERO,size),Color(0.082,0.118,0.11,0.48))
	var compass=Vector2(size.x-70,70)
	draw_arc(compass,23,0,TAU,32,Color("7e8d7f"),1)
	draw_colored_polygon(PackedVector2Array([compass+Vector2(0,-20),compass+Vector2(-5,9),compass,compass+Vector2(5,9)]),Color("c5ab7c"))
