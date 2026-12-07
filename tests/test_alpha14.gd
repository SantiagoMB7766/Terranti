extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Civ=preload("res://scripts/civilization.gd")
const Catalog=preload("res://scripts/history_catalog.gd")
const Craft=preload("res://scripts/crafting.gd")
const Research=preload("res://scripts/research.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(v: bool,label: String):
 checks+=1
 if v:print("PASS: "+label)
 else:failures+=1;printerr("FAIL: "+label)
func fresh():
 var s=Sim.new();s.create("Clan","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,61473);return s
func copy(v):return JSON.parse_string(JSON.stringify(v))
func finish(sim):
 var id=str(int(sim.s.house));var key=sim.s.research.jobs[id].key
 Research.tick(sim,Research.duration(key)*3)
# Reference implementation of the earlier per-project population scan.
func reference_rate(sim,house: int) -> float:
 var rate=0.0
 for a in sim.s.agents:
  if a.house!=house or a.health<=0 or a.age<16 or a.energy<15 or a.hunger>=80 or not sim.Society.detained(sim,int(a.id)).is_empty() or sim.Planet.away(sim,int(a.id)):continue
  if a.role in ["Sabio","Maestro","Investigador"]:rate=maxf(rate,1.0+minf(0.5,float(a.skills[3])*0.025))
  elif a.role in ["Gobernante","Consejero"]:rate=maxf(rate,0.4)
 return rate
# Exhaustive baseline: no pruning; preserve the original route ranking.
func reference_refuge(sim,origin: Vector2,enemy: Vector2,hearth: Vector2) -> Vector2:
 var best=origin;var best_score=-INF;var candidates=[]
 if origin.distance_to(hearth)<8:candidates.append(hearth)
 for offset in [Vector2(-4,0),Vector2(4,0),Vector2(0,-4),Vector2(0,4),Vector2(-3,-3),Vector2(3,-3),Vector2(-3,3),Vector2(3,3)]:candidates.append((origin+offset).floor()+Vector2(0.5,0.5))
 for candidate in candidates:
  if not sim.walkable(candidate):continue
  var route=sim.nav.get_id_path(Vector2i(origin.floor()),Vector2i(candidate.floor()))
  if route.is_empty():continue
  var safe=true
  for point in route:
   if (Vector2(point)+Vector2(0.5,0.5)).distance_to(enemy)<minf(2.5,origin.distance_to(enemy)-0.2):safe=false;break
  if not safe:continue
  var score=candidate.distance_to(enemy)*4-candidate.distance_to(hearth)*0.15-route.size()*0.2
  if score>best_score:best_score=score;best=candidate
 return best
func run():
 check(Clock.MONTH_SECONDS*12==3600 and Clock.DAY_SECONDS==10,"A game year lasts exactly one played hour at 1x")
 check(Clock.SPEEDS==[0.5,1.0,2.0,4.0,8.0],"Only the requested slow and fast speeds are offered")
 for speed in Clock.SPEEDS:
  check(is_equal_approx(Clock.YEAR_SECONDS/speed*speed,3600),"The multiplier has the correct year duration: "+str(speed))
 check(2000*Clock.YEAR_SECONDS/3600==2000,"Two thousand years require two thousand hours at base speed")
 var raw=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/alpha13_calendar.json"));var sim=Sim.new()
 check(sim.restore(raw),"A real alpha13 save migrates to the new clock and materials")
 check(sim.s.month==raw.month and sim.player().age==raw.agents[0].age,"Clock migration does not age or restart the family")
 check(is_equal_approx(sim.s.calendar.seconds/Clock.MONTH_SECONDS,float(raw.calendar.seconds)/Clock.LEGACY_MONTH_SECONDS),"Clock migration retains the fractional month")
 check(is_equal_approx(float(sim.s.planet.missions[0].remaining)/Clock.DAY_SECONDS,float(raw.planet.missions[0].remaining)/(86400.0/168)),"An old expedition retains its remaining world days")
 var once=float(sim.s.planet.missions[0].remaining);Clock.ensure(sim)
 check(sim.s.planet.missions[0].remaining==once,"Repeated initialization does not speed up a saved trip again")
 check(sim.s.crafting.stocks["1"].size()==19 and sim.s.crafting.stocks["1"].flint==raw.crafting.stocks["1"].flint,"New materials initialize without replacing old supplies")
 var loaded=Sim.new();check(loaded.restore(copy(sim.s)),"A migrated save can be saved and loaded again")
 sim=fresh();sim.s.resources.knowledge=200;sim.s.resources.wood=200
 var knowledge=sim.s.resources.knowledge;var wood=sim.s.resources.wood;var total=Civ.knowledge_total(sim)
 check(Research.start(sim,"fine_tools").begins_with("Investigación iniciada"),"An available node reserves a research project")
 check(sim.s.resources.knowledge==knowledge-15 and sim.s.resources.wood==wood-3,"Research consumes its actual knowledge and materials")
 check(not Civ.has_tech(sim,1,"fine_tools") and Civ.knowledge_total(sim)==total,"Research is not granted early and cumulative knowledge is preserved")
 Research.tick(sim,1);var progress=sim.s.research.jobs["1"].progress
 loaded=Sim.new();check(loaded.restore(copy(sim.s)) and is_equal_approx(float(loaded.s.research.jobs["1"].progress),float(progress)),"In-progress research persists")
 check(not Research.start(loaded,"spear_drill").begins_with("Investigación iniciada"),"One clan cannot run two projects at once")
 finish(loaded)
 check(Civ.has_tech(loaded,1,"fine_tools") and loaded.s.research.jobs.is_empty(),"Research completes through actual researcher time")
 check(Civ.production(loaded,1)>Civ.production(sim,1),"Specialized tools have a real production effect")
 var balance=loaded.s.resources.knowledge
 check(not Research.start(loaded,"fine_tools").begins_with("Investigación iniciada") and loaded.s.resources.knowledge==balance,"Known research cannot be bought twice")
 sim=fresh();sim.s.resources.knowledge=200
 check(not Research.start(sim,"spear_drill").begins_with("Investigación iniciada"),"A dependency blocks research even with knowledge")
 sim.s.crafting.stocks["1"].flint=0
 check(not Research.start(sim,"fine_tools").begins_with("Investigación iniciada"),"Research requires its material cost")
 sim.s.crafting.stocks["1"].flint=10;Research.start(sim,"fine_tools");Research.tick(sim,1);balance=sim.s.resources.knowledge
 Research.cancel(sim);var refunded=sim.s.resources.knowledge
 check(refunded>balance and refunded<200,"Cancellation refunds only the unspent share")
 Research.cancel(sim)
 check(sim.s.resources.knowledge==refunded,"Cancellation cannot refund a second time")
 # Each new research node has an actual purchase and completion path.
 for key in ["fine_tools","spear_drill","bowmaking","weaving","dyeing","masonry","logistics"]:
  sim=fresh();sim.s.era=9;Civ.ensure(sim);sim.s.resources.knowledge=5000;sim.s.resources.wood=500;sim.s.resources.stone=500
  for parent in Catalog.TECHS[key].requires:
   if parent not in sim.s.civilization.technologies:sim.s.civilization.technologies.append(parent)
  for material in Catalog.TECHS[key].get("stock",{}):Craft.add(sim,1,material,50)
  var started=Research.start(sim,key).begins_with("Investigación iniciada");finish(sim)
  check(started and Civ.has_tech(sim,1,key),"Node can be researched: "+key)
 sim=fresh();sim.s.era=2;Civ.ensure(sim)
 check("Investiga" in Civ.building_error(sim,"loom",1),"The loom is locked behind weaving")
 sim.s.civilization.technologies.append("weaving")
 check(Civ.building_error(sim,"loom",1).is_empty(),"Weaving unlocks the actual loom")
 sim.s.era=3;sim.s.civilization.technologies.append("dyeing");sim.s.crafting.stocks["1"].dyed_cloth=2
 check(Research.color_banner(sim,0).begins_with("El clan estrena") and sim.s.crafting.stocks["1"].dyed_cloth==0,"Banner colors consume dyed cloth")
 var guard={}
 for a in sim.s.agents:
  if a.house==1 and a.role=="Guardián":guard=a;break
 check(not sim.specialize(int(guard.id),"archer").begins_with(guard.name),"Archers require research")
 sim.s.civilization.technologies.append_array(["bowmaking","spear_drill"]);sim.generate_building("archery_range",13,23,1)
 sim.s.crafting.stocks["1"].bows=1;sim.s.crafting.stocks["1"].weapons=1
 check(sim.specialize(int(guard.id),"archer").begins_with(guard.name) and guard.unit=="archer" and sim.s.crafting.stocks["1"].bows==0,"An archer uses a real guard, bow and training ground")
 var target=sim.s.agents[-1];guard.x=20.5;guard.y=24.5;target.x=24.5;target.y=24.5
 check(sim.in_attack_range(guard,target),"Archer range reaches four clear tiles")
 sim.generate_building("wall",22,24,1);sim._rebuild_nav()
 check(not sim.in_attack_range(guard,target),"A completed wall blocks an archer's line of sight")
 var refuge_matches=true;var refuge_cases=0
 for refuge_origin in [Vector2(20.5,24.5),Vector2(21.5,23.5),Vector2(25.5,24.5)]:
  if not sim.walkable(refuge_origin):continue
  for enemy_offset in [Vector2.ZERO,Vector2(0.1,0),Vector2(1,0),Vector2(-2,1),Vector2(0,-4),Vector2(4,3),Vector2(-4,-3)]:
   var refuge_enemy=refuge_origin+enemy_offset
   for refuge_hearth in [Vector2(20.5,24.5),Vector2(40.5,24.5)]:
    var actual_refuge=sim._refuge({"x":refuge_origin.x,"y":refuge_origin.y},{"x":refuge_enemy.x,"y":refuge_enemy.y},refuge_hearth)
    refuge_matches=refuge_matches and actual_refuge==reference_refuge(sim,refuge_origin,refuge_enemy,refuge_hearth)
    refuge_cases+=1
 check(refuge_cases>=14 and refuge_matches,"Pruned refuge searches match exhaustive safe-route selection")

 # Compare the optimized ray against the original sampling over nearby terrain.
 var ray_origin={"x":20.5,"y":24.5,"unit":"archer"}
 var ray_matches=true
 for dy in range(-7,8):
  for dx in range(-7,8):
   var ray_target={"x":20.5+dx,"y":24.5+dy}
   var start=Vector2(ray_origin.x,ray_origin.y);var end=Vector2(ray_target.x,ray_target.y)
   var expected=start.distance_to(end)<=6.0
   if expected:
    for sample in range(1,ceili(start.distance_to(end)*2)):
     var point=start.lerp(end,float(sample)/maxf(1,ceili(start.distance_to(end)*2)))
     if not sim.walkable(point) and int(sim.s.terrain[int(point.y)*sim.W+int(point.x)])!=3:expected=false;break
   ray_matches=ray_matches and sim.in_attack_range(ray_origin,ray_target)==expected
 check(ray_matches,"Optimized archer rays match original range and obstruction rules across 225 targets")
 check(not sim.in_attack_range({"x":-0.1,"y":0.5,"unit":"archer"},{"x":0.5,"y":0.5}),"Out-of-map origins cannot attack")
 check(not sim.in_attack_range(ray_origin,{"x":INF,"y":24.5}),"Non-finite targets cannot attack")
 check(sim.in_attack_range({"x":20.5,"y":24.5,"unit":"spearman"},{"x":22.5,"y":24.5}) and not sim.in_attack_range({"x":20.5,"y":24.5,"unit":"spearman"},{"x":23.5,"y":24.5}),"Melee distance remains independent of archer ray sampling")
 check(sim.specialize(int(guard.id),"spearman").begins_with(guard.name) and sim.attack_range(guard)==2.3,"Lancers have a distinct melee reach")
 check(sim.validate(copy(sim.s)),"Research, textiles and troop roles remain saveable")
 raw=copy(sim.s);raw.research.jobs["1"]={"key":"fine_tools","progress":INF}
 check(not sim.validate(raw),"Non-finite research progress is rejected")
 raw=copy(sim.s);raw.crafting.stocks["1"].cloth=-1
 check(not sim.validate(raw),"Negative new materials are rejected")
 sim=fresh();sim.s.resources.knowledge=200
 for a in sim.s.agents:
  if a.house==1:a.role="Recolector"
 Research.start(sim,"fine_tools");Research.tick(sim,30)
 check(sim.s.research.jobs["1"].progress==0,"Research pauses if no adult researcher or council member is available")
 sim=fresh();var enemy_guard={}
 for a in sim.s.agents:
  if a.house==2 and a.role=="Guardián":enemy_guard=a;break
 sim.s.families[1].technologies.append("spear_drill");Craft.add(sim,2,"weapons",1)
 # Vary skills, eligibility and roles across simultaneous clan projects.
 var benchmark=fresh()
 var random=RandomNumberGenerator.new();random.seed=83014
 for house in [1,2,3]:benchmark.s.research.jobs[str(house)]={"key":"fine_tools","progress":0.0}
 var equivalent=true
 for iteration in range(96):
  for a in benchmark.s.agents:
   a.role=["Recolector","Sabio","Maestro","Investigador","Gobernante","Consejero"][random.randi_range(0,5)]
   a.age=random.randi_range(10,45);a.health=random.randi_range(0,100)
   a.hunger=random.randi_range(0,100);a.energy=random.randi_range(0,100);a.skills[3]=random.randf_range(0,20)
  var rates=Research.active_rates(benchmark)
  for house in [1,2,3]:
   if rates[house]!=reference_rate(benchmark,house):equivalent=false
 check(equivalent,"Single-pass research rates match the reference in 288 clan scenarios")
 var alias=copy(benchmark.s);alias.research.jobs["01"]=alias.research.jobs["1"]
 check(not Research.valid(alias.research,3),"Research rejects duplicate numeric identity aliases")
 var player_food=float(sim.s.resources.food);var rival_food=float(sim.stock_for(2).food)
 var result=sim._equip_guard(int(enemy_guard.id),"spearman",2)
 check(result.begins_with(enemy_guard.name) and sim.s.resources.food==player_food,"An AI clan does not charge the player's food for its troops")
 check(sim.stock_for(2).food==rival_food-2,"An AI troop specialization pays its own supplies")
 print("TERRANTI_ALPHA14_DONE checks=%d failures=%d" % [checks,failures]);quit(0 if failures==0 else 1)
