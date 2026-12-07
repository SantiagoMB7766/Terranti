extends RefCounted
const Checks=preload("res://scripts/state_checks.gd")
const Civ=preload("res://scripts/civilization.gd")

static func ensure(sim):
	if not sim.s.has("frontiers"):sim.s.frontiers=[]
	# Independent pairs stay separate from diplomatic relations with the player's settlement.
	for i in range(sim.s.relations.size()):
		for j in range(i+1,sim.s.relations.size()):
			var a=int(sim.s.relations[i].house);var b=int(sim.s.relations[j].house)
			if pair(sim,a,b).is_empty():sim.s.frontiers.append({"a":a,"b":b,"status":"peace","opinion":10.0,"grievance":0.0,"truce_until":0,"war_since":-1,"control_a":0.0,"control_b":0.0,"overlord":0})

static func pair(sim,a: int,b: int) -> Dictionary:
	for link in sim.s.get("frontiers",[]):
		if (int(link.a)==a and int(link.b)==b) or (int(link.a)==b and int(link.b)==a):return link
	return {}

static func valid(value,families: int) -> bool:
	if not value is Array or value.size()>32:return false
	var seen={}
	for link in value:
		if not link is Dictionary or not link.has_all(["a","b","status","opinion","grievance","truce_until","war_since","control_a","control_b","overlord"]):return false
		for key in ["a","b","truce_until","war_since","overlord"]:
			if not Checks.number(link[key]) or float(link[key])!=floorf(float(link[key])):return false
		if link.a<1 or link.b<1 or link.a>families or link.b>families or link.a==link.b:return false
		if link.overlord!=0 and link.overlord!=link.a and link.overlord!=link.b:return false
		if link.status not in ["peace","war","vassal"]:return false
		for key in ["opinion","grievance","control_a","control_b"]:
			if not Checks.number(link[key]) or absf(float(link[key]))>100:return false
		var key="%d:%d" % [mini(int(link.a),int(link.b)),maxi(int(link.a),int(link.b))]
		if seen.has(key):return false
		seen[key]=true
	return true

static func status(sim,a: int,b: int) -> String:
	if a==b:return "peace"
	if a==int(sim.s.house):return str(sim.relation(b).get("status","peace"))
	if b==int(sim.s.house):return str(sim.relation(a).get("status","peace"))
	return str(pair(sim,a,b).get("status","peace"))

static func power(sim,house: int) -> float:
	var value=0.0
	for a in sim.s.agents:
		if a.house==house and a.health>0 and a.age>=16 and a.role=="Guardián" and not sim.Planet.away(sim,int(a.id)) and not sim.is_detained(int(a.id)):value+=(4+a.skills[2]*1.7+a.get("equipment",0)*2.5)*a.get("morale",80)/100.0
	return value*Civ.military(sim,house)

static func mobilize(sim,house: int,target: int) -> int:
	if status(sim,house,target)!="war":return 0
	var stock=sim.stock_for(house);var population=sim._population_of(house)
	var soldiers=[]
	for a in sim.s.agents:
		if a.house==house and a.health>50 and a.role=="Guardián" and a.morale>=50 and not sim.is_detained(int(a.id)) and not sim.Planet.away(sim,int(a.id)):
			if int(a.raid)>0:return 0
			soldiers.append(a)
	var count=mini(3,maxi(0,soldiers.size()-1))
	if count<2 or stock.food<population*3+count*4:return 0
	stock.food-=count*4
	for i in range(count):soldiers[i].raid=target;soldiers[i].next_think=0
	return count

static func end_war(sim,link: Dictionary,winner: int=0):
	link.status="vassal" if winner>0 else "peace";link.overlord=winner
	link.war_since=-1;link.truce_until=int(sim.s.month)+24;link.control_a=0.0;link.control_b=0.0
	for a in sim.s.agents:
		if (a.house==link.a and int(a.raid)==int(link.b)) or (a.house==link.b and int(a.raid)==int(link.a)):a.raid=0;a.next_think=0;a.path=[];a.pi=0
	sim.log_event("Termina la guerra entre "+sim.s.families[int(link.a)-1].name+" y "+sim.s.families[int(link.b)-1].name+(" con un acuerdo de tributo." if winner>0 else " con una tregua."),"war")

static func month(sim):
	ensure(sim)
	for link in sim.s.frontiers:
		var first=int(link.a);var second=int(link.b)
		var pop_a=sim._population_of(first);var pop_b=sim._population_of(second)
		if pop_a==0 or pop_b==0:
			if link.status=="war":end_war(sim,link)
			continue
		var stock_a=sim.stock_for(first);var stock_b=sim.stock_for(second)
		if link.status=="vassal":
			var loser=second if int(link.overlord)==first else first
			var sender=sim.stock_for(loser);var receiver=sim.stock_for(int(link.overlord));var payment=minf(2,sender.food)
			sender.food-=payment;receiver.food+=payment;continue
		if link.status=="peace":
			if int(sim.s.month)%12==0:
				# Resource pressure builds an explicit territorial grievance over years.
				var pressure=stock_a.food<pop_a*4 or stock_b.food<pop_b*4
				if pressure:link.opinion=maxf(-100,link.opinion-8);link.grievance=minf(100,link.grievance+10)
				else:link.opinion=minf(100,link.opinion+2);link.grievance=maxf(0,link.grievance-2)
			if int(sim.s.difficulty)==0 or int(sim.s.month)<24 or int(sim.s.month)<int(link.truce_until) or link.opinion> -30 or link.grievance<25:continue
			var power_a=power(sim,first);var power_b=power(sim,second)
			var attacker=first if power_a>power_b else second
			var defender=second if attacker==first else first
			var attack_power=power_a if attacker==first else power_b
			var defend_power=power_b if attacker==first else power_a
			var population=pop_a if attacker==first else pop_b
			if attack_power<defend_power*1.15 or sim.stock_for(attacker).food<population*3+12:continue
			# A clan already fighting the player does not open a second front.
			if sim.relation(attacker).get("status","")=="war":continue
			link.status="war";link.war_since=int(sim.s.month)
			var deployed=mobilize(sim,attacker,defender)
			if deployed==0:link.status="peace";link.war_since=-1;continue
			sim.s.stats.battles+=1
			sim.log_event(sim.s.families[attacker-1].name+" entra en guerra con "+sim.s.families[defender-1].name+" por la presión sobre sus recursos.","war")
		elif link.status=="war":
			if stock_a.food<pop_a*1.5 or stock_b.food<pop_b*1.5 or int(sim.s.month)-int(link.war_since)>24:
				end_war(sim,link);continue
			for house in [first,second]:
				var target=second if house==first else first
				if power(sim,house)>power(sim,target)*1.10:mobilize(sim,house,target)

static func tick(sim,dt: float):
	for link in sim.s.frontiers:
		if link.status!="war":continue
		for house in [int(link.a),int(link.b)]:
			var target=int(link.b) if house==int(link.a) else int(link.a)
			var attackers=0;var defenders=0;var center=sim.home(target)
			for a in sim.s.agents:
				if a.health<=0 or a.role!="Guardián" or a.morale<22 or sim.Planet.away(sim,int(a.id)) or sim.is_detained(int(a.id)):continue
				if a.house==target and Vector2(a.x,a.y).distance_to(center)<8:defenders+=1
				if a.house==house and int(a.raid)==target and Vector2(a.x,a.y).distance_to(center)<6:attackers+=1
			var key="control_a" if house==int(link.a) else "control_b"
			link[key]=clampf(float(link[key])+dt*(2+attackers*0.75) if attackers>=2 and defenders<=1 else float(link[key])-dt*4,0,100)
			if link[key]>=100:end_war(sim,link,house);break
