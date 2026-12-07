extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Clock=preload("res://scripts/game_clock.gd")
const Planet=preload("res://scripts/planet.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
 checks+=1
 if value:print("PASS: "+label)
 else:failures+=1;printerr("FAIL: "+label)
func run():
 var total_steps=0
 for origin in [Vector2(-3.7,40.4),Vector2(31,15),Vector2(140,-25)]:
  var sim=Sim.new();sim.create("Clan de la Prueba","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},origin.x,origin.y,1,71593+int(origin.x))
  var scouted=origin.x<0
  if scouted:Planet.dispatch(sim,"PRT")
  var saved_day=0
  for i in range(14400):
   sim.advance_movement(0.25);Clock.advance(sim,0.25);total_steps+=1
   if Clock.day(sim)>saved_day:
    saved_day=Clock.day(sim)
    var copy=Sim.new();sim.s.rng=str(sim.rng.state)
    var restored=copy.restore(JSON.parse_string(JSON.stringify(sim.s)))
    if not restored:check(false,"Day save restores at "+str(origin));break
    sim=copy
   if sim.s.game_over:break
  check(not sim.s.game_over and Clock.day(sim)==360,"A complete played hour remains alive at "+str(origin))
  check(sim.validate(JSON.parse_string(JSON.stringify(sim.s))),"The complete week remains saveable at "+str(origin))
  check(sim.s.month==12 and sim.s.planet.last_day==360,"Detailed and distant worlds share one year at "+str(origin))
  if scouted:check(sim.s.planet.regions.PRT.known and sim.s.planet.missions.is_empty(),"An explorer really returns during the hour of play")
 print("TERRANTI_CALENDAR_SOAK_DONE checks=%d failures=%d steps=%d worlds=3 days=1080" % [checks,failures,total_steps]);quit(0 if failures==0 else 1)
