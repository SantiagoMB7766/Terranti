extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
var failures=0
func _initialize():call_deferred("run")
func run():
	var start=Time.get_ticks_msec()
	var steps=0
	var max_step=0
	var total_step_us=0
	var months_completed=0
	var max_people=0
	var max_static_bytes=0
	var locations=[Vector2(-3.7,40.4),Vector2(20,65),Vector2(30,0),Vector2(25,24)]
	for difficulty in range(3):
		for region in range(locations.size()):
			var sim=Sim.new();var point=locations[region]
			sim.create("Prueba prolongada","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},point.x,point.y,difficulty,12500+region+difficulty*100)
			for month in range(120):
				for tick in range(80):
					var before=Time.get_ticks_usec()
					sim.advance_movement(0.25);steps+=1
					var elapsed=Time.get_ticks_usec()-before
					max_step=maxi(max_step,elapsed);total_step_us+=elapsed
				var previous_month=int(sim.s.month)
				sim.month()
				months_completed+=int(sim.s.month)-previous_month
				max_people=maxi(max_people,sim.s.agents.size())
				max_static_bytes=maxi(max_static_bytes,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
				if not sim.s.pending.is_empty():
					for i in range(sim.s.pending.choices.size()):
						if sim.choice_error(i).is_empty():sim.resolve_choice(i);break
				if month%24==23:
					var reloaded=Sim.new()
					if not reloaded.restore(JSON.parse_string(JSON.stringify(sim.s,"",true,true))):
						failures+=1;printerr("FAIL: Long save/reload region %d difficulty %d month %d" % [region,difficulty,month]);break
					sim=reloaded
			if not sim.validate(sim.s):failures+=1;printerr("FAIL: Invalid world at end of soak")
			print("SOAK region=%d difficulty=%d months=%d people=%d" % [region,difficulty,int(sim.s.month),sim.s.agents.size()])
	print(JSON.stringify({"marker":"TERRANTI_SOAK_DONE","worlds":12,"planned_months":1440,"completed_months":months_completed,"steps":steps,"elapsed_ms":Time.get_ticks_msec()-start,"mean_step_us":float(total_step_us)/maxi(1,steps),"max_step_us":max_step,"peak_people":max_people,"sampled_static_bytes":max_static_bytes,"failures":failures}))
	quit(1 if failures else 0)
