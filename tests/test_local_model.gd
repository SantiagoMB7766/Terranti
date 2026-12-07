extends SceneTree
const Narrator=preload("res://scripts/local_narrator.gd")
var checks=0
var failures=0
var port=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
 checks+=1
 if value:print("PASS: "+label)
 else:failures+=1;printerr("FAIL: "+label)
func run():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--mock-port="):port=int(arg.trim_prefix("--mock-port="))
 if port==0:print("SKIP: Run tests/verify_local_model.py for the localhost protocol test");quit();return
 var request=Narrator.new();root.add_child(request);request.port=port
 var history=[]
 for i in range(30):history.append({"who":"player" if i%2==0 else "npc","text":"Hola "+str(i)})
 var result=await request._content("good","Iris es recolectora y no ha entregado recursos.",history)
 check(result=="Estoy preparando mi jornada, Aren.","A local model response is decoded")
 result=await request._content("","context",history)
 check(result.is_empty(),"An empty model skips the HTTP request")
 result=await request._content("broken","context",history)
 check(result.is_empty(),"Malformed local JSON returns control to basic dialogue")
 result=await request._content("wrong_type","context",history)
 check(result.is_empty(),"An invalid message shape is rejected")
 result=await request._content("failure","context",history)
 check(result.is_empty(),"An unavailable model returns a safe empty response")
 result=await request._content("oversize","context",history)
 check(result.is_empty(),"Model output has a bounded body size")
 result=await request._content("redirect","private context",history)
 check(result.is_empty(),"Redirected requests are rejected without forwarding context")
 var models=await request.models()
 check(models==["local-test"],"Installed local models can be discovered")
 var action=await request.converse("structured",{"name":"Iris","job":"Recolector"},history)
 check(action.get("action",{}).get("type")=="follow","Structured language output proposes a validated game action")
 check(request.metrics.has("first_content_duration") and request.metrics.first_content_duration>0 and request.metrics.wall_duration>=request.metrics.first_content_duration,"Streaming measures first content separately from full response")
 check(action.get("reply")=="Puedo caminar contigo, sí.","Fragmented UTF-8 reply is assembled before JSON validation")
 action=await request.converse("many_records",{},history)
 check(action.get("reply")=="Puedo caminar contigo, sí.","Many small records and a long fragmented metadata line assemble correctly")
 check(request.metrics.get("eval_count",-1)==0 and request.metrics.get("eval_duration",-1)==0 and request.metrics.get("load_duration",-1)==0,"Invalid or negative diagnostics are sanitized")
 result=await request._content("long_content","context",history)
 check(result.is_empty() and not request.last_error.is_empty(),"Oversized nonstreaming content is rejected instead of truncated")
 var probe={"ran":false,"unchanged":false}
 create_timer(0.05).timeout.connect(func():
  probe.ran=true
  var old_metrics=request.metrics.duplicate(true);var old_error=request.last_error
  var old_timeout=request.response_timeout
  var busy=request.waiting
  var nested=await request.converse("structured",{},history)
  var names=await request.models()
  var foreign_reply=await request.converse_foreign("foreign",{},history)
  var preparation=await request.prepare("structured")
  probe.unchanged=busy and nested.is_empty() and names.is_empty() and foreign_reply.is_empty() and not preparation and request.metrics==old_metrics and request.last_error==old_error and request.response_timeout==old_timeout and request.waiting)
 action=await request.converse("chunked",{},history)
 check(action.get("reply")=="Puedo caminar contigo, sí." and action.get("action",{}).get("type")=="follow","HTTP/1.1 chunked transfer assembles the validated response")
 check(probe.ran and probe.unchanged and not request.waiting,"Concurrent calls cannot overwrite active exchange state")
 action=await request.converse("good",{},history)
 check(action.is_empty(),"Plain prose cannot masquerade as a valid game action")
 action=await request.converse("unfinished",{},history)
 check(action.is_empty(),"A syntactically valid but unfinished reply cannot propose an action")
 action=await request.converse("stream_redirect",{},history)
 check(action.is_empty() and "HTTP 307" in request.last_error,"Streaming rejects redirects")
 action=await request.converse("stream_invalid",{},history)
 check(action.is_empty(),"Invalid NDJSON cannot produce a game action")
 create_timer(0.05).timeout.connect(request.abort)
 action=await request.converse("timeout",{},history)
 check(action.is_empty() and request.last_error=="Petición cancelada." and not request.waiting,"Streaming cancellation releases connection")
 var foreign=await request.converse_foreign("foreign",{"name":"Iris"},history)
 check(foreign=="Hola, viajero.","Foreign conversation assembles structured streaming reply")
 var payload=Narrator.build_payload("qwen3:1.7b","context",history,Narrator.SCHEMA)
 check(payload.messages.size()==7 and payload.messages.back().content=="Hola 29","Recent history is bounded and retains the latest message")
 check(payload.think==false and payload.keep_alive=="10m" and payload.options.num_ctx==2048 and payload.options.num_predict==144,"A Qwen3 chat uses the faster local settings")
 var prepared=await request.prepare("qwen3:1.7b")
 check(prepared and request.metrics.get("eval_count",0)==50 and request.response_timeout==20.0,"Preparation uses real structured generation, reports timing and restores normal timeout")
 check(request.metrics.get("wall_duration",0)>0 and request.metrics.get("prompt_eval_count",0)==20,"Timing distinguishes wall time and prompt tokens")
 var original=history.duplicate(true)
 var ongoing=history.duplicate(true);ongoing.append({"who":"player","text":"Hola 30"})
 var compact=Narrator.build_payload("qwen3:1.7b","context",ongoing,Narrator.SCHEMA,true)
 check(compact.messages.size()==4 and compact.messages.back().content=="Hola 30" and compact.keep_alive=="1m","Memory-saving profile limits recent history and model retention")
 var standard=Narrator.build_payload("qwen3:1.7b","context",ongoing,Narrator.SCHEMA)
 check(standard.messages.size()==6 and standard.messages[1].role=="user" and standard.messages.back().content=="Hola 30","Normal conversation retains complete exchanges before latest message")
 var completed=Narrator.build_payload("qwen3:1.7b","context",history,Narrator.SCHEMA,true)
 check(completed.messages.size()==3 and completed.messages[1].role=="user","Truncated completed exchanges do not begin with assistant text")
 check(compact.options==payload.options and compact.format==payload.format and history==original,"Memory profile preserves schema, context and stored history")
 var long_history=[]
 for i in range(6):
  long_history.append({"who":"player" if i%2==0 else "npc","text":"á".repeat(300),"outcome":"ó".repeat(160)})
 long_history.append({"who":"player","text":"Última pregunta"})
 var long_copy=long_history.duplicate(true)
 var bounded=Narrator.build_payload("structured","context",long_history,Narrator.SCHEMA)
 var history_bytes=0
 for row in bounded.messages.slice(1):history_bytes+=row.content.to_utf8_buffer().size()
 check(history_bytes<=Narrator.HISTORY_BYTES and bounded.messages[1].role=="user" and bounded.messages.back().content=="Última pregunta","Long multilingual history drops whole old exchanges under the byte budget")
 check(long_history==long_copy and bounded.messages[0].content=="context","Budget preserves saved history and system facts")
 var newest=[{"who":"player","text":"界".repeat(300)}]
 var retained=Narrator.build_payload("structured","context",newest,Narrator.SCHEMA,true)
 check(retained.messages.size()==2 and retained.messages[1].content==newest[0].text,"Newest question is never lost even above compact budget")
 request.low_memory=true
 action=await request.converse("structured",{"name":"Iris"},ongoing)
 check(action.get("action",{}).get("type")=="follow","Compact profile works with structured dialogue")
 request.low_memory=false
 create_timer(0.05).timeout.connect(request.abort)
 result=await request._content("timeout","context",history)
 check(result.is_empty() and request.last_error=="Petición cancelada." and not request.waiting,"Cancelling a pending request resolves the coroutine without a reply")
 result=await request._content("good","context",history)
 check(result=="Estoy preparando mi jornada, Aren.","A cancelled request does not prevent the next conversation")
 request.response_timeout=0.1
 result=await request._content("timeout","context",history)
 check(result.is_empty() and "límite" in request.last_error,"A slow local service times out with a useful diagnostic")
 Narrator.note_result("slow",false,"timeout",1000)
 check(Narrator.cooldown_remaining("slow",1000)==30000 and Narrator.cooldown_remaining("other",1000)==0,"Failed model enters bounded cooldown without blocking another model")
 Narrator.note_result("slow",false,"Petición cancelada.",2000)
 check(Narrator.cooldown_remaining("slow",2000)==29000,"Manual cancellation does not extend cooldown")
 check(Narrator.cooldown_remaining("slow",31000)==0,"Cooldown expires using monotonic time")
 Narrator.note_result("slow",false,"timeout",31000)
 check(Narrator.cooldown_remaining("slow",31000)==60000,"Repeated failure backs off for longer")
 Narrator.note_result("slow",false,"timeout",91000)
 Narrator.note_result("slow",false,"timeout",211000)
 check(Narrator.cooldown_remaining("slow",211000)==120000,"Cooldown is capped at two minutes")
 Narrator.note_result("slow",true,"",211001)
 check(Narrator.cooldown_remaining("slow",211001)==0,"Successful explicit preparation resets cooldown")
 print("TERRANTI_LOCAL_MODEL_DONE checks=%d failures=%d" % [checks,failures]);quit(0 if failures==0 else 1)
