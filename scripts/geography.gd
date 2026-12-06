extends RefCounted

static var _mask: Image
static var _presets=[]

static func mask() -> Image:
	if _mask == null: _mask = load("res://assets/land_mask.png").get_image()
	return _mask

static func is_land(lon: float, lat: float) -> bool:
	var im = mask()
	var x = clampi(int((lon + 180.0) / 360.0 * im.get_width()),0,im.get_width()-1)
	var y = clampi(int((90.0 - lat) / 180.0 * im.get_height()),0,im.get_height()-1)
	return im.get_pixel(x,y).r > 0.5

static func describe(lon: float, lat: float) -> Dictionary:
	var biome = "Templado"
	var food = 1.0
	var winter = 0.8
	var region = "Tierras de " + ("oriente" if lon > 35 else "occidente")
	if absf(lat) > 55:
		biome = "Boreal"; food = 0.7; winter = 1.5
	elif absf(lat) < 15:
		biome = "Tropical"; food = 1.15; winter = 0.3
	elif (lon > -18 and lon < 55 and lat > 14 and lat < 32) or (lon > 113 and lon < 145 and lat > -32 and lat < -20):
		biome = "Árido"; food = 0.65; winter = 0.4
	elif absf(lat) < 30:
		biome = "Subtropical"; food = 1.05; winter = 0.5
	if _presets.is_empty():_presets=JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))
	var presets=_presets
	var distance = 9.0
	for r in presets:
		var d = Vector2(lon-float(r.lon),lat-float(r.lat)).length()
		if d < distance:
			distance = d; region = r.name
	return {"name":region, "biome":biome, "fertility":food, "winter":winter, "lon":lon, "lat":lat}
