extends SceneTree

const Sim=preload("res://scripts/simulation.gd")
const Mind=preload("res://scripts/citizen_mind.gd")
var checks=0
var failures=0

func _initialize():call_deferred("run")

func check(condition: bool,title: String):
	checks+=1
	if condition:print("PASS: "+title)
	else:failures+=1;printerr("FAIL: "+title)

# Reference utility ranking before the allocation-free implementation.
func reference_goal(a: Dictionary, grievance: float, authority: float) -> String:
	if a.hunger>=75 or a.health<55:return "security"
	if a.age<16:return "knowledge"
	var family=20.0+minf(24.0,a.children.size()*8.0)+(12.0 if int(a.partner)>0 else 0.0)+float(a.traits[2])*12.0
	var scores={"security":22.0+(100.0-float(a.health))*0.45+float(a.hunger)*0.23+(1.0-float(a.traits[0]))*8.0,"family":family,"craft":24.0+maxf(float(a.skills[0]),float(a.skills[1]))*1.6+float(a.traits[3])*16.0,"knowledge":18.0+float(a.traits[1])*35.0+float(a.skills[3])*1.4,"community":22.0+float(a.traits[2])*32.0,"influence":12.0+float(a.get("ambition",0.5))*33.0+grievance*0.24+maxf(0.0,50.0-authority)*0.30}
	var best="security"
	for key in Mind.GOALS:
		if scores[key]>scores[best]:best=key
	return best

func run():
	var sim=Sim.new()
	sim.create("Valle","Ari",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,80808)
	check(sim.validate(sim.s),"Fresh AI state validates")
	var generator=RandomNumberGenerator.new();generator.seed=808081
	var equivalent=true;var observed={}
	for index in range(1024):
		var profile={"age":generator.randf_range(0,90),"hunger":generator.randf_range(0,100),"health":generator.randf_range(0,100),"traits":[],"skills":[],"children":[],"partner":index%2,"ambition":generator.randf()}
		for trait_index in range(4):
			profile.traits.append(generator.randf());profile.skills.append(generator.randf_range(0,20))
		for child_index in range(index%5):profile.children.append(child_index+1)
		var grievance=generator.randf_range(0,100);var authority=generator.randf_range(0,100)
		var chosen=Mind.choose_goal(profile,grievance,authority)
		equivalent=equivalent and chosen==reference_goal(profile,grievance,authority)
		observed[chosen]=true
	check(equivalent and observed.size()==Mind.GOALS.size(),"Allocation-free utility ranking agrees with reference for 1024 seeded profiles across all goals")
	var tie_profile={"age":20,"hunger":0.0,"health":100.0,"traits":[1.0,0.0,0.0,0.0],"skills":[0.0,0.0,0.0,0.0],"children":[],"partner":0,"ambition":0.0}
	check(Mind.choose_goal(tie_profile,50.0,60.0)=="craft","Equal craft and influence utilities retain earlier goal priority")
	var boundary_profile=tie_profile.duplicate(true);boundary_profile.hunger=75.0
	check(Mind.choose_goal(boundary_profile,100.0,0.0)=="security","Survival takes precedence at the hunger boundary")

	var a=sim.s.agents[4]
	var b=sim.s.agents[5]
	var initial=a.mind.goal
	Mind.monthly(a,1,75.0,1)
	check(a.mind.goal==initial,"Stable personal goal during first months")
	a.hunger=90.0
	Mind.monthly(a,2,75.0,2)
	check(a.mind.goal=="security" and a.mind.grievance>0,"Urgent need changes goal and grievances")
	# Children's goals obey the same survival override, without assigning
	# adult work or bypassing the existing six-month stability rule.
	var child=a.duplicate(true);child.age=12;child.hunger=20.0;child.health=100.0
	child.mind=Mind.fresh(child,0)
	check(child.mind.goal=="knowledge","Healthy children prioritize learning")
	child.hunger=75.0;Mind.monthly(child,1,75.0,1)
	check(child.mind.goal=="security" and child.mind.since==1,"A hungry child prioritizes survival immediately")
	child.hunger=20.0;Mind.monthly(child,2,75.0,1)
	check(child.mind.goal=="security","Recovered children retain the normal goal stability interval")
	Mind.monthly(child,7,75.0,1)
	check(child.mind.goal=="knowledge" and child.mind.since==7,"Recovered children return to learning after the stability interval")
	child.health=54.0;Mind.monthly(child,8,75.0,1)
	check(child.mind.goal=="security","Poor health overrides a child's learning goal")
	var food_job={"task":"Recolectar","role":"Recolector","resource":"food"}
	check(Mind.job_score(a,food_job,{"food":0.0},16)>Mind.job_score(a,food_job,{"food":150.0},16),"Actual shortage changes utility")
	a.hunger=10.0;b.hunger=80.0;a.mood=70.0;b.mood=70.0
	a.carry.food=2.0;a.mind.subject=b.id;a.mind.last_social=-1;b.mind.last_social=-1
	b.x=a.x;b.y=a.y
	var stock=float(a.carry.food)
	var relation=sim.social_bond(int(a.id),int(b.id))
	sim._social_visit(a)
	check(a.carry.food==stock-1.0 and b.hunger==60.0,"Sharing transfers an existing ration")
	check(sim.social_bond(int(a.id),int(b.id))>relation,"Encounter improves social bond")
	sim._social_visit(a)
	check(a.carry.food==stock-1.0,"Encounter cooldown prevents repeated gains")
	Mind.adjust_grievance(a,100,0)
	check(sim.political_report().hostile>=1 and not sim.citizen_opinion(int(a.id)).is_empty(),"Discontent visible in settlement and dialogue")
	var encoded=JSON.parse_string(JSON.stringify(sim.s))
	var copy=Sim.new()
	check(copy.restore(encoded),"New AI saves reload")
	check(copy.person(int(a.id)).mind.grievance==a.mind.grievance,"Grievance survives serialization")
	var old=sim.s.duplicate(true)
	for resident in old.agents:resident.erase("mind")
	check(copy.restore(old) and copy.person(int(a.id)).has("mind"),"Older saves migrate AI fields")
	var bad=sim.s.duplicate(true);bad.agents[4].mind.grievance=101
	check(not sim.validate(bad),"Corrupt AI state rejected")
	bad=sim.s.duplicate(true);bad.agents[4].mind.goal="unknown"
	check(not sim.validate(bad),"Unknown AI goal rejected")
	for field in ["stat_fraction","stat_negative","relation","leader","parent","look","ruler","schema"]:
		bad=sim.s.duplicate(true)
		match field:
			"stat_fraction":bad.stats.decisions=1.5
			"stat_negative":bad.stats.births=-1
			"relation":bad.relations[0].house=1.5
			"leader":bad.families[0].leader=1.5
			"parent":bad.agents[4].parents=[1.5]
			"look":bad.agents[4].look.skin=-0.5
			"ruler":bad.ruler=1.5
			"schema":bad.civilization.schema=2.5
		check(not sim.validate(bad),"Invalid discrete state is rejected: "+field)
	check(sim.validate(JSON.parse_string(JSON.stringify(sim.s,"",true,true))),"Integral JSON numeric representations remain valid")
	print("TERRANTI_ALPHA08_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
