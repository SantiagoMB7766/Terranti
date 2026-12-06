extends RefCounted

const SKINS = ["e5bd94", "c8956e", "aa7454", "79503e", "523b32"]
const HAIRS = ["342b28", "66432c", "a37442", "dac58a", "9b5b3b", "b8b4a7"]
const CLOTHES = ["b5a16b", "719478", "799caa", "b67d66", "a291b1", "d4be84"]
const HAIR_NAMES = ["Corto", "Largo", "Recogido", "Trenzas", "Rapado", "Ondulado"]
const Catalog=preload("res://scripts/history_catalog.gd")
static var cache = {}

static func generated(rng: RandomNumberGenerator, faction: int = 0) -> Dictionary:
	var gender=rng.randi_range(0,1)
	return {"skin":rng.randi_range(0,4), "hair":rng.randi_range(0,5), "style":rng.randi_range(0,4), "beard":rng.randi_range(0,2) if gender==0 else 0, "cloth":posmod(faction,6), "gender":gender, "eyes":rng.randi_range(0,2),"accessory":rng.randi_range(0,3)}

static func texture(look: Dictionary, royal: bool = false, child: bool = false, pose: int = 0, era: int = 0, role: String = "", facing: String="down") -> ImageTexture:
	var period=Catalog.architecture(era)
	var key = JSON.stringify(look) + str(royal) + str(child) + str(pose)+str(period)+role+facing
	if cache.has(key): return cache[key]
	var image = Image.create(24, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var skin = Color(SKINS[clampi(int(look.get("skin",0)),0,4)])
	var hair = Color(HAIRS[clampi(int(look.get("hair",0)),0,5)])
	var cloth = Color(CLOTHES[clampi(int(look.get("cloth",0)),0,5)])
	var dark = Color("28372c")
	_box(image, Rect2i(6,28,13,2), Color(0.03,0.08,0.05,0.22))
	_box(image, Rect2i(8,23,3,6), dark)
	_box(image, Rect2i(14,23,3,6), dark)
	_box(image, Rect2i(7,14,11,10), cloth)
	_box(image, Rect2i(7,15,2,8), cloth.darkened(0.17))
	_box(image, Rect2i(15,15,2,6), cloth.lightened(0.10))
	_box(image, Rect2i(5,16,3,7), cloth.darkened(0.10))
	_box(image, Rect2i(5,22,3,2), skin)
	_box(image, Rect2i(18,16,3,7), cloth)
	_box(image, Rect2i(18,22,3,2), skin)
	_box(image, Rect2i(8,5,10,10), skin)
	_box(image, Rect2i(8,6,2,8), skin.darkened(0.10))
	_box(image, Rect2i(10,6,6,1), skin.lightened(0.07))
	_box(image, Rect2i(7,7,1,5), skin.darkened(0.14))
	_box(image, Rect2i(18,7,1,5), skin.darkened(0.14))
	var eyes=["49372f","527c9a","527652"][clampi(int(look.get("eyes",0)),0,2)]
	_box(image, Rect2i(10,9,2,2), Color(eyes))
	_box(image, Rect2i(15,9,2,2), Color(eyes))
	_box(image, Rect2i(13,12,3,1), skin.darkened(0.28))
	var style = int(look.get("style",0))
	if style != 4:
		_box(image, Rect2i(8,3,10,3), hair)
		_box(image, Rect2i(7,5,3,4), hair)
		if style == 1:
			_box(image, Rect2i(5,5,3,13), hair)
			_box(image, Rect2i(18,5,3,13), hair)
		if style == 2: _box(image, Rect2i(16,1,5,5), hair)
		if style==5:_box(image,Rect2i(6,3,14,4),hair);_box(image,Rect2i(6,5,3,7),hair);_box(image,Rect2i(18,5,3,7),hair)
		if style == 3:
			_box(image, Rect2i(5,6,2,15), hair)
			_box(image, Rect2i(19,6,2,15), hair)
	if not child and int(look.get("beard",0)) > 0 and int(look.get("gender",0)) == 0:
		_box(image, Rect2i(9,12,9,3 if int(look.get("beard",0)) == 1 else 6), hair)
	if int(look.get("gender",0))==1:
		_box(image,Rect2i(7,18,2,7),cloth.lightened(0.12))
		_box(image,Rect2i(16,18,2,7),cloth.lightened(0.12))
	var accessory=int(look.get("accessory",0))
	if accessory==4:_box(image,Rect2i(15,7,1,6),Color("a75f50"))
	if accessory==5:
		for x in [9,11,15,17]:_box(image,Rect2i(x,11,1,1),Color("a67c58"))
	if accessory==1:
		_box(image,Rect2i(7,5,12,1),Color("dfb66b"))
	elif accessory==2:
		_box(image,Rect2i(7,12,1,3),Color("d7b364"))
		_box(image,Rect2i(18,12,1,3),Color("d7b364"))
	elif accessory==3:
		_box(image,Rect2i(8,11,2,1),Color("a96047"))
		_box(image,Rect2i(18,11,2,1),Color("a96047"))
	_box(image, Rect2i(8,23,10,2), Color("6b5537"))
	_box(image, Rect2i(8,28,4,2), Color("514638"))
	_box(image, Rect2i(14,28,4,2), Color("514638"))
	if period>=1 and not child:
		_box(image,Rect2i(9,15,3,8),cloth.darkened(0.2));_box(image,Rect2i(15,15,3,8),cloth.lightened(0.15))
	if period>=2 and not child:
		_box(image,Rect2i(10,14,6,2),Color("e4d9b9"));_box(image,Rect2i(12,16,2,6),cloth.darkened(0.35))
		for y in [17,20]:_box(image,Rect2i(12,y,1,1),Color("d9cba5"))
		if role=="Vigilante":
			_box(image,Rect2i(6,15,13,9),Color("4f6876"));_box(image,Rect2i(7,3,12,3),Color("3d5361"));_box(image,Rect2i(8,6,13,1),Color("303e49"));_box(image,Rect2i(8,16,2,2),Color("e4cb7c"))
		elif role=="Bombero":
			_box(image,Rect2i(6,15,13,9),Color("a95b4d"));_box(image,Rect2i(6,20,13,2),Color("dfc87d"));_box(image,Rect2i(7,3,12,3),Color("d9b465"));_box(image,Rect2i(6,6,14,1),Color("bd9550"))
		elif role=="Sanador":
			_box(image,Rect2i(6,15,13,9),Color("ddd8bf"));_box(image,Rect2i(8,16,3,1),Color("b16c5d"));_box(image,Rect2i(9,15,1,3),Color("b16c5d"))
	if facing in ["left","right"]:
		image.fill_rect(Rect2i(4,0,18,15),Color.TRANSPARENT)
		_box(image,Rect2i(10,5,8,10),skin);_box(image,Rect2i(18,9,2,3),skin)
		_box(image,Rect2i(16,8,2,2),Color(eyes));_box(image,Rect2i(16,12,3,1),skin.darkened(0.28))
		if style!=4:_box(image,Rect2i(9,3,10,4),hair);_box(image,Rect2i(9,6,3,7),hair)
		if style in [1,3]:_box(image,Rect2i(8,7,3,12),hair)
	elif facing=="up":
		_box(image,Rect2i(8,5,10,10),skin if style==4 else hair)
		_box(image,Rect2i(7,14,11,9),cloth.darkened(0.08))
		if style in [1,3]:_box(image,Rect2i(7,6,12,12),hair)
	if royal and era<6:
		_box(image,Rect2i(7,5,12,2),Color("b88e58"));_box(image,Rect2i(12,5,2,3),Color("dbc28c"))
	elif royal:
		_box(image, Rect2i(6,5,14,2), Color("e6c773"))
		_box(image, Rect2i(11,4,3,4), Color("f3df9d"))
	# Four actual strides: opposite legs and arms move; idle has both feet grounded.
	image.fill_rect(Rect2i(4,24,18,8),Color.TRANSPARENT)
	var stride=[0,-2,0,2,0][clampi(pose,0,4)]
	for side in range(2):
		var dy=stride if side==0 else -stride
		var x=8 if side==0 else 14
		_box(image,Rect2i(x,24,3,5+mini(0,dy)),dark.lightened(0.05) if side==0 else dark)
		_box(image,Rect2i(x,28+dy,4,2),Color("514638"))
	if pose>0:
		for side in range(2):
			var x=4 if side==0 else 18;var dy=signi(stride)*(1 if side==0 else -1)
			image.fill_rect(Rect2i(x,15,4,10),Color.TRANSPARENT)
			_box(image,Rect2i(x+1,16+dy,3,6),cloth.darkened(0.1) if side==0 else cloth)
			_box(image,Rect2i(x+1,22+dy,3,2),skin)
	if facing=="left":image.flip_x()
	var result = ImageTexture.create_from_image(image)
	if cache.size() > 1024: cache.clear()
	cache[key] = result
	return result

static func _box(im: Image, rect: Rect2i, color: Color):
	im.fill_rect(rect.intersection(Rect2i(0,0,24,32)), color)
