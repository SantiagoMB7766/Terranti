extends HTTPRequest
const Language=preload("res://scripts/language.gd")
const ACTIONS=["none","follow","stop","rest","work","share_food","join_party","leave_party","ask_favor"]
const JOBS={"food":"Recolector","wood":"Leñador","stone":"Cantero","hunt":"Cazador","fish":"Pescador","build":"Constructor","research":"Sabio"}
const SCHEMA={"type":"object","additionalProperties":false,"required":["reply","intent","action"],"properties":{"reply":{"type":"string"},"intent":{"type":"string","enum":["neutral","insult","apology","praise"]},"action":{"type":"object","additionalProperties":false,"required":["type","job"],"properties":{"type":{"type":"string","enum":ACTIONS},"job":{"type":"string","enum":["","food","wood","stone","hunt","fish","build","research"]}}}}}
# Every conversation has a bounded request, including cold starts.
const CONTEXT_TOKENS=2048
const REPLY_TOKENS=144
const HISTORY_LIMIT=6
const KEEP_ALIVE="10m"
const COMPACT_KEEP_ALIVE="1m"
const COMPACT_HISTORY_LIMIT=3
# UTF-8 bytes of historical text, not an estimate of tokenizer output.
# The newest exchange is retained even when it alone exceeds this budget.
const HISTORY_BYTES=1400
const COMPACT_HISTORY_BYTES=700
signal exchange_finished(response: Array)
var port=11434
var response_timeout=20.0
var low_memory=false
var last_error=""
var metrics={}
var waiting=false

func _ready():
	use_threads=true
	# Never forward private conversation context to a redirected endpoint.
	max_redirects=0
	request_completed.connect(_on_response)

func _on_response(result: int, code: int, headers: PackedStringArray, body: PackedByteArray):
	if not waiting:return
	waiting=false
	exchange_finished.emit([result,code,headers,body])

func abort():
	if not waiting:return
	waiting=false
	cancel_request()
	exchange_finished.emit([-1,0,PackedStringArray(),PackedByteArray()])

func _exchange(path: String, payload: Dictionary, seconds: float, method: HTTPClient.Method=HTTPClient.METHOD_POST) -> Dictionary:
	last_error="";metrics={}
	if waiting:last_error="Hay una petición local en curso.";return {}
	timeout=seconds;body_size_limit=262144
	var error=request("http://127.0.0.1:%d%s" % [port,path],["Content-Type: application/json"],method,JSON.stringify(payload) if method==HTTPClient.METHOD_POST else "")
	if error!=OK:last_error="No se pudo iniciar la conexión con Ollama.";return {}
	waiting=true
	var response=await exchange_finished
	var result=int(response[0]);var code=int(response[1])
	if result==-1:last_error="Petición cancelada.";return {}
	if result==HTTPRequest.RESULT_TIMEOUT:last_error="Ollama superó el límite de %d s. Prueba un modelo más pequeño o prepáralo en Ajustes." % int(seconds);return {}
	if result!=HTTPRequest.RESULT_SUCCESS:last_error="No se pudo conectar con Ollama (error %d)." % result;return {}
	if code!=200:last_error="Ollama devolvió HTTP %d. Comprueba el modelo seleccionado." % code;return {}
	var parser=JSON.new()
	if parser.parse(response[3].get_string_from_utf8())!=OK or not parser.data is Dictionary:last_error="Ollama devolvió datos no válidos.";return {}
	return parser.data

static func build_payload(model: String,system: String,history: Array,format_value={},compact: bool=false) -> Dictionary:
	var messages=[{"role":"system","content":system}]
	var limit=COMPACT_HISTORY_LIMIT if compact else HISTORY_LIMIT
	# A truncated dialogue must start with a user turn, not an orphaned
	# assistant reply. Keep the newest user message without altering the save.
	var start=maxi(0,history.size()-limit)
	while start<history.size() and history[start].who=="npc":start+=1
	for i in range(start,history.size()):
		var row=history[i]
		var content=str(row.text).left(300)
		if row.who=="npc" and not str(row.get("outcome","")).is_empty():content+="\n[Game outcome: "+str(row.outcome).left(160)+"]"
		messages.append({"role":"user" if row.who=="player" else "assistant","content":content})
	trim_history(messages,COMPACT_HISTORY_BYTES if compact else HISTORY_BYTES)
	var body={"model":model.strip_edges().left(100),"messages":messages,"stream":false,"keep_alive":COMPACT_KEEP_ALIVE if compact else KEEP_ALIVE,"options":{"num_predict":REPLY_TOKENS,"num_ctx":CONTEXT_TOKENS}}
	if model.strip_edges().to_lower().begins_with("qwen3"):body.think=false
	if not format_value.is_empty():body.format=format_value
	return body

static func trim_history(messages: Array,budget: int):
	# A maximum of six messages enter this function. Count each UTF-8
	# payload once and drop only whole oldest exchanges.
	var sizes=PackedInt32Array()
	var total=0
	for i in range(1,messages.size()):
		var length=str(messages[i].content).to_utf8_buffer().size()
		sizes.append(length);total+=length
	var start=1
	while total>budget and start<messages.size():
		var next_user=start+1
		while next_user<messages.size() and messages[next_user].role!="user":next_user+=1
		if next_user>=messages.size():break
		for i in range(start,next_user):total-=sizes[i-1]
		start=next_user
	if start>1:
		var retained=messages.slice(start)
		messages.resize(1);messages.append_array(retained)

func _content(model: String,system: String,history: Array,format_value={}) -> String:
	last_error="";metrics={}
	if model.strip_edges().is_empty():last_error="Selecciona un modelo en Ajustes.";return ""
	var started=Time.get_ticks_usec()
	var value=await _exchange("/api/chat",build_payload(model,system,history,format_value,low_memory),response_timeout)
	metrics["wall_duration"]=float(Time.get_ticks_usec()-started)*1000.0
	if value.is_empty():return ""
	for key in ["total_duration","load_duration","prompt_eval_duration","prompt_eval_count","eval_duration","eval_count"]:
		var number=value.get(key,0)
		metrics[key]=float(number) if number is float or number is int else 0.0
	if not value.get("message") is Dictionary or not value.message.get("content") is String:last_error="El modelo no devolvió texto.";return ""
	# Some older local servers omit done; an explicit false is never complete.
	if value.has("done") and value.done!=true:last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo.";return ""
	if value.get("done_reason","")=="length":last_error="La respuesta del modelo alcanzó el límite de longitud.";return ""
	return value.message.content.strip_edges().left(8000)

func models() -> Array:
	var data=await _exchange("/api/tags",{},3.0,HTTPClient.METHOD_GET)
	var result=[]
	if data.get("models") is Array:
		for model in data.models.slice(0,30):
			if model is Dictionary and model.get("name") is String and model.name.length()<=100:result.append(model.name)
	return result

func timing_text() -> String:
	var elapsed=float(metrics.get("total_duration",0))/1e9
	var loading=float(metrics.get("load_duration",0))/1e9
	var generation=float(metrics.get("eval_duration",0))/1e9
	var rate=float(metrics.get("eval_count",0))/generation if generation>0 else 0.0
	var wall=float(metrics.get("wall_duration",0))/1e9
	var prompt=float(metrics.get("prompt_eval_duration",0))/1e9
	return "Espera %.1f s · Motor %.1f s · Carga %.1f s · Contexto %.1f s · %.1f tokens/s" % [wall,elapsed,loading,prompt,rate]

static func decode(content: String) -> Dictionary:
	var parser=JSON.new()
	if parser.parse(content)!=OK:return {}
	var value=parser.data
	if not value is Dictionary or value.size()!=3 or not value.get("reply") is String or value.reply.strip_edges().is_empty() or value.reply.length()>800:return {}
	if value.get("intent","") not in ["neutral","insult","apology","praise"] or not value.get("action") is Dictionary:return {}
	var action=value.action
	if action.size()!=2 or action.get("type","") not in ACTIONS or not action.get("job") is String:return {}
	if (action.type=="work" and not JOBS.has(action.job)) or (action.type!="work" and not action.job.is_empty()):return {}
	return value

func converse(model: String,context: Dictionary,history: Array) -> Dictionary:
	var instructions="You are a Terranti villager. Reply in "+("English" if Language.locale=="en" else "Spanish")+", in character, in 1–2 brief sentences (max 30 words). Discuss any topic naturally. Use the facts. Infer intent; greetings and questions use neutral. Propose one action only if requested. Use follow for a short walk, join_party or leave_party for expeditions, ask_favor when asked what help you need. Never claim an action happened; game outcomes in history are authoritative. Use none if just chatting. Job only for work: food, wood, stone, hunt, fish, build, research; otherwise empty. Do not invent facts. Facts: "+JSON.stringify(context)
	var raw=await _content(model,instructions,history,SCHEMA)
	var decoded=decode(raw)
	if decoded.is_empty() and last_error.is_empty():last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo."
	return decoded

func converse_foreign(model: String,context: Dictionary,history: Array) -> String:
	var instructions="You are a resident of a foreign settlement in Terranti. Reply in "+("English" if Language.locale=="en" else "Spanish")+", in character, at most 30 words. Discuss topics naturally using the facts. Your occupation is background, not an executable order. A parent marked parent_present=false is no longer in the census; do not assume why. Do not promise trades, resources, travel, violence, treaties or other game actions. You cannot execute actions. Facts: "+JSON.stringify(context)
	var schema={"type":"object","additionalProperties":false,"required":["reply"],"properties":{"reply":{"type":"string"}}}
	var raw=await _content(model,instructions,history,schema)
	var parser=JSON.new()
	var value=parser.data if not raw.is_empty() and parser.parse(raw)==OK else null
	if value is Dictionary and value.size()==1 and value.get("reply") is String and not value.reply.strip_edges().is_empty() and value.reply.length()<=300:return value.reply.strip_edges()
	if last_error.is_empty():last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo."
	return ""

func prepare(model: String) -> bool:
	# One real, structured test loads the same context size used by gameplay.
	# It never receives player data and does not apply game actions.
	var previous_timeout=response_timeout
	response_timeout=60.0
	var answer=await converse(model,{"name":"Iris","job":"Recolector","actions":ACTIONS,"action_jobs":JOBS},[{"who":"player","text":"Hello" if Language.locale=="en" else "Hola"}])
	response_timeout=previous_timeout
	return not answer.is_empty()
