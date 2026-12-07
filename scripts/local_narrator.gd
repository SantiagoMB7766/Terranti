extends HTTPRequest
const Language=preload("res://scripts/language.gd")
const Checks=preload("res://scripts/state_checks.gd")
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
var stream_client: HTTPClient
var stream_cancelled=false
const STREAM_POLL_SECONDS=0.02
const STREAM_MAX_BYTES=262144
const STREAM_MAX_CONTENT=8000
# Keep only the last failing optional model in memory, never in the save.
static var failed_model=""
static var failure_count=0
static var retry_after=0

static func cooldown_remaining(model: String,now_ms: int=-1) -> int:
	if model.strip_edges().left(100)!=failed_model:return 0
	var now=Time.get_ticks_msec() if now_ms<0 else now_ms
	return maxi(0,retry_after-now)

static func note_result(model: String,success: bool,reason: String="",now_ms: int=-1):
	model=model.strip_edges().left(100)
	if model.is_empty() or reason=="Petición cancelada.":return
	if success:
		if model==failed_model:failed_model="";failure_count=0;retry_after=0
		return
	if failed_model!=model:failed_model=model;failure_count=0
	failure_count=mini(3,failure_count+1)
	var now=Time.get_ticks_msec() if now_ms<0 else now_ms
	retry_after=now+30000*(1<<(failure_count-1))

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
	if stream_client!=null:
		stream_cancelled=true
		stream_client.close()
		return
	waiting=false
	cancel_request()
	exchange_finished.emit([-1,0,PackedStringArray(),PackedByteArray()])

func _exchange(path: String, payload: Dictionary, seconds: float, method: HTTPClient.Method=HTTPClient.METHOD_POST) -> Dictionary:
	# Reentrant callers must not overwrite the active exchange diagnostics.
	if waiting:return {}
	last_error="";metrics={}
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

# HTTPClient is polled only during active generation, on a short timer.
# The connection is loopback-only and no redirect is ever followed.
func _stream_exchange(payload: Dictionary,seconds: float,started: int) -> Dictionary:
	if waiting:return {}
	waiting=true;stream_cancelled=false
	stream_client=HTTPClient.new()
	stream_client.blocking_mode_enabled=false
	stream_client.read_chunk_size=8192
	var result=await _read_stream(payload,seconds,started)
	stream_client.close();stream_client=null;waiting=false
	return result

func _read_stream(payload: Dictionary,seconds: float,started: int) -> Dictionary:
	var client=stream_client
	if client.connect_to_host("127.0.0.1",port)!=OK:
		last_error="No se pudo iniciar la conexión con Ollama.";return {}
	var deadline=started+int(seconds*1000000.0)
	var sent=false;var headers_read=false;var received=0
	var pending=PackedByteArray()
	var scanned=0
	var content=""
	var parser=JSON.new()
	while not stream_cancelled and Time.get_ticks_usec()<deadline:
		var error=client.poll()
		var status=client.get_status()
		if error!=OK:
			last_error="No se pudo conectar con Ollama (error %d)." % error;return {}
		if not sent and status==HTTPClient.STATUS_CONNECTED:
			if client.request(HTTPClient.METHOD_POST,"/api/chat",["Content-Type: application/json","Accept: application/x-ndjson","Connection: close"],JSON.stringify(payload))!=OK:
				last_error="No se pudo iniciar la conexión con Ollama.";return {}
			sent=true
		elif sent:
			if not headers_read and client.has_response():
				var code=client.get_response_code()
				if code!=200:
					last_error="Ollama devolvió HTTP %d. Comprueba el modelo seleccionado." % code;return {}
				headers_read=true
			if headers_read and status==HTTPClient.STATUS_BODY:
				var chunk=client.read_response_body_chunk()
				received+=chunk.size()
				if received>STREAM_MAX_BYTES:
					last_error="Ollama devolvió datos no válidos.";return {}
				# Scan only newly received bytes (or bytes after a consumed line).
				# Compact the buffer once per chunk, rather than once per record.
				pending.append_array(chunk)
				var consumed=0
				var newline=pending.find(10,scanned) if scanned<pending.size() else -1
				while newline>=0:
					var line=pending.slice(consumed,newline).get_string_from_utf8().strip_edges()
					consumed=newline+1
					if not line.is_empty():
						if parser.parse(line)!=OK or not parser.data is Dictionary:
							last_error="Ollama devolvió datos no válidos.";return {}
						var row=parser.data
						if row.has("error") or not row.get("done") is bool or not row.get("message") is Dictionary or not row.message.get("content") is String:
							last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo.";return {}
						var part=str(row.message.content)
						if not part.is_empty():
							if not metrics.has("first_content_duration"):
								metrics["first_content_duration"]=float(Time.get_ticks_usec()-started)*1000.0
							content+=part
							if content.length()>STREAM_MAX_CONTENT:
								last_error="La respuesta del modelo alcanzó el límite de longitud.";return {}
						if row.done:
							row.message.content=content
							return row
					newline=pending.find(10,consumed) if consumed<pending.size() else -1
				if consumed>0:pending=pending.slice(consumed)
				scanned=pending.size()
			elif headers_read and status in [HTTPClient.STATUS_CONNECTED,HTTPClient.STATUS_DISCONNECTED]:
				last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo.";return {}
		if status in [HTTPClient.STATUS_CANT_RESOLVE,HTTPClient.STATUS_CANT_CONNECT,HTTPClient.STATUS_CONNECTION_ERROR,HTTPClient.STATUS_TLS_HANDSHAKE_ERROR,HTTPClient.STATUS_DISCONNECTED]:
			last_error="No se pudo conectar con Ollama (error %d)." % status;return {}
		await get_tree().create_timer(STREAM_POLL_SECONDS,true,false,true).timeout
	last_error="Petición cancelada." if stream_cancelled else "Ollama superó el límite de %d s. Prueba un modelo más pequeño o prepáralo en Ajustes." % int(seconds)
	return {}

func generation_status(elapsed: int) -> String:
	if metrics.has("first_content_duration"):return "Recibiendo respuesta del modelo… %d s" % elapsed
	return "Esperando al modelo local… %d s" % elapsed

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

func _content(model: String,system: String,history: Array,format_value={},progressive: bool=false) -> String:
	if waiting:return ""
	last_error="";metrics={}
	if model.strip_edges().is_empty():last_error="Selecciona un modelo en Ajustes.";return ""
	var started=Time.get_ticks_usec()
	var payload=build_payload(model,system,history,format_value,low_memory)
	payload.stream=progressive
	var value={}
	if progressive:value=await _stream_exchange(payload,response_timeout,started)
	else:value=await _exchange("/api/chat",payload,response_timeout)
	metrics["wall_duration"]=float(Time.get_ticks_usec()-started)*1000.0
	if value.is_empty():return ""
	for key in ["total_duration","load_duration","prompt_eval_duration","prompt_eval_count","eval_duration","eval_count"]:
		var number=value.get(key,0)
		metrics[key]=float(number) if Checks.number(number) and number>=0 else 0.0
	if not value.get("message") is Dictionary or not value.message.get("content") is String:last_error="El modelo no devolvió texto.";return ""
	# Some older local servers omit done; an explicit false is never complete.
	if value.has("done") and value.done!=true:last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo.";return ""
	if value.get("done_reason","")=="length" or value.message.content.length()>STREAM_MAX_CONTENT:last_error="La respuesta del modelo alcanzó el límite de longitud.";return ""
	return value.message.content.strip_edges()

func models() -> Array:
	if waiting:return []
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
	var result="Espera %.1f s · Motor %.1f s · Carga %.1f s · Contexto %.1f s · %.1f tokens/s" % [wall,elapsed,loading,prompt,rate]
	if metrics.has("first_content_duration"):
		result+=" · Primer fragmento %.1f s" % (float(metrics.first_content_duration)/1e9)
	return result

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
	if waiting:return {}
	var instructions="You are a Terranti villager. Reply in "+("English" if Language.locale=="en" else "Spanish")+", in character, in 1–2 brief sentences (max 30 words). Discuss any topic naturally. Use the facts. Infer intent; greetings and questions use neutral. Propose one action only if requested. Use follow for a short walk, join_party or leave_party for expeditions, ask_favor when asked what help you need. Never claim an action happened; game outcomes in history are authoritative. Use none if just chatting. Job only for work: food, wood, stone, hunt, fish, build, research; otherwise empty. Do not invent facts. Facts: "+JSON.stringify(context)
	var raw=await _content(model,instructions,history,SCHEMA,true)
	var decoded=decode(raw)
	if decoded.is_empty() and last_error.is_empty():last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo."
	return decoded

func converse_foreign(model: String,context: Dictionary,history: Array) -> String:
	if waiting:return ""
	var instructions="You are a resident of a foreign settlement in Terranti. Reply in "+("English" if Language.locale=="en" else "Spanish")+", in character, at most 30 words. Discuss topics naturally using the facts. Your occupation is background, not an executable order. A recorded parent with parent_present=false or second_parent_present=false is no longer in the census; do not assume why. An empty parent name means unknown. Do not promise trades, resources, travel, violence, treaties or other game actions. You cannot execute actions. Facts: "+JSON.stringify(context)
	var schema={"type":"object","additionalProperties":false,"required":["reply"],"properties":{"reply":{"type":"string"}}}
	var raw=await _content(model,instructions,history,schema,true)
	var parser=JSON.new()
	var value=parser.data if not raw.is_empty() and parser.parse(raw)==OK else null
	if value is Dictionary and value.size()==1 and value.get("reply") is String and not value.reply.strip_edges().is_empty() and value.reply.length()<=300:return value.reply.strip_edges()
	if last_error.is_empty():last_error="El modelo no devolvió una respuesta válida. Prueba otro modelo."
	return ""

func prepare(model: String) -> bool:
	if waiting:return false
	# One real, structured test loads the same context size used by gameplay.
	# It never receives player data and does not apply game actions.
	var previous_timeout=response_timeout
	response_timeout=60.0
	var answer=await converse(model,{"name":"Iris","job":"Recolector","actions":ACTIONS,"action_jobs":JOBS},[{"who":"player","text":"Hello" if Language.locale=="en" else "Hola"}])
	response_timeout=previous_timeout
	return not answer.is_empty()
