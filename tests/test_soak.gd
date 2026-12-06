extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
var failures=0
func _initialize():call_deferred("run")
# Nearest-rank percentiles use exact observed timings, only in tests.
func percentile(sorted_values: PackedInt64Array,probability: float) -> int:
	if sorted_values.is_empty():return 0
	return sorted_values[clampi(ceili(probability*sorted_values.size())-1,0,sorted_values.size()-1)]
func run():
	var known=PackedInt64Array([10,20,30,40,50])
	if percentile(known,0.5)!=30 or percentile(known,0.95)!=50 or percentile(PackedInt64Array(),0.99)!=0:
		failures+=1;printerr("FAIL: Percentile calculation")
	var start=Time.get_ticks_msec()
	var steps=0
	var max_step=0
	var samples=PackedInt64Array()
	var average_step=0.0
	var step_m2=0.0
	var months_completed=0
	var worlds_completed=0
	var worlds_ended=0
	var max_people=0
	var max_static_bytes=0
	var locations=[Vector2(-3.7,40.4),Vector2(20,65),Vector2(30,0),Vector2(25,24)]
	for difficulty in range(3):
		for region in range(locations.size()):
			var sim=Sim.new();var point=locations[region]
			sim.create("Prueba prolongada","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},point.x,point.y,difficulty,12500+region+difficulty*100)
			max_people=maxi(max_people,sim.s.agents.size())
			max_static_bytes=maxi(max_static_bytes,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
			for month in range(120):
				if sim.s.game_over:break
				for tick in range(80):
					if sim.s.game_over:break
					var before=Time.get_ticks_usec()
					sim.advance_movement(0.25)
					var elapsed=Time.get_ticks_usec()-before
					steps+=1;samples.append(elapsed)
					max_step=maxi(max_step,elapsed)
					# Welford's online update avoids cancellation in variance.
					var delta=float(elapsed)-average_step
					average_step+=delta/steps
					step_m2+=delta*(float(elapsed)-average_step)
				if sim.s.game_over:break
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
					sim.s.rng=str(sim.rng.state)
					if not reloaded.restore(JSON.parse_string(JSON.stringify(sim.s,"",true,true))):
						failures+=1;printerr("FAIL: Long save/reload region %d difficulty %d month %d" % [region,difficulty,month]);break
					sim=reloaded
			if not sim.validate(sim.s):failures+=1;printerr("FAIL: Invalid world at end of soak")
			if int(sim.s.month)==120:worlds_completed+=1
			elif sim.s.game_over:worlds_ended+=1
			print("SOAK region=%d difficulty=%d months=%d people=%d" % [region,difficulty,int(sim.s.month),sim.s.agents.size()])
	samples.sort()
	print(JSON.stringify({"marker":"TERRANTI_SOAK_DONE","worlds":12,"worlds_completed":worlds_completed,"worlds_ended":worlds_ended,"planned_months":1440,"completed_months":months_completed,"steps":steps,"elapsed_ms":Time.get_ticks_msec()-start,"mean_step_us":average_step,"stddev_step_us":sqrt(maxf(0.0,step_m2)/maxi(1,steps-1)),"p50_step_us":percentile(samples,0.50),"p95_step_us":percentile(samples,0.95),"p99_step_us":percentile(samples,0.99),"max_step_us":max_step,"peak_people":max_people,"sampled_static_bytes":max_static_bytes,"failures":failures}))
	quit(1 if failures else 0)
