extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Narrator=preload("res://scripts/local_narrator.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,20261125);return sim
func copy(value):return JSON.parse_string(JSON.stringify(value))
func response(kind: String) -> Dictionary:
	return {"reply":"Podemos hablar de eso.","intent":"neutral","action":{"type":kind,"job":""}}
func run():
	var sim=fresh();var npc=sim.s.agents[4];var id=int(npc.id);var key=str(id)
	npc.x=sim.player().x;npc.y=sim.player().y
	var context=sim.Dialogue.context(sim,id)
	check(context.has_all(["personality","goal","partner","children_count","in_travel_party","favor"]),"Model facts include actual personality, family, goals and current commitments")
	var answer=sim.Dialogue.apply_model(sim,id,"Ven de viaje",response("join_party"))
	check(sim.s.districts.party.has(key) and answer.action.begins_with("Se une"),"Language can request a real expedition companion")
	answer=sim.Dialogue.apply_model(sim,id,"Ven de viaje",response("join_party"))
	check(sim.s.districts.party.size()==1 and answer.action.begins_with("Ya forma"),"Repeated invitation does not toggle membership")
	check(sim.Dialogue.options(sim,npc)[0].task=="Acompañar","Party follows independently of temporary dialogue orders")
	var loaded=Sim.new();check(loaded.restore(copy(sim.s)),"Saved party and outcomes restore")
	check(loaded.s.dialogue.threads[key].back().outcome==answer.action,"The actual outcome is preserved after reload")
	var payload=Narrator.build_payload("qwen3:1.7b","facts",sim.s.dialogue.threads[key],Narrator.SCHEMA)
	check("Game outcome:" in payload.messages.back().content and answer.action in payload.messages.back().content,"Later model prompts include the authoritative game outcome")
	npc.x=63;npc.y=22.5;sim.player().x=63.5;sim.player().y=22.5
	check(sim.Districts.cross(sim,Vector2i(1,0)).begins_with("Llegas"),"Group crosses into a comarca")
	sim.player().x=0.5;sim.player().y=22.5;sim.Districts.cross(sim,Vector2i(-1,0))
	check(not sim.Districts.outside(sim) and sim.s.districts.party.has(key) and sim.Dialogue.options(sim,npc)[0].task=="Acompañar","Returning home retains membership and following")
	sim.Dialogue.apply_model(sim,id,"Deja el grupo",response("leave_party"))
	sim.Dialogue.apply_model(sim,id,"Deja el grupo",response("leave_party"))
	check(sim.s.districts.party.is_empty() and sim.Dialogue.options(sim,npc).is_empty(),"Leaving is explicit and idempotent")
	npc.x=sim.player().x;npc.y=sim.player().y;npc.hunger=60
	var stock=sim.s.resources.food
	answer=sim.Dialogue.apply_model(sim,id,"¿Necesitas ayuda?",response("ask_favor"))
	check(sim.s.requests.has(key) and sim.s.resources.food==stock,"An offered favor is a real pending request, not an automatic transfer")
	sim.Dialogue.apply_model(sim,id,"¿Necesitas ayuda?",response("ask_favor"))
	check(sim.s.requests.size()==1,"Repeated requests do not create duplicate favors")
	var amount=sim.s.requests[key].amount;sim.fulfill_request(id)
	check(not sim.s.requests.has(key) and sim.s.resources.food==stock-amount,"Explicit fulfillment consumes resources once")
	npc.age=10;answer=sim.Dialogue.apply_model(sim,id,"Ven de viaje",response("join_party"))
	check(sim.s.districts.party.is_empty() and not answer.action.is_empty(),"An invalid invitation is refused and recorded")
	var corrupt=copy(sim.s);corrupt.dialogue.threads[key].back().outcome=42
	check(not sim.validate(corrupt),"Malformed outcome metadata is rejected")
	sim=fresh();npc=sim.s.agents[4];id=int(npc.id);sim.Caravan.invite(sim,id)
	var heir=sim.living_children(int(sim.s.player))[0];heir.age=18;sim.abdicate()
	check(sim.s.districts.party.is_empty() and sim.validate(copy(sim.s)),"Succession at home releases the old leader's travel party")
	print("TERRANTI_ALPHA19_DONE checks=%d failures=%d" % [checks,failures]);quit(1 if failures else 0)
