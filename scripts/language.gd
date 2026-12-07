extends RefCounted
# UI translation leaves canonical simulation names and save data unchanged.
static var locale="es"
static var catalog={}
static var cache={}
static var patterns=[]
static var upper_catalog={}
static var lower_catalog={}
static var token_regex=RegEx.new()
static var revision=0

static func use(code: String):
	var next_locale="en" if code=="en" else "es"
	if next_locale!=locale or catalog.is_empty():
		locale=next_locale;revision+=1;cache.clear();TranslationServer.set_locale(locale)
	if catalog.is_empty():
		token_regex.compile("%[0-9.+-]*[sdf]")
		catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
		for source in catalog:
			upper_catalog[str(source).to_upper()]=str(catalog[source]).to_upper()
			lower_catalog[str(source).to_lower()]=str(catalog[source]).to_lower()
			if "%" not in source:continue
			var regex=RegEx.new();var expression="";var index=0;var literal_count=0
			while index<source.length():
				if source.substr(index,2)=="%%":expression+="%";literal_count+=1;index+=2;continue
				if source[index]=="%" and index+1<source.length():
					var end=index+1
					while end<source.length() and source[end] in "0123456789.+-":end+=1
					if end<source.length() and source[end] in "sdf":
						expression+="(.+?)" if source[end]=="s" else "([-+]?\\d+)" if source[end]=="d" else "([-+]?\\d+(?:\\.\\d+)?)"
						index=end+1;continue
				var c=source[index];expression+=("\\"+c if c in ".^$*+?()[]{}|\\" else c);index+=1;literal_count+=1
			if regex.compile("(?s)^"+expression+"$")==OK:patterns.append([regex,catalog[source],literal_count,patterns.size()])
		# Prefer a specific sentence over a broad "%s · %d" pattern.
		# Preserve insertion order for equal literal coverage.
		patterns.sort_custom(func(a,b):return a[2]>b[2] if a[2]!=b[2] else a[3]<b[3])

static func text(value: String) -> String:
	if locale=="es" or value.is_empty():return value
	if cache.has(value):return cache[value]
	var result=str(catalog.get(value,""))
	if result.is_empty():result=str(upper_catalog.get(value,""))
	if result.is_empty():result=str(lower_catalog.get(value,""))
	if result.is_empty():
		for pattern in patterns:
			var match_value=pattern[0].search(value)
			if match_value==null:continue
			result=pattern[1];var args=[]
			for i in range(1,match_value.get_group_count()+1):args.append(text(match_value.get_string(i)))
			for arg in args:
				var found=token_regex.search(result)
				if found!=null:result=result.substr(0,found.get_start())+arg+result.substr(found.get_end())
			result=result.replace("%%","%")
			break
	if result.is_empty():
		result=value
		for separator in ["\n"," · ",": "]:
			if separator in value:
				var pieces=[]
				for piece in value.split(separator):pieces.append(text(piece))
				result=separator.join(pieces);break
	if cache.size()>6000:cache.clear()
	cache[value]=result;return result

static func _property(node,property: String):
	var actual=str(node.get(property));var key="lang_"+property
	var state=node.get_meta(key,{})
	if not state.is_empty() and actual==state.last and int(state.get("revision",-1))==revision:return
	if state.is_empty():state={"source":actual,"last":actual}
	elif actual!=state.last:state.source=actual
	var translated=text(state.source)
	if actual!=translated:node.set(property,translated)
	state.last=translated;state.revision=revision;node.set_meta(key,state)

static func refresh(node):
	if node is Label or (node is Button and not node is OptionButton):_property(node,"text")
	if node is Window:_property(node,"title")
	if node is LineEdit:_property(node,"placeholder_text")
	if node is Control and not node.tooltip_text.is_empty():_property(node,"tooltip_text")
	if node is OptionButton:
		for i in range(node.item_count):
			var key="lang_item_"+str(i);var actual=node.get_item_text(i);var state=node.get_meta(key,{})
			if not state.is_empty() and actual==state.last and int(state.get("revision",-1))==revision:continue
			if state.is_empty():state={"source":actual,"last":actual}
			elif actual!=state.last:state.source=actual
			state.last=text(state.source);state.revision=revision
			if actual!=state.last:node.set_item_text(i,state.last)
			node.set_meta(key,state)
	for child in node.get_children():refresh(child)
