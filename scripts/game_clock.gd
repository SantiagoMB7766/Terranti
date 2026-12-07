extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")

# A 360-day game year takes exactly one played hour at 1x.
const YEAR_SECONDS=3600.0
const RATE=8640.0
const LEGACY_MONTH_SECONDS=30.0*86400.0/168.0
const SPEEDS=[0.5,1.0,2.0,4.0,8.0]
const DAY_SECONDS=86400.0/RATE
const MONTH_SECONDS=30.0*DAY_SECONDS
# Only compensate floating point accumulation, not entire simulation steps.
const BOUNDARY_EPSILON=0.000000001

static func ensure(sim):
	if not sim.s.has("calendar"):
		sim.s.calendar={"schema":2,"seconds":clampf(float(sim.s.get("month_progress",0))/20.0,0,0.9999)*MONTH_SECONDS}

	elif int(sim.s.calendar.get("schema",1))==1:
		var ratio=MONTH_SECONDS/LEGACY_MONTH_SECONDS
		sim.s.calendar.seconds=float(sim.s.calendar.seconds)*ratio;sim.s.calendar.schema=2
		if sim.s.has("planet"):
			for mission in sim.s.planet.missions:mission.remaining=float(mission.remaining)*ratio

static func valid(v) -> bool:
	return v is Dictionary and Checks.integer(v.get("schema")) and int(v.schema) in [1,2] and Checks.number(v.get("seconds")) and v.seconds>=0 and v.seconds<(LEGACY_MONTH_SECONDS if int(v.schema)==1 else MONTH_SECONDS)

static func day(sim) -> int:
	ensure(sim)
	return int(sim.s.month)*30+floori(float(sim.s.calendar.seconds)/DAY_SECONDS)

static func advance(sim,seconds: float):
	if not is_finite(seconds) or seconds<=0.0:return
	ensure(sim)
	var remaining=seconds
	while remaining>0 and not bool(sim.s.get("game_over",false)):
		var before=day(sim)
		var current=float(sim.s.calendar.seconds)
		var next_boundary=(floorf(current/DAY_SECONDS)+1)*DAY_SECONDS
		var chunk=minf(remaining,next_boundary-current)
		if sim.Districts.Visit.active(sim) and not sim.Districts.Visit.arrived(sim) and sim.player().health>0:
			chunk=minf(chunk,float(sim.Districts.Visit.state(sim).remaining))
		var next_time=current+chunk
		# Snap the clock and its day test to the same boundary. Never wrap
		# the month before the final daily tick has been dispatched.
		if absf(next_time-next_boundary)<=BOUNDARY_EPSILON:next_time=next_boundary
		sim.s.calendar.seconds=next_time;remaining-=chunk
		sim.Planet.tick(sim,chunk)
		if day(sim)>before:sim.day_tick()
		sim.Districts.Visit.tick(sim,chunk)
		if float(sim.s.calendar.seconds)>=MONTH_SECONDS:
			sim.s.calendar.seconds=0.0;sim.month()
	sim.s.month_progress=float(sim.s.calendar.seconds)/MONTH_SECONDS*20.0

static func label(sim) -> String:
	ensure(sim)
	var days=float(sim.s.calendar.seconds)/DAY_SECONDS
	return "Día %d · %02d:%02d" % [int(sim.s.month)%12*30+int(days)+1,int(fposmod(days,1.0)*24),int(fposmod(days*24,1.0)*60)]

static func work_period(sim) -> int:
	ensure(sim)
	return int(sim.s.month)*120+floori(float(sim.s.calendar.seconds)/DAY_SECONDS*4)
