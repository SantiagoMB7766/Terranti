extends RefCounted
# Small vector symbols are rendered by Godot at UI resolution; no fonts or external service.
static var cache={}
static func texture(key: String) -> ImageTexture:
	if cache.has(key):return cache[key]
	var aliases={"fine_tools":"tools","spear_drill":"weapons","bowmaking":"hunt","weaving":"cloth","dyeing":"pigment","masonry":"castle","logistics":"wood","stoneworking":"flint","fishing":"fish","agriculture":"grain","copperworking":"copper","bronze_alloy":"bronze","ironworking":"iron","administration":"writing","guilds":"tools","scientific_method":"research","industrialization":"industry","electricity":"electricity","computing":"computing","rocketry":"rocket","weapons":"weapons"}
	aliases.merge({"Recolector":"forage","Leñador":"wood","Cantero":"flint","Constructor":"tools","Sabio":"writing","Agricultor":"grain","Cazador":"hunt","Vigilante":"shield","Bombero":"water","Sanador":"medicine","Artesano":"tools","Pescador":"fish","Pastor":"hides","Minero":"iron_ore","Maestro":"book","Ingeniero":"electricity","Investigador":"research","Gobernante":"council","Aprendiz":"book","Regente":"council","Guardián":"weapons"})
	var kind=str(aliases.get(key,key));var body=""
	match kind:
		"fiber":body='<path d="M7 29Q3 15 11 3M15 30Q23 15 16 3M24 29Q29 14 23 4" fill="none" stroke="#d7c78c" stroke-width="3"/>'
		"cloth","dyed_cloth":
			var color="#a28db3" if kind=="dyed_cloth" else "#d2c7a0"
			body='<path d="M5 4H27V28L22 25L17 28L12 25L5 28Z" fill="'+color+'" stroke="#746d59" stroke-width="2"/><path d="M10 8V23M17 8V23M23 8V23M8 12H25M8 19H25" stroke="#ece2be" stroke-width="1"/>'
		"pigment":body='<path d="M6 11H26L24 28H8Z" fill="#ae756b" stroke="#66524c" stroke-width="2"/><ellipse cx="16" cy="11" rx="10" ry="5" fill="#9674aa" stroke="#62526e" stroke-width="2"/>'
		"bows":body='<path d="M7 3Q31 16 7 29L12 16Z" fill="none" stroke="#bda16b" stroke-width="3"/><path d="M3 16H30M25 11L30 16L25 21" fill="none" stroke="#bdc8bb" stroke-width="2"/>'
		"wood":body='<path d="M7 9L24 6L29 20L13 26Z" fill="#a48150" stroke="#664f35" stroke-width="2"/><ellipse cx="10" cy="18" rx="7" ry="9" fill="#ceb47d" stroke="#84673f" stroke-width="2"/><ellipse cx="10" cy="18" rx="3" ry="5" fill="none" stroke="#997b4d" stroke-width="2"/>'
		"forage":body='<path d="M8 28L17 4M11 19L25 12" stroke="#78935e" stroke-width="3"/><g fill="#a989ad" stroke="#735d79" stroke-width="1"><circle cx="10" cy="11" r="4"/><circle cx="19" cy="12" r="4"/><circle cx="22" cy="21" r="4"/><circle cx="10" cy="22" r="4"/></g>'
		"hunt":body='<path d="M8 4Q30 16 8 29L13 16Z" fill="none" stroke="#b99b64" stroke-width="2"/><path d="M4 16H29M24 11L29 16L24 21" fill="none" stroke="#d2d1b3" stroke-width="2"/>'
		"water":body='<path d="M8 13V8Q16 0 24 8V13" fill="none" stroke="#aab9aa" stroke-width="2"/><path d="M5 12H27L24 29H8Z" fill="#7aabb4" stroke="#466d75" stroke-width="2"/><path d="M8 17H24" stroke="#c3d7cf" stroke-width="2"/>'
		"shield":body='<path d="M5 8L16 3L27 8L25 22L16 29L7 22Z" fill="#7a9fa7" stroke="#426168" stroke-width="2"/><circle cx="16" cy="15" r="4" fill="#dec682"/>'
		"book":body='<path d="M3 6Q10 2 16 7Q22 2 29 6V27Q22 23 16 28Q10 23 3 27Z" fill="#dfcfa0" stroke="#887750" stroke-width="2"/><path d="M16 8V26M7 11H12M7 16H12M21 11H26M21 16H26" stroke="#a08e64" stroke-width="1.5"/>'
		"council":body='<circle cx="16" cy="8" r="5" fill="#d7bc88"/><circle cx="6" cy="13" r="4" fill="#a38160"/><circle cx="26" cy="13" r="4" fill="#bb9b70"/><path d="M8 29V19Q16 13 24 19V29Z" fill="#c5ac70"/><path d="M1 29V21Q4 17 7 20M25 20Q28 17 31 21V29" fill="#839874"/>'
		"flint":body='<path d="M7 22L10 9L20 4L26 13L23 26L12 29Z" fill="#aeb8ac" stroke="#52645b" stroke-width="2"/><path d="M10 21L18 10L23 16L14 25" fill="none" stroke="#dce0ca" stroke-width="2"/>'
		"hides":body='<path d="M8 5L14 8L19 5L24 7L23 13L29 19L24 24L20 23L17 29L11 26L10 22L4 21L7 15Z" fill="#bda16a" stroke="#705b3f" stroke-width="2"/>'
		"grain","food":body='<path d="M16 29V6M16 15L9 9M16 19L23 12M16 23L9 18" fill="none" stroke="#71814b" stroke-width="2"/><g fill="#e5c574"><ellipse cx="12" cy="9" rx="3" ry="5" transform="rotate(-40 12 9)"/><ellipse cx="20" cy="13" rx="3" ry="5" transform="rotate(40 20 13)"/><ellipse cx="12" cy="19" rx="3" ry="5" transform="rotate(-40 12 19)"/><ellipse cx="17" cy="5" rx="3" ry="4"/></g>'
		"fish":body='<path d="M4 16Q15 1 25 15L30 10V23L25 18Q14 30 4 16Z" fill="#78aeb5" stroke="#385d65" stroke-width="2"/><circle cx="10" cy="14" r="1.5" fill="#243b3b"/><path d="M14 25H27" stroke="#8bbac2" stroke-width="2"/>'
		"clay":body='<path d="M4 23L7 13L15 10L25 14L29 24L19 29L7 28Z" fill="#ae7e66" stroke="#735748" stroke-width="2"/><path d="M8 21L14 17L21 20" fill="none" stroke="#d5a287" stroke-width="2"/>'
		"pottery":body='<path d="M11 5H22V10Q28 13 27 22Q26 29 16 29Q5 29 5 22Q4 13 11 10Z" fill="#bf8062" stroke="#745443" stroke-width="2"/><path d="M9 15H24M8 21H25" stroke="#e2b088" stroke-width="2"/>'
		"copper","bronze","iron","copper_ore","tin_ore","iron_ore":
			var color="#c28b64" if kind.begins_with("copper") else "#c4ad68" if kind=="bronze" else "#c3c6b5" if kind=="tin_ore" else "#87978e" if kind=="iron_ore" else "#9eaeb0"
			body='<path d="M4 22L10 11L24 9L29 20L23 27H9Z" fill="'+color+'" stroke="#4d5c58" stroke-width="2"/><path d="M10 11L14 20H28M14 20L10 27" stroke="#e1d3b0" stroke-width="1.5"/>'
			if kind.ends_with("_ore"):body+='<path d="M9 12L14 7L19 10L23 8L26 15L20 18L15 14Z" fill="#c6b994" stroke="#69786a" stroke-width="1.5"/>'
		"charcoal":body='<path d="M3 22L9 10L16 15L21 5L29 18L25 28H8Z" fill="#46514c" stroke="#263d35" stroke-width="2"/><path d="M9 17L11 22M21 12L24 20" stroke="#8b9280" stroke-width="2"/>'
		"tools":body='<path d="M8 29L22 7" stroke="#a68455" stroke-width="5"/><path d="M10 9L21 3L28 8L22 17Z" fill="#b7c3b0" stroke="#4d6458" stroke-width="2"/>'
		"weapons":body='<path d="M5 9L16 4L27 9L24 23L16 29L8 23Z" fill="#789689" stroke="#3c594b" stroke-width="2"/><path d="M16 8V25M9 16H23" stroke="#e8cf87" stroke-width="3"/>'
		"writing":body='<rect x="5" y="3" width="22" height="26" rx="3" fill="#c6ae7d" stroke="#796345" stroke-width="2"/><path d="M10 9H22M10 14H19M10 19H23M10 24H16" stroke="#766147" stroke-width="2"/>'
		"castle":body='<path d="M4 28V8H8V4H13V9H19V4H24V8H28V28Z" fill="#a4aaa0" stroke="#526256" stroke-width="2"/><path d="M13 28V19Q16 14 19 19V28" fill="#536456"/>'
		"printing":body='<path d="M7 4H25V28H7Z" fill="#8b7754" stroke="#4b5949" stroke-width="2"/><path d="M4 10H28V15H4Z" fill="#d1b97b"/><rect x="11" y="19" width="11" height="7" fill="#e8dabc"/><path d="M13 22H20" stroke="#8b8063" stroke-width="2"/>'
		"electricity":body='<path d="M18 2L5 18H14L11 30L28 12H18L22 2Z" fill="#e2c36c" stroke="#9c8249" stroke-width="1.5"/>'
		"medicine":body='<rect x="4" y="4" width="24" height="24" rx="4" fill="#dfdfcb" stroke="#859789" stroke-width="2"/><path d="M13 8H19V13H24V19H19V24H13V19H8V13H13Z" fill="#b76559"/>'
		"rocket":body='<path d="M11 23V11Q16 0 21 11V23Z" fill="#d5d9c7" stroke="#596d68" stroke-width="2"/><path d="M11 17L5 25H11M21 17L27 25H21" fill="#ac7563"/><circle cx="16" cy="13" r="3" fill="#699aab"/><path d="M13 25L16 31L20 25" fill="#d6aa61"/>'
		"computing":body='<rect x="3" y="4" width="26" height="19" rx="2" fill="#7a938b" stroke="#405a50" stroke-width="2"/><rect x="6" y="7" width="20" height="12" fill="#a6d0bb"/><path d="M16 23V28M9 29H24" stroke="#7b988c" stroke-width="3"/>'
		"industry":body='<path d="M3 28V15L12 10V16L21 11V17H29V28Z" fill="#9a8e75" stroke="#536456" stroke-width="2"/><rect x="23" y="3" width="5" height="15" fill="#a07a63"/><path d="M7 22H10M15 22H18M23 22H26" stroke="#d6ca9e" stroke-width="3"/>'
		_:body='<path d="M12 4H20V12L26 24Q26 29 16 29Q6 29 6 24L12 12Z" fill="#89b3ae" stroke="#496c63" stroke-width="2"/><path d="M9 22H23M12 5H20" stroke="#cddcbf" stroke-width="2"/>'
	var image=Image.new();image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">'+body+'</svg>')
	cache[key]=ImageTexture.create_from_image(image)
	return cache[key]
