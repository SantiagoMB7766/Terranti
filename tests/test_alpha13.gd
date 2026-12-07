extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Planet=preload("res://scripts/planet.gd")
const Dialogue=preload("res://scripts/social_dialogue.gd")
const Language=preload("res://scripts/language.gd")
const ForeignDialogue=preload("res://scripts/foreign_dialogue.gd")
const Fauna=preload("res://scripts/fauna.gd")
const Manual=preload("res://scripts/manual_work.gd")
const Art=preload("res://scripts/building_art.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
 checks+=1
 if value:print("PASS: "+label)
 else:failures+=1;printerr("FAIL: "+label)
func fresh(seed: int=59173):
 var sim=Sim.new();sim.create("Clan del Roble","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,seed);return sim
func json_copy(value):return JSON.parse_string(JSON.stringify(value))
func run():
 check(Dialogue.intent("¿En qué época estamos?")=="history" and Dialogue.intent("What era are we in?")=="history","Historical questions recognized in Spanish and English")
 var history_world=fresh();history_world.s.era=2;history_world.s.families[1].era=4
 var local_resident=0;var rival_resident=0
 for resident in history_world.s.agents:
  if resident.id!=history_world.s.player and resident.house==1:local_resident=int(resident.id)
  if resident.house==2:rival_resident=int(resident.id)
 var local_history=history_world.chat(local_resident,"¿En qué época estamos?")
 var rival_history=history_world.chat(rival_resident,"What era are we in?")
 check(local_history.text=="Nuestro clan vive en la etapa: "+history_world.Civ.ERAS[2]+".","Local historical reply reads the resident clan era")
 check(rival_history.text=="Nuestro clan vive en la etapa: "+history_world.Civ.ERAS[4]+".","Rival resident describes their own era rather than the player's")
 Language.use("en")
 check(Language.text(local_history.text)=="Our clan lives in the Neolithic.","Historical reply translates its actual era")
 Language.use("es")

 var foreign_info={"age":34,"family":{"parent":"Aran","second_parent":"Mira","partner":"Lina","children":["Nara"],"siblings":["Taro"]}}
 check(ForeignDialogue.context_reply(foreign_info,"age",false,"Neolítico")=="Tengo 34 años." and ForeignDialogue.context_reply(foreign_info,"age",true,"Neolithic")=="I am 34 years old.","Foreign replies use the recorded age in both languages")
 check(ForeignDialogue.context_reply(foreign_info,"history",true,"Neolithic")=="Our clan is in the Neolithic.","Foreign historical replies use the localized actual era")
 var family_reply=ForeignDialogue.context_reply(foreign_info,"family",false,"Neolítico")
 check("Aran, Mira" in family_reply and "Lina" in family_reply and "Nara" in family_reply and "Taro" in family_reply,"Foreign family replies include only recorded relations")
 foreign_info.family={"parent":"","second_parent":"","partner":"","children":[],"siblings":[]}
 check(ForeignDialogue.context_reply(foreign_info,"family",true,"Neolithic")=="I have no recorded family relationships here.","An empty census family does not invent relatives")
 check(ForeignDialogue.context_reply(foreign_info,"unknown",false,"Neolítico").is_empty(),"Unsupported topics still use the existing fallback")
 var sim=fresh();var age=float(sim.player().age)
 Clock.advance(sim,Clock.DAY_SECONDS*7)
 check(Clock.day(sim)==7,"The weekly calendar boundary advances exactly seven days")
 check(sim.s.month==0 and sim.player().age==age,"A week does not age the ruler by months or advance history")
 check(sim.s.planet.last_day==7,"Daily world ticks reach the same calendar day")
 var split=fresh()
 for i in range(360):Clock.advance(split,Clock.DAY_SECONDS*7/360.0)
 check(absf(sim.s.calendar.seconds-split.s.calendar.seconds)<0.0001 and Clock.day(split)==7,"Calendar speed is independent of frame partition")
 Clock.advance(sim,Clock.MONTH_SECONDS-Clock.DAY_SECONDS*7)
 check(sim.s.month==1 and absf(sim.s.calendar.seconds)<0.001,"A month wraps once and preserves the calendar remainder")
 check(absf(sim.player().age-age-1.0/12)<0.0001,"One month applies one demographic update")
 var boundary=fresh()
 Clock.advance(boundary,Clock.MONTH_SECONDS-0.000005)
 check(boundary.s.month==0 and Clock.day(boundary)==29 and boundary.s.planet.last_day==29,"A nearly completed month cannot skip its final daily tick")
 boundary.s.rng=str(boundary.rng.state)
 var loaded_boundary=Sim.new()
 check(loaded_boundary.restore(JSON.parse_string(JSON.stringify(boundary.s,"",true,true))),"A save just before the boundary restores")
 Clock.advance(boundary,0.000005);Clock.advance(loaded_boundary,0.000005)
 check(boundary.s.month==1 and Clock.day(boundary)==30 and boundary.s.planet.last_day==30,"Closing the month executes the final daily tick exactly once")
 # Compare the strategic state field by field, not Variant representation
 # or the local summary, which is synchronized with restored home agents.
 var equivalent=loaded_boundary.s.planet.last_day==boundary.s.planet.last_day and loaded_boundary.s.month==boundary.s.month
 for region_id in boundary.s.planet.regions:
  if region_id==boundary.s.planet.origin:continue
  var left=boundary.s.planet.regions[region_id];var right=loaded_boundary.s.planet.regions[region_id]
  if left.known!=right.known:equivalent=false
  for index in range(left.clans.size()):
   for field in left.clans[index]:
    var x=left.clans[index][field];var y=right.clans[index].get(field)
    if x is float:
     if not (y is float or y is int) or not is_equal_approx(float(x),float(y)):equivalent=false
    elif x!=y:equivalent=false
 check(equivalent,"Restored boundary preserves all foreign clan stocks, population, era and strategy")
 var before_invalid=boundary.s.duplicate(true)
 Clock.advance(boundary,INF);Clock.advance(boundary,NAN);Clock.advance(boundary,-1)
 check(boundary.s==before_invalid,"Nonfinite or negative elapsed time cannot mutate the calendar")
 sim=fresh();Clock.advance(sim,Clock.DAY_SECONDS*7)
 check(Clock.day(sim)==7,"The weekly interval remains consistent after resetting")
 var raw=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/alpha12_workshop.json"));var migrated=Sim.new()
 check(migrated.restore(raw),"A real alpha12 workshop save migrates")
 check(absf(migrated.s.calendar.seconds-Clock.MONTH_SECONDS/2)<0.001 and migrated.s.month==40,"Migration preserves fractional month without ageing")
 check(migrated.s.crafting.jobs==raw.crafting.jobs,"A reserved crafting job survives the new world and clock")
 check(migrated.s.agents.size()==raw.agents.size() and migrated.s.buildings.size()==raw.buildings.size(),"Migration preserves the settlement")
 var again=Sim.new();check(again.restore(json_copy(migrated.s)),"Migrated world restores after JSON serialization")
 check(Planet.countries().size()==177 and Planet.locate(-3.7,40.4)=="ESP","Geographic data identifies Madrid inside Spain")
 check(Planet.locate(31.2,29.9)=="EGY" and Planet.locate(151,-33)=="AUS","Geographic lookup reaches Africa and Oceania")
 check("PRT" in Planet.country("ESP").neighbors and "FRA" in Planet.country("ESP").neighbors,"Land borders connect Spain to Portugal and France")
 sim=fresh();var clan_count=0;var known=0
 for r in sim.s.planet.regions.values():
  clan_count+=r.clans.size()
  if r.known:known+=1
 check(clan_count==528 and known==1,"The world has 528 clans and only the origin is discovered")
 check(sim.s.planet.regions.ESP.clans[0].population==sim._population_of(1),"The initial atlas uses the actual local population")
 check(sim.s.planet==fresh().s.planet,"World generation is reproducible from the seed")
 check(sim.s.planet.regions.FRA.clans!=fresh(3179).s.planet.regions.FRA.clans,"A different seed changes foreign clans")
 check(not Planet.frontier(sim).is_empty() and not Planet.route_error(sim,"AUS").is_empty(),"Initial exploration respects the discovered frontier")
 var food=sim.s.resources.food;var price=Planet.mission_cost(sim,"PRT")
 var dispatch=Planet.dispatch(sim,"PRT")
 check(dispatch.begins_with("La expedición") and sim.s.planet.missions.size()==1,"A frontier expedition can be launched")
 check(sim.s.resources.food==food-price and price>=8,"An expedition prepays food including travel rations")
 var mission=sim.s.planet.missions[0];var traveler=sim.person(int(mission.people[0]));var pos=Vector2(traveler.x,traveler.y)
 var old_progress=sim.s.crafting.jobs.duplicate(true)
 for i in range(20):sim.advance_movement(0.1)
 check(Vector2(traveler.x,traveler.y)==pos and Planet.away(sim,int(traveler.id)),"An absent worker does not keep working or moving at home")
 var load=Sim.new();check(load.restore(json_copy(sim.s)) and Planet.away(load,int(traveler.id)),"An expedition and its participants persist")
 Planet.tick(load,float(load.s.planet.missions[0].remaining)+1)
 check(load.s.planet.regions.PRT.known and load.s.planet.missions.is_empty(),"Returning explorers uncover a territory and return their worker")
 check(not sim.s.planet.regions.PRT.known,"A separate loaded copy does not mutate the original world")
 var insufficient=fresh();insufficient.s.resources.food=0;var workers=insufficient.s.agents.duplicate(true)
 check(not Planet.dispatch(insufficient,"PRT").begins_with("La expedición parte") and insufficient.s.agents==workers and insufficient.s.planet.missions.is_empty(),"Insufficient supplies do not take a worker or create a mission")
 load.s.resources.food=100
 for c in load.s.planet.regions.PRT.clans:c.attitude=25
 var result=Planet.diplomacy(load,"PRT",0,"trade");food=load.s.resources.food
 check(result.begins_with("El acuerdo") and load.s.planet.regions.PRT.clans[0].status=="trade","A discovered clan accepts a paid trade agreement")
 Planet.diplomacy(load,"PRT",0,"trade")
 check(load.s.resources.food==food,"Repeating an existing agreement does not charge twice")
 var wood=load.s.resources.wood;Clock.advance(load,Clock.DAY_SECONDS)
 check(load.s.resources.wood>wood,"A trade agreement exchanges real resources on a day tick")
 var treaty=load.s.planet.regions.PRT.clans[0]
 check(Planet.trade_rate(treaty)==0.5,"Legacy trade agreements retain their original daily quota")
 var trade_before=load.s.duplicate(true)
 check(not Planet.set_trade_rate(load,"PRT",0,3).begins_with("Cuota comercial actualizada") and load.s==trade_before,"Unsupported trade rate leaves the world unchanged")
 check(Planet.set_trade_rate(load,"PRT",0,2).begins_with("Cuota comercial actualizada") and Planet.trade_rate(treaty)==2,"Ruler can configure a larger strategic trade quota")
 var trade_loaded=Sim.new()
 check(trade_loaded.restore(json_copy(load.s)) and Planet.trade_rate(trade_loaded.s.planet.regions.PRT.clans[0])==2,"Configured trade quota persists across JSON restore")
 var stock={"food":50.0,"wood":10.0}
 var market={"status":"trade","owner":"independent","population":20,"food":60.0,"wood":30.0,"trade_rate":2.0}
 check(Planet.daily_trade(stock,market,20.0)==2 and stock.food==48 and stock.wood==12 and market.food==62 and market.wood==28,"Strategic trade conserves both inventories at the selected volume")
 stock.food=21.0;var before_stock=stock.duplicate(true);var before_market=market.duplicate(true)
 check(Planet.daily_trade(stock,market,20.0)==0 and stock==before_stock and market==before_market,"Exchange protects the home food reserve without partial transfers")
 stock.food=50.0;market.wood=6.0;before_stock=stock.duplicate(true);before_market=market.duplicate(true)
 check(Planet.daily_trade(stock,market,20.0)==0 and stock==before_stock and market==before_market,"Exchange protects foreign timber reserves")
 market.wood=30.0;market.food=999.0;before_market=market.duplicate(true)
 check(Planet.daily_trade(stock,market,20.0)==0 and market==before_market,"Full foreign food storage blocks the transaction")
 market.food=60.0;market.trade_rate=0.0;before_stock=stock.duplicate(true);before_market=market.duplicate(true)
 check(Planet.daily_trade(stock,market,20.0)==0 and stock==before_stock and market==before_market,"Paused trade has no daily transfer")
 check(Planet.set_trade_rate(load,"PRT",0,0).begins_with("Cuota comercial actualizada") and Planet.trade_rate(treaty)==0,"Trade can be paused without breaking its agreement")
 var bad_trade=load.s.duplicate(true);bad_trade.planet.regions.PRT.clans[0].trade_rate=0.75
 check(not load.validate(bad_trade),"Save validation rejects unsupported trade quotas")
 Planet.set_trade_rate(load,"PRT",0,0.5)
 check(not treaty.has("trade_rate"),"Restoring default removes unnecessary save data")
 var remote=load.s.planet.regions.AUS.clans[0];var research=float(remote.knowledge);var remote_pop=int(remote.population)
 Clock.advance(load,Clock.DAY_SECONDS)
 check(remote.knowledge>research and not load.s.planet.regions.AUS.known,"Undiscovered clans develop without revealing themselves")
 var victim=load.s.planet.regions.PRT.clans[1];victim.population=8;victim.fort=0;victim.era=0
 for a in load.s.agents:
  if a.house==1 and a.age>=16 and a.id!=load.s.player:a.role="Guardián";a.skills[2]=20;a.equipment=2
 load.s.resources.food=300;load.s.resources.wood=200
 var before_campaign=load.s.duplicate(true);var before_random=load.rng.state
 var report=Planet.campaign_forecast(load,"PRT",1)
 check(report.error.is_empty() and report.people.size()==3 and report.cost==Planet.mission_cost(load,"PRT","campaign"),"Campaign forecast names the same three troops and actual cost")
 check(load.s==before_campaign and load.rng.state==before_random,"Inspecting a campaign changes no state or RNG")
 check(report.probability==1.0 and report.strength>report.defense,"Superior force has a certain victory in the unchanged continuous model")
 check(is_equal_approx(Planet.campaign_probability(100,102.5),0.5) and Planet.campaign_probability(100,125)==0 and is_equal_approx(Planet.campaign_probability(100,80),1.0) and Planet.campaign_probability(0,0)==0,"Uniform victory probability respects midpoint and endpoints")
 var valid_probability=true
 for power in [0.1,1.0,50.0,100.0]:
  var prior=1.0
  for ratio in range(151):
   var probability=Planet.campaign_probability(power,power*ratio/100.0)
   if probability<0 or probability>1 or probability>prior+0.00000001:valid_probability=false
   prior=probability
 check(valid_probability,"Victory probability remains bounded and monotonically decreasing with defence")
 var stale_message=Planet.dispatch(load,"PRT","campaign",1,report.people,report.cost+1)
 check(stale_message=="El plan de expedición ha cambiado. Revisa antes de confirmar." and load.s==before_campaign,"Stale confirmed cost does not charge or send troops")
 stale_message=Planet.dispatch(load,"PRT","campaign",1,report.people.slice(0,2),report.cost)
 check(stale_message=="El plan de expedición ha cambiado. Revisa antes de confirmar." and load.s==before_campaign,"Stale troop selection does not charge or send replacements")
 result=Planet.dispatch(load,"PRT","campaign",1,report.people,report.cost)
 check(result.begins_with("La expedición") and victim.status=="war" and load.s.planet.missions[0].people==report.people,"A foreign campaign deploys exactly the previewed soldiers and declares the conflict")
 Planet.tick(load,float(load.s.planet.missions[0].remaining)+1)
 check(victim.owner=="player","A stronger returning campaign can control a foreign territory")
 var money=float(load.s.resources.food);Planet.dispatch(load,"PRT","campaign",1)
 check(load.s.resources.food==money and load.s.planet.missions.is_empty(),"An owned territory cannot be attacked or charged again")
 check(Planet.diplomacy(load,"PRT",1,"fortify").begins_with("El acuerdo") and victim.fort==1,"A conquered territory can be fortified with supplies")
 sim=fresh();var citizen=sim.s.agents[4];var id=int(citizen.id)
 check(sim.chat(id,"¿En qué trabajas?").intent=="work","Written questions use the selected resident's actual job")
 check(sim.chat(id,"Háblame de tu familia").intent=="family","Family questions read the actual family")
 var answer=sim.chat(id,"Que tengas buen día")
 check(answer.intent=="unknown" and "¿Qué tienes en mente?" in answer.text,"Basic dialogue invites clarification without claiming general understanding")
 check(Dialogue.intent("inutilidad")=="unknown" and Dialogue.intent("¡Eres un inútil!")=="insult","Insult recognition respects whole words and accents")
 var offline=fresh();var npc=offline.s.agents[4];npc.age=25;npc.health=100
 var npc_id=int(npc.id);offline._change_relationship(npc_id,40)
 var quick=offline.chat(npc_id,"Sígueme, por favor")
 check(quick.intent=="request" and offline.s.dialogue.orders.get(str(npc_id),{}).get("kind")=="follow" and not quick.action.is_empty(),"Native chat executes an explicit validated follow request")
 var orders=offline.s.dialogue.orders.duplicate(true)
 offline.chat(npc_id,"No me sigas")
 check(offline.s.dialogue.orders==orders and Dialogue.requested_action("No me sigas").type=="none","Negated text does not execute a command")
 check(Dialogue.requested_action("Follow me and go rest").type=="none","Ambiguous multiple actions are rejected")
 check(offline.chat(npc_id,"Stop following me").intent=="request" and not offline.s.dialogue.orders.has(str(npc_id)),"English command clears follow order")
 var model_result=Dialogue.apply_model(offline,npc_id,"Sígueme",{"reply":"Hola","intent":"neutral","action":{"type":"none","job":""}})
 check(not model_result.has("error") and not offline.s.dialogue.orders.has(str(npc_id)),"Model response cannot double-apply native commands")
 check(offline.validate(json_copy(offline.s)),"Native conversation and outcomes remain save-compatible")
 check(Dialogue.requested_action("Me dijeron: sígueme").type=="none" and Dialogue.requested_action("No quiero que me acompañes").type=="none","Reported speech and negation cannot execute embedded commands")
 check(Dialogue.requested_action("¿Puedes acompañarme, por favor?").type=="follow" and Dialogue.requested_action("Could you walk with me please?").type=="follow","Polite bilingual requests are recognized")
 var rng_before=offline.rng.state
 offline.chat(npc_id,"Hola")
 check(offline.rng.state==rng_before,"Greetings do not advance simulation RNG")
 offline.chat(npc_id,"Háblame de tu familia")
 var more=offline.chat(npc_id,"Cuéntame más")
 check(more.intent=="followup" and not more.text.is_empty(),"A follow-up uses the preceding topic")
 offline.chat(npc_id,"Sígueme")
 var order_before=offline.s.dialogue.orders.duplicate(true)
 offline.chat(npc_id,"Cuéntame más")
 check(offline.s.dialogue.orders==order_before,"A follow-up cannot replay an action")
 offline.s.dialogue.tensions[str(npc_id)]={"remaining":24.0,"cooldown":0.0}
 var heir=offline.person(int(offline.s.heir))
 if not heir.is_empty():
  offline._succeed(heir,"Test")
  check(offline.s.dialogue.orders.is_empty() and offline.s.dialogue.tensions.is_empty(),"Changing protagonist clears active orders and hostility")
 citizen.traits[0]=1;citizen.mood=15;citizen.x=sim.player().x+1;citizen.y=sim.player().y
 var trust=sim.relationship(id);var hp=float(sim.player().health)
 answer=sim.chat(id,"Eres un idiota")
 check(answer.hostile and sim.relationship(id)<trust and sim.player().health==hp,"An insult changes trust before a physical reaction")
 sim.advance_movement(0.1)
 check(sim.player().health<hp and sim.player().health>=30,"A nearby angry adult reacts physically without an instant lethal attack")
 sim.chat(id,"Perdón, lo siento")
 check(not sim.s.dialogue.tensions.has(str(id)),"An apology stops the confrontation")
 trust=sim.relationship(id)
 for i in range(20):sim.chat(id,"Perdón")
 check(sim.relationship(id)==trust,"Repeated apologies cannot generate unlimited trust")
 var child=sim.person(int(sim.s.heir));child.traits[0]=1;child.mood=0
 check(not sim.chat(int(child.id),"Idiota").hostile,"Children do not start the adult brawl system")
 check(sim.s.dialogue.threads[str(id)].size()<=24,"Conversation memory remains bounded")
 sim.s.dialogue.orders[str(id)]={"kind":"follow","until":Clock.day(sim)+7}
 sim.s.dialogue.gifts[str(id)]=Clock.day(sim)
 load=Sim.new();check(load.restore(json_copy(sim.s)) and load.s.dialogue==sim.s.dialogue,"Conversation and reactions persist in a real save")
 check(load.s.dialogue.threads[str(id)][0].actor is int and load.s.dialogue.orders[str(id)].until is int and load.s.dialogue.gifts[str(id)] is int,"Dialogue identifiers and day counters retain integer types")
 check(not Fauna.species(-3.7,40.4,0).has("crocodile") and Fauna.species(31,15,0).has("crocodile"),"Nile crocodiles do not appear in Madrid")
 check(not Fauna.species(31,30,9).has("crocodile"),"Contemporary lower Nile does not receive crocodiles")
 check(Fauna.species(20,60,0).has("mammoth") and not Fauna.species(20,60,2).has("mammoth"),"Early northern megafauna disappears from later phases")
 check(not Fauna.species(174,-41,0).has("kangaroo"),"New Zealand does not inherit Australian kangaroos")
 check(Fauna.species(140,-25,0)==["kangaroo"],"Australian fauna uses a distinct regional set")
 for kind in Fauna.SPECIES:check(Fauna.texture(kind)!=null,"Animal sprite exists: "+kind)
 sim=fresh();var animal=sim.s.fauna.animals[0];sim.player().x=animal.x;sim.player().y=animal.y;sim.player().energy=100
 sim.s.crafting.stocks["1"].weapons=0
 food=float(sim.s.resources.food);check(Fauna.hunt(sim,int(animal.id)).begins_with("Necesitas") and sim.s.resources.food==food,"Manual hunting requires manufactured equipment")
 sim.s.crafting.stocks["1"].weapons=1;var old_count=sim.s.fauna.animals.size()
 check(Fauna.hunt(sim,int(animal.id)).begins_with("La caza") and sim.s.fauna.animals.size()==old_count-1 and sim.s.resources.food>food,"Hunting removes an actual animal and grants its supplies")
 check(sim.s.crafting.stocks["1"].weapons==0,"Hunting consumes existing equipment")
 var tame_world=fresh();var tame_player=tame_world.player();var tame_animal=tame_world.s.fauna.animals[0]
 tame_animal.species="boar";tame_player.x=tame_animal.x;tame_player.y=tame_animal.y;tame_player.energy=100
 var tame_id=int(tame_animal.id);var tame_before=tame_world.s.duplicate(true)
 check(not Fauna.tame_error(tame_world,tame_id).is_empty() and tame_world.s==tame_before,"Domestication is locked before agriculture")
 tame_world.s.era=2;tame_world.generate_building("livestock_pen",25,27)
 tame_world.Craft.set_herd(tame_world,1,0);tame_world.Craft.stock(tame_world,1).grain=6.0
 tame_animal.species="wolf";tame_before=tame_world.s.duplicate(true)
 check(not Fauna.tame(tame_world,tame_id).begins_with("Incorporas") and tame_world.s==tame_before,"Ineligible species cannot be converted into livestock")
 tame_animal.species="boar";tame_player.x=0.5;tame_player.y=0.5
 check(Fauna.tame_error(tame_world,tame_id,false).is_empty() and not Fauna.tame_error(tame_world,tame_id).is_empty(),"Preview allows approaching, confirmation requires proximity")
 tame_player.x=tame_animal.x;tame_player.y=tame_animal.y
 tame_world.Craft.set_herd(tame_world,1,8);tame_before=tame_world.s.duplicate(true)
 check(not Fauna.tame(tame_world,tame_id).begins_with("Incorporas") and tame_world.s==tame_before,"Full enclosure refuses capture without charging")
 tame_world.Craft.set_herd(tame_world,1,0);var wild_count=tame_world.s.fauna.animals.size()
 tame_before=tame_world.s.duplicate(true)
 check(Fauna.tame_error(tame_world,tame_id).is_empty() and tame_world.s==tame_before,"Domestication preview does not mutate state")
 check(Fauna.tame(tame_world,tame_id).begins_with("Incorporas") and tame_world.s.fauna.animals.size()==wild_count-1 and tame_world.Craft.herd_count(tame_world,1)==1 and tame_player.energy==80 and tame_world.Craft.amount(tame_world,1,"grain")==3,"Capture transfers one real animal and pays energy and grain")
 tame_before=tame_world.s.duplicate(true)
 check(not Fauna.tame(tame_world,tame_id).begins_with("Incorporas") and tame_world.s==tame_before,"A captured identity cannot be used twice")
 var tame_loaded=Sim.new()
 check(tame_loaded.restore(json_copy(tame_world.s)) and tame_loaded.Craft.herd_count(tame_loaded,1)==1 and tame_loaded.s.fauna.animals.size()==wild_count-1,"Domesticated count and removed wild identity persist")
 var pen=tame_world.s.buildings.back()
 tame_world._remove_structure(pen);tame_world.generate_building("livestock_pen",25,27)
 check(tame_world.Craft.herd_count(tame_world,1)==0,"Destroyed pens do not recreate lost livestock")
 sim=fresh();sim.s.era=2;sim.generate_building("wall",25,24,1);sim._rebuild_nav()
 check(not sim.walkable(Vector2(25.5,24.5)),"A finished palisade blocks routes")
 sim.s.buildings.back().kind="gate";sim._rebuild_nav()
 check(sim.walkable(Vector2(25.5,24.5)),"A palisade gate preserves passage")
 check(Art.world_rect("tent",0,Vector2(10,10)).end.y==308,"Building feet use the tile baseline")
 var rect=Art.resolve("tent",0).region
 check(rect.end.y<=81,"The floating baked tent shadow is excluded from its anchor")
 sim=fresh()
 for corrupt in ["calendar","dialogue","planet","traveler","fauna"]:
  raw=json_copy(sim.s)
  match corrupt:
   "calendar":raw.calendar.seconds=-1
   "dialogue":raw.dialogue.threads["2"]=[{"who":"alien","text":"x"}]
   "planet":raw.planet.regions.ESP.clans[0].population=-1
   "traveler":raw.planet.missions=[{"target":"PRT","kind":"explore","people":[99999],"remaining":20,"clan":0,"supplies":8}]
   "fauna":raw.fauna.animals[0].x=9999
  check(not sim.validate(raw),"Corrupt save rejected: "+corrupt)
 check(sim.validate(json_copy(sim.s)),"A normal current save remains valid")
 sim=fresh();sim.player().x=27.5;sim.player().y=26.5
 var stone=float(sim.s.resources.stone);var stamina=float(sim.player().energy)
 check(Manual.start(sim,"stone").begins_with("Empiezas") and sim.s.resources.stone==stone,"Manual mining starts a timed action without early output")
 Manual.tick(sim,4)
 check(sim.s.resources.stone==stone and sim.s.manual_action.progress==4,"Mining needs the complete work interval")
 load=Sim.new();check(load.restore(json_copy(sim.s)),"A half-finished manual mining action restores")
 Manual.tick(load,4);var delivered=float(load.s.resources.stone)
 check(delivered>stone and absf(load.player().energy-stamina+12)<0.0001 and load.s.manual_action.is_empty(),"Finishing the restored action grants resources and charges energy once")
 Manual.tick(load,8)
 check(load.s.resources.stone==delivered,"A completed manual action cannot grant resources twice")
 check(not Manual.start(load,"stone").begins_with("Empiezas"),"Manual work respects its six-hour turn")
 Clock.advance(load,Clock.DAY_SECONDS/4)
 check(Manual.start(load,"stone").begins_with("Empiezas"),"A new six-hour turn permits another task")
 load.player().x-=2;stone=float(load.s.resources.stone);Manual.tick(load,8)
 check(load.s.manual_action.is_empty() and load.s.resources.stone==stone,"Walking away cancels mining without output")
 sim=fresh();Planet.dispatch(sim,"PRT");var scout=int(sim.s.planet.missions[0].people[0])
 sim.chat(scout,"Hola");sim.person(scout).health=0;sim._cleanup()
 check(sim.s.planet.missions.is_empty() and not sim.s.planet.regions.PRT.known,"A dead explorer cannot discover a region or leave an invalid mission")
 check(not sim.s.dialogue.threads.has(str(scout)) and sim.validate(json_copy(sim.s)),"Death cleans unreachable conversations and preserves a valid save")
 sim=fresh();sim.s.era=2;sim.generate_building("wall",25,24,1);var wall=sim.s.buildings.back();wall.progress=0.9
 sim.player().x=25.5;sim.player().y=25.5;sim.help_construction()
 check(not sim.walkable(Vector2(25.5,24.5)),"Manual help finishing a wall updates navigation")
 sim._remove_structure(wall)
 check(sim.walkable(Vector2(25.5,24.5)),"A removed wall does not leave a ghost route obstacle")
 print("TERRANTI_ALPHA13_DONE checks=%d failures=%d" % [checks,failures]);quit(0 if failures==0 else 1)
