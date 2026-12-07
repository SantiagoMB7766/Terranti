extends RefCounted
# Native pixel drawings, cached by building and architectural period.
const Catalog=preload("res://scripts/history_catalog.gd")
static var cache={}
static var resolved={}
static var herd_textures={}
const BASE = {
	"tent":preload("res://assets/buildings/tent.png"),
	"camp":preload("res://assets/buildings/camp.png"),
	"farm":preload("res://assets/buildings/farm.png"),
	"store":preload("res://assets/buildings/store.png"),
	"hearth":preload("res://assets/buildings/hearth.png"),
	"watchtower":preload("res://assets/buildings/watchtower.png"),
	"woodcamp":preload("res://assets/buildings/woodcamp.png"),
	"quarry":preload("res://assets/buildings/quarry.png"),
	"barracks":preload("res://assets/buildings/barracks.png"),
	"road":preload("res://assets/buildings/road.png")
}

# Nine cached population variants, no per-animal nodes or frame allocations.
# The same 3 by 2 footprint is used by construction and the map renderer.
static func herd_texture(count: int) -> ImageTexture:
	count=clampi(count,0,8)
	if herd_textures.has(count):return herd_textures[count]
	var im=Image.create(84,56,false,Image.FORMAT_RGBA8);im.fill(Color.TRANSPARENT)
	im.fill_rect(Rect2i(1,2,82,52),Color("536849"))
	im.fill_rect(Rect2i(5,7,74,43),Color("859160"))
	for i in range(12):
		var x=8+(i*19)%66;var y=10+(i*13)%34
		im.fill_rect(Rect2i(x,y,3,2),Color("9ba36a"))
	# Back and side fencing.
	im.fill_rect(Rect2i(3,5,78,3),Color("75583b"))
	im.fill_rect(Rect2i(4,9,3,41),Color("a98b58"))
	im.fill_rect(Rect2i(77,9,3,41),Color("a98b58"))
	for x in [4,23,42,61,77]:im.fill_rect(Rect2i(x,2,3,9),Color("d4b77a"))
	for i in range(count):
		var x=10+(i%4)*17;var y=13+int(i/4)*17
		var hide=Color("a37c52") if i%2==0 else Color("c6aa81")
		im.fill_rect(Rect2i(x,y+8,13,3),Color("5c6948"))
		im.fill_rect(Rect2i(x+1,y+2,9,6),hide)
		im.fill_rect(Rect2i(x+9,y,5,6),hide.lightened(0.1))
		im.fill_rect(Rect2i(x+2,y+7,2,3),hide.darkened(0.35))
		im.fill_rect(Rect2i(x+7,y+7,2,3),hide.darkened(0.35))
		im.fill_rect(Rect2i(x+9,y-1,2,2),Color("e2d4b3"))
		im.fill_rect(Rect2i(x+12,y-1,2,2),Color("e2d4b3"))
		im.set_pixel(x+12,y+2,Color("3a342c"))
	# Front rails paint over the pen floor, leaving a central gate.
	for x in [4,23,42,61,77]:im.fill_rect(Rect2i(x,45,3,9),Color("d4b77a"))
	im.fill_rect(Rect2i(4,48,35,3),Color("a98b58"))
	im.fill_rect(Rect2i(45,48,35,3),Color("a98b58"))
	im.fill_rect(Rect2i(39,46,6,6),Color("75583b"))
	herd_textures[count]=ImageTexture.create_from_image(im)
	return herd_textures[count]

static func texture(kind: String, era: int,season: int=0) -> ImageTexture:
	if kind=="livestock_pen":return herd_texture(0)
	var period=Catalog.architecture(era)
	var key=kind+str(period)+str(season if kind=="farm" else 0)
	if cache.has(key):return cache[key]
	var im=Image.create(48,52,false,Image.FORMAT_RGBA8);im.fill(Color.TRANSPARENT)
	box(im,5,44,39,5,"223d2d")
	box(im,8,22,31,24,"403d31");box(im,10,23,27,20,"b09b6a" if period==0 else "a68562" if period==1 else "a3aaa0")
	box(im,10,43,27,3,"665a45");box(im,10,26,27,2,"cbb47d" if period<2 else "c7cbbf")
	if period<2:
		for y in range(11):box(im,6+y,12+y,36-y*2,2,"ab8152" if period==0 else "93634d")
		box(im,5,23,38,2,"594638")
	else:
		box(im,7,19,33,5,"52636a");box(im,10,17,27,2,"90a9a5")
	box(im,21,32,9,14,"443e32");box(im,23,33,5,12,"776144")
	box(im,12,30,5,7,"3d5252");box(im,32,30,4,7,"3d5252")
	match kind:
		"tent":
			if period==0:
				im.fill(Color.TRANSPARENT)
				# Hide-covered shelter with ridge, stitched panel and visible opening.
				for y in range(6,47):
					var left=24-int((y-6)*0.46);var right=24+int((y-6)*0.50)
					box(im,left,y,right-left+1,1,"6e5136")
					if right-left>2:
						box(im,left+1,y,maxi(1,24-left-1),1,"c5a16e")
						box(im,24,y,maxi(1,right-24),1,"97734d")
					if y>19:
						var edge=int((y-19)*0.25)
						box(im,24-edge,y,edge*2+1,1,"4b3930")
						if edge>2:box(im,24-edge+1,y,2,1,"70523c")
				for y in range(12,46,5):
					var seam=24-int((y-6)*0.26)
					box(im,seam,y,2,1,"e6ce9e")
				box(im,7,45,3,5,"785b3e");box(im,38,45,3,5,"785b3e")
				box(im,22,5,4,3,"cdb181")
		"store":
			if period==0:
				im.fill(Color.TRANSPARENT)
				box(im,10,18,28,26,"624e39");box(im,12,20,24,22,"a48355")
				for y in range(22,42,4):box(im,12,y,24,1,"72563b")
				for y in range(13):
					box(im,5+y,6+y,38-2*y,2,"c0a06a" if y%3!=0 else "8c6b47")
				box(im,7,19,34,2,"5d4935")
				box(im,12,43,4,6,"684d32");box(im,31,43,4,6,"684d32")
				box(im,18,32,12,10,"5b4735");box(im,20,34,8,7,"d2b37d")
				box(im,21,35,6,2,"e6cca2")
				box(im,5,39,7,7,"97764a");box(im,6,38,5,2,"c9ae76")
				box(im,35,40,9,7,"806343");box(im,36,39,7,2,"bf9d65")
		"hearth":
			im.fill(Color.TRANSPARENT)
			box(im,9,37,30,9,"594b3d");box(im,13,35,22,12,"594b3d")
			for p in [Vector2i(9,39),Vector2i(13,35),Vector2i(29,35),Vector2i(34,39),Vector2i(29,44),Vector2i(18,45),Vector2i(9,43)]:
				box(im,p.x,p.y,5,4,"85816e");box(im,p.x+1,p.y,3,1,"c4b8a0")
			box(im,15,40,18,3,"825337");box(im,20,37,5,9,"af7846")
			for y in range(22,41):
				var half_width=maxi(1,mini(7,int((y-20)/2)))
				box(im,24-half_width,y,2*half_width+1,1,"d85a32")
				if y>=27:box(im,24-maxi(0,half_width-2),y,maxi(1,2*half_width-3),1,"f7ae4b")
				if y>=34:box(im,22,y,5,1,"ffe5a0")
			box(im,17,42,2,1,"ee9355");box(im,29,43,2,1,"ee9355")
		"farm":
			im.fill(Color.TRANSPARENT)
			box(im,2,28,44,23,"98734d")
			for y in [30,36,42,48]:
				box(im,3,y,42,1,"6f5339")
				for x in [6,13,20,27,34,41]:
					if season==3:box(im,x,y-2,2,2,"b6a078");continue
					var h=2 if season==0 else 4
					box(im,x,y-h,1,h,"547443");box(im,x-1,y-h,3,2,"d9ba69" if season==2 else "87a455")
		"woodcamp":
			im.fill(Color.TRANSPARENT)
			for y in [34,40,46]:
				box(im,7,y,32,4,"6f5238");box(im,8,y,29,1,"b29561");box(im,37,y,4,4,"d1b379")
			box(im,9,21,3,13,"84643f");box(im,9,20,12,3,"b8c0b1")
		"quarry":
			im.fill(Color.TRANSPARENT);box(im,3,33,43,17,"6c7468");box(im,7,36,35,12,"8c9382")
			for x in [8,18,29]:box(im,x,39,8,5,"b6bcab");box(im,x+1,38,5,2,"d0d3bb")
			box(im,34,22,2,17,"92744b");box(im,29,23,11,3,"b4c0b6")
		"loom":
			box(im,15,25,20,18,"d8c99d");box(im,12,24,3,23,"775e3d");box(im,35,24,3,23,"775e3d")
			for x in [18,22,26,30]:box(im,x,26,1,16,"aa9c77")
		"dyeworks":
			box(im,9,33,12,12,"8c749e");box(im,25,33,12,12,"699ba5");box(im,10,32,10,3,"c3a1cd");box(im,26,32,10,3,"a0c6c2")
		"archery_range":
			box(im,10,15,29,27,"00000000");box(im,21,29,4,16,"806546");box(im,12,22,22,17,"b9a478");box(im,17,26,13,9,"a56b56");box(im,21,28,5,5,"e6d3a0")
		"stone_store":
			for y in [27,33,39]:box(im,11,y,25,2,"736f60")
		"wall","gate":
			im.fill(Color.TRANSPARENT)
			for x in [5,13,21,29,37]:
				if kind=="gate" and x in [13,21,29]:continue
				box(im,x,18,6,29,"80633f");box(im,x+1,15,4,31,"b4935d");box(im,x+2,12,2,3,"d2b77d")
			box(im,4,28,40,3,"705338");box(im,4,39,40,3,"705338")
			if kind=="gate":box(im,10,28,27,17,"00000000");box(im,4,24,40,4,"c6aa70")
		"prison":
			for x in [12,14,16,22,24,26,28,32,34]:box(im,x,30,1,12,"b3b5a5")
			box(im,21,30,9,2,"6d7676");box(im,27,38,2,2,"d7bc72")
		"firepost":
			box(im,20,31,15,13,"722f2b");box(im,22,32,11,11,"cc7460")
			box(im,9,37,8,8,"516e83");box(im,10,35,6,3,"84b7c1");box(im,11,39,4,3,"aecfd0")
			if period==2:box(im,22,38,10,4,"b54c43");box(im,23,42,3,2,"303c3a");box(im,30,42,3,2,"303c3a")
		"watchhouse":
			box(im,23,24,5,7,"ceb86f");box(im,22,25,7,4,"ceb86f");box(im,24,25,3,3,"647b81")
			box(im,40,21,1,24,"635541");box(im,41,21,6,5,"7b9eaa")
		"infirmary":
			box(im,21,23,10,8,"e3d8bb");box(im,25,24,2,6,"b95a50");box(im,23,26,6,2,"b95a50")
		"school":
			box(im,19,24,14,6,"e2c984");box(im,25,24,1,6,"71583e");box(im,20,25,4,1,"887047");box(im,27,27,5,1,"887047")
		"hunter_lodge":
			box(im,23,25,5,4,"d4c497");box(im,22,22,2,5,"d4c497");box(im,28,22,2,5,"d4c497");box(im,20,20,2,4,"d4c497");box(im,30,20,2,4,"d4c497")
		"workshop":
			box(im,33,9,5,13,"6b6256");box(im,32,8,7,2,"b3a58b");box(im,24,24,2,7,"694f37");box(im,21,23,8,3,"c3c5b6")
		"power":
			box(im,15,10,3,13,"83928b");box(im,30,10,3,13,"83928b");box(im,12,11,24,2,"526b74");box(im,13,15,22,2,"526b74")
			box(im,22,25,9,6,"ddc367");box(im,26,25,2,6,"695d3e")
		"laboratory":
			box(im,11,28,25,10,"6b9caa");box(im,12,29,23,2,"a9d4cf");box(im,22,27,1,11,"45666b")
			box(im,20,15,10,4,"c8d4c4");box(im,23,11,4,7,"c8d4c4")
		"toolbench":
			box(im,7,17,33,26,"00000000");box(im,9,30,30,5,"9b7c4e");box(im,12,35,3,11,"604d36");box(im,32,35,3,11,"604d36");box(im,18,24,7,7,"aeb8ac");box(im,26,28,8,3,"786c52")
		"fishing_camp":
			box(im,7,22,34,21,"00000000");box(im,4,39,39,5,"6b9ea8");box(im,8,31,31,4,"b29a65");box(im,12,35,3,9,"6b593c");box(im,32,35,3,9,"6b593c");box(im,27,19,2,14,"8e754e");box(im,17,31,10,2,"d8c88c")
		"pottery_kiln","smelter":
			box(im,13,15,23,29,"a37454");box(im,18,8,12,10,"8f765c");box(im,20,31,10,13,"503f30");box(im,22,35,6,8,"d9954d");box(im,24,33,2,8,"e7ca74")
			if kind=="smelter":box(im,32,11,5,14,"606c61");box(im,8,40,9,5,"b08c61")
		"forge":
			box(im,13,35,21,4,"839081");box(im,19,39,10,5,"5b6c60");box(im,31,28,7,5,"d39a56");box(im,31,22,3,13,"554c3d")
		"granary":
			box(im,11,22,25,18,"ac9363");box(im,13,40,4,7,"635638");box(im,30,40,4,7,"635638");box(im,13,27,21,2,"715d3f");box(im,13,33,21,2,"715d3f");box(im,19,25,2,12,"e0c57a");box(im,24,25,2,12,"e0c57a")
		"spaceport":
			box(im,21,6,9,33,"cdd0bb");box(im,23,2,5,8,"dfe0ce");box(im,25,0,1,3,"e5d1a3")
			box(im,23,16,5,6,"4d7e94");box(im,17,32,4,8,"aa6e5c");box(im,30,32,4,8,"aa6e5c");box(im,22,39,7,5,"c99354")
	cache[key]=ImageTexture.create_from_image(im)
	return cache[key]

static func box(im: Image,x: int,y: int,w: int,h: int,color: String):
	im.fill_rect(Rect2i(x,y,w,h).intersection(Rect2i(0,0,48,52)),Color(color))

static func resolve(kind: String,era: int,season: int=0) -> Texture2D:
	if kind=="livestock_pen":return herd_texture(0)
	var key=kind+":"+str(Catalog.architecture(era))+":"+str(season if kind=="farm" else 0)
	if resolved.has(key):return resolved[key]
	var source=texture(kind,era,season) if kind in ["farm","woodcamp","quarry","hearth","tent","store"] or Catalog.BUILDINGS.has(kind) or (era>=6 and kind in ["barracks","watchtower"]) else BASE.get(kind)
	if source==null:return null
	if kind=="farm":
		var field=AtlasTexture.new();field.atlas=source;field.region=Rect2(0,24,48,28);resolved[key]=field;return field
	if kind=="road":return source
	var image=source.get_image();var left=image.get_width();var top=image.get_height();var right=0;var bottom=0
	# Align the opaque structure, ignoring the old semitransparent baked shadow.
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel=image.get_pixel(x,y)
			if pixel.a<0.8 or pixel.is_equal_approx(Color("223d2d")):continue
			left=mini(left,x);top=mini(top,y);right=maxi(right,x+1);bottom=maxi(bottom,y+1)
	var used=Rect2i(left,top,maxi(1,right-left),maxi(1,bottom-top))
	var cropped=AtlasTexture.new();cropped.atlas=source;cropped.region=used
	resolved[key]=cropped;return cropped

static func world_rect(kind: String,era: int,cell: Vector2) -> Rect2:
	if kind in ["farm","livestock_pen"]:return Rect2((cell+Vector2(-1,-1))*28,Vector2(84,56))
	var tex=resolve(kind,era)
	if tex==null:return Rect2()
	var width=28.0 if kind in ["wall","gate"] else 38.0 if kind=="hearth" else 66.0 if kind=="watchtower" else 76.0
	var height=width*float(tex.get_height())/maxf(1,tex.get_width())
	var foot=(cell+Vector2(0.5,1))*28.0
	return Rect2(foot-Vector2(width/2,height),Vector2(width,height))
