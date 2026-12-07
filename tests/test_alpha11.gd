extends SceneTree
const Sim=preload("res://scripts/simulation.gd")
const Civ=preload("res://scripts/civilization.gd")
const Society=preload("res://scripts/society.gd")
const Frontiers=preload("res://scripts/frontiers.gd")
const Art=preload("res://scripts/building_art.gd")
const Save=preload("res://scripts/save_store.gd")
var checks=0
var failures=0
func _initialize():call_deferred("run")
func check(value: bool,label: String):
	checks+=1
	if value:print("PASS: "+label)
	else:failures+=1;printerr("FAIL: "+label)
func fresh():
	var sim=Sim.new();sim.create("Clan del tiempo","Aren",{"skin":1,"hair":0,"style":0,"beard":0,"cloth":0},-3.7,40.4,1,110011)
	return sim
func run():
	var sim=fresh()
	check(sim.validate(sim.s) and sim.s.frontiers.size()==1,"Extended world initializes with independent clan relations")
	check(sim.eligible_heirs().is_empty(),"Spouse is not a child and cannot inherit by default")
	check(sim.designate(int(sim.player().partner)).begins_with("Solo"),"Only a living child can be designated")
	var minor=int(sim.s.heir)
	sim.player().health=0;sim._cleanup()
	check(not sim.s.game_over and int(sim.s.player)==minor and int(sim.s.regent)>0,"A living minor child inherits under regency")
	check(sim.validate(sim.s),"Regency is a valid saved state")
	check(sim.attack().begins_with("Durante"),"A minor ruler cannot exploit combat immunity")
	var former_regent=int(sim.s.regent)
	sim.person(former_regent).health=0;sim._cleanup()
	var new_regent=sim.person(int(sim.s.regent))
	check(not new_regent.is_empty() and int(new_regent.id)!=former_regent and new_regent.health>0 and new_regent.age>=18 and int(new_regent.house)==int(sim.s.house),"A deceased regent is replaced by a real adult of the governing house")
	var regency_reload=Sim.new()
	check(regency_reload.restore(JSON.parse_string(JSON.stringify(sim.s))) and int(regency_reload.s.regent)==int(sim.s.regent),"Replacement regency survives a save roundtrip")
	var stable_regent=int(sim.s.regent)
	sim._reconcile_regency()
	check(int(sim.s.regent)==stable_regent,"Repeated reconciliation preserves a valid regent")
	sim.player().age=16;sim._reconcile_regency()
	check(int(sim.s.regent)==0,"Coming of age ends regency")
	sim.player().age=12
	for adult in sim.s.agents:
		if int(adult.house)==int(sim.s.house) and adult.age>=18:adult.age=15
	var regency_population=sim.s.agents.size()
	sim._reconcile_regency()
	check(int(sim.s.regent)==0 and sim.s.agents.size()==regency_population,"No adult council member means no invented regent")

	sim=fresh()
	for id in sim.player().children:sim.person(int(id)).health=0
	sim.player().health=0;sim._cleanup()
	check(sim.s.game_over and sim.s.stats.succession==0,"Death without living children ends the game without generating a replacement")
	var month=int(sim.s.month);var population=sim.s.agents.size();sim.month();sim.advance_movement(20)
	check(sim.s.month==month and sim.s.agents.size()==population,"Ended games do not advance simulation")
	var ended=Sim.new();check(ended.restore(JSON.parse_string(JSON.stringify(sim.s))) and ended.s.game_over,"A final chronicle reloads as an ended game")
	sim=fresh();var former=int(sim.s.player);sim.renounce_crown()
	check(sim.s.exiled and int(sim.s.player)==former and not sim.can_govern(),"Voluntary renunciation preserves control of the same citizen")
	sim.player().health=0;sim._cleanup()
	check(sim.s.exiled and not sim.s.game_over and sim.player().parents.has(former),"Citizen lineage continues through a real child without receiving the crown")
	check(int(sim.s.heir)==0 and int(sim.s.regent)==0,"A citizen without children does not retain their predecessor as heir or regent")
	var civil_reload=Sim.new()
	check(civil_reload.restore(JSON.parse_string(JSON.stringify(sim.s))) and civil_reload.s.exiled and int(civil_reload.s.player)==int(sim.s.player) and int(civil_reload.s.ruler)==int(sim.s.ruler),"Citizen succession preserves control and the independent ruler through a save")
	sim=fresh()
	var twins=sim.living_children(int(sim.s.player))
	twins[0].age=18;twins[1].age=18;sim.s.heir=0
	var older_id=mini(int(twins[0].id),int(twins[1].id))
	check(int(sim.living_children(int(sim.s.player))[0].id)==older_id,"Equal-age heirs have a deterministic identity tie-break")
	sim.s.heir=maxi(int(twins[0].id),int(twins[1].id))
	check(int(sim.living_children(int(sim.s.player))[0].id)==int(sim.s.heir),"An explicitly designated child still takes priority")
	var designated=sim.person(int(sim.s.heir));var next_generation=sim._person(int(designated.house),0,"Aprendiz",Vector2(20,25))
	next_generation.parents=[designated.id];next_generation.generation=int(designated.generation)+1;next_generation.royal=true
	designated.children.append(next_generation.id)
	sim.renounce_crown()
	var independent_ruler=int(sim.s.ruler);var world_seed=int(sim.s.seed);var inherited_id=int(next_generation.id)
	sim.player().health=0;sim._cleanup()
	check(int(sim.s.heir)==inherited_id and int(sim.s.ruler)==independent_ruler and int(sim.s.seed)==world_seed,"Citizen succession discovers the next real generation without changing the world or its ruler")
	sim.player().health=0;sim._cleanup()
	check(int(sim.s.player)==inherited_id and int(sim.s.heir)==0 and sim.s.exiled and not sim.s.game_over,"A second citizen succession continues the same dynasty without taking the crown")
	# The designated heir must always refer to a living child after a family loss.
	sim=fresh()
	var original_heir=int(sim.s.heir)
	var surviving_child=int(sim.living_children(int(sim.s.player))[1].id)
	sim.person(original_heir).health=0;sim._cleanup()
	check(int(sim.s.heir)==surviving_child and not sim.s.game_over,"The surviving child replaces a deceased designated heir")
	sim.person(surviving_child).health=0;sim._cleanup()
	check(int(sim.s.heir)==0 and not sim.s.game_over,"Losing all children clears the designation without ending a living protagonist's game")
	# A later birth can restore the dynasty without inventing a replacement.
	var birth_parent=sim.player();var birth_partner=sim.person(int(birth_parent.partner))
	birth_parent.generation=3;birth_partner.generation=5
	sim.generate_building("tent",17,17,1);sim.generate_building("tent",19,17,1)
	sim.s.resources.food=100
	var original_partner=int(birth_partner.partner);birth_partner.partner=0
	var birth_rng=sim.rng.state
	check(not sim._try_player_birth() and sim.rng.state==birth_rng,"A one-sided partnership cannot generate a child or consume a random draw")
	birth_partner.partner=original_partner
	birth_parent.last_birth=sim.s.month;birth_partner.last_birth=-60
	check(not sim._try_player_birth() and sim.rng.state==birth_rng,"Both parents must satisfy the birth interval")
	birth_parent.last_birth=-60
	var born=false
	for attempt in range(256):
		if sim._try_player_birth():born=true;break
	var newborn=sim.person(int(sim.s.heir))
	check(born and not newborn.is_empty() and newborn.parents==[birth_parent.id,birth_partner.id] and int(newborn.generation)==6,"A new real child restores the heir and inherits the later parent generation")
	check(born and sim.s.resources.food==94 and birth_partner.memories[0].text.begins_with("Nació"),"Birth consumes provisions once and is remembered by both parents")
	check(not sim._try_player_birth(),"A second immediate birth is prevented")
	# Relationship updates return the value actually committed, including capacity limits.
	sim=fresh()
	var bond_a=int(sim.s.agents[4].id);var bond_b=int(sim.s.agents[5].id)
	check(sim._bond_change(bond_a,bond_b,150)==100 and sim.social_bond(bond_b,bond_a)==100,"Relationship update returns its clamped symmetric value")
	check(sim._bond_change(bond_b,bond_a,-250)==-100 and sim.social_bond(bond_a,bond_b)==-100,"Negative relationship changes are clamped")
	var bond_count=sim.s.bonds.size()
	sim._bond_change(bond_a,bond_a,30)
	check(sim.s.bonds.size()==bond_count,"Self relationships do not allocate a bond")
	for index in range(2400-bond_count):sim.s.bonds["test:"+str(index)]=0.0
	var other_bond=int(sim.s.agents[6].id)
	check(sim._bond_change(bond_a,other_bond,20)==0 and sim.s.bonds.size()==2400,"A full relationship table refuses new links")
	check(sim._bond_change(bond_a,bond_b,10)==-90,"Existing links still update when the table is full")
	# Compare the linear maximum with a separately sorted eligible list.
	sim=fresh()
	var subject=sim.s.agents[4]
	var candidates=sim.s.agents.slice(5,12)
	subject.age=25;subject.partner=0
	for i in range(candidates.size()):
		var member=candidates[i]
		member.age=20+i*3;member.partner=0
		sim._bond_change(int(subject.id),int(member.id),float(i*13-30))
	candidates[2].parents=[subject.id]
	candidates[3].partner=int(candidates[4].id)
	var eligible=[]
	for member in candidates:
		var gap=absf(float(subject.age)-float(member.age))
		var bond=sim.social_bond(int(subject.id),int(member.id))
		if member.partner==0 and member.house==subject.house and gap<=18 and bond>=-20 and not sim._close_kin(subject,member):
			eligible.append({"id":int(member.id),"score":bond-gap*2.0})
	eligible.sort_custom(func(a,b):return a.score>b.score or (a.score==b.score and a.id<b.id))
	var before_rng=sim.rng.state
	check(not eligible.is_empty() and int(sim._best_household_candidate(subject,candidates).id)==int(eligible[0].id),"Linear household selection matches the sorted eligible maximum")
	check(sim.rng.state==before_rng,"Household selection does not consume simulation randomness")
	check(sim._best_household_candidate(subject,[subject,candidates[2],candidates[3]]).is_empty(),"Self, relatives and partnered residents are excluded")
	var first=candidates[0];var second=candidates[1]
	first.age=25;second.age=25
	for member in [first,second]:
		sim._bond_change(int(subject.id),int(member.id),30.0-sim.social_bond(int(subject.id),int(member.id)))
	check(int(sim._best_household_candidate(subject,[second,first]).id)==mini(int(first.id),int(second.id)),"Equal household scores use stable resident identity")
	# Every stage is gated and reachable; the final stage supports paid repeat projects.
	sim=fresh();sim.s.resources.knowledge=100000
	Civ.month(sim);check(sim.s.era==0,"Knowledge alone cannot bypass time requirements")
	for era in range(Civ.ERAS.size()-1):
		sim.s.month=int(Civ.YEARS[era])*12
		sim.generate_building("farm",13,23,1)
		for resource in ["pottery","copper","bronze","iron"]:sim.s.crafting.stocks["1"][resource]=4.0
		if "writing" not in sim.s.civilization.technologies:sim.s.civilization.technologies.append("writing")
		Civ.month(sim)
		check(int(sim.s.era)==era+1,"Reach historical stage "+Civ.ERAS[era+1])
	check(Civ.production(sim,1)>1 and Civ.military(sim,1)>1,"Technology changes production and military capability")
	var projects=int(sim.s.civilization.projects);sim.s.month+=12;Civ.month(sim)
	check(sim.s.civilization.projects==projects+1 and not sim.s.game_over,"Horizon research repeats beyond the final named stage")
	check(sim.validate(sim.s),"Late-era state validates")
	for kind in Civ.BUILDINGS:
		check(Art.texture(kind,0)!=null and Art.texture(kind,8)!=null,"Pixel architecture available for "+kind)
	sim=fresh();sim.s.resources.wood=100;sim.s.resources.stone=100
	check(sim.placement_error("prison",Vector2(13,23)).begins_with("Se desbloquea"),"Custody buildings are locked before their historical stage")
	check(sim.assign_job(5,"Ingeniero").begins_with("Ese oficio"),"Advanced professions are locked in prehistory")
	check(Civ.job_name("Vigilante",0)!=Civ.job_name("Vigilante",8) and Civ.job_name("Bombero",0)!=Civ.job_name("Bombero",8),"Service names adapt to the era")
	# Stage goals reward once, including after serialization; utilities require real inputs.
	sim=fresh();sim.generate_building("toolbench",13,23,1);sim.s.crafting.stocks["1"].tools=3.0
	Civ.month(sim);var reward=float(sim.s.resources.knowledge)
	Civ.month(sim)
	check(reward==20 and sim.s.resources.knowledge==reward and sim.s.civilization.achievements.size()==1,"Historical stage goals cannot reward repeatedly")
	var goal_copy=Sim.new();goal_copy.restore(JSON.parse_string(JSON.stringify(sim.s)));Civ.month(goal_copy)
	check(goal_copy.s.resources.knowledge==reward,"Stage achievements survive numeric JSON conversion")
	sim.s.era=9;var engineer=sim.s.agents[4];engineer.role="Ingeniero";engineer.task="Mantener"
	var utility_before=Civ.production(sim,1);var wood_before=float(sim.s.resources.wood);Society.work(sim,engineer,1)
	check(Civ.production(sim,1)>utility_before and sim.s.resources.wood<wood_before,"Engineering consumes materials and improves infrastructure productivity")
	# Changing the ruling house also transfers the active institutions of the settlement.
	sim=fresh();Society.ignite(sim,int(sim.s.buildings[1].id));var active_case=Society.report_crime(sim,5,6)
	sim.renounce_crown()
	check(sim.s.society.fires[0].house==sim.s.house and active_case.house==sim.s.house,"Fire and court jurisdiction follow a transfer of government")
	# Empty government houses can be reused instead of stopping future changes of dynasty.
	sim=fresh()
	while sim.s.families.size()<30:
		var id=sim.s.families.size()+1
		sim.s.families.append({"id":id,"name":"Casa antigua","color":"a1b3a5","leader":0,"status":"deposed"})
	check(sim._government_slot_available(),"A long chronicle can reuse an extinct government house")
	var family_count=sim.s.families.size();sim.renounce_crown()
	check(sim.s.exiled and sim.s.families.size()==family_count and sim.validate(sim.s),"Another peaceful government change stays bounded at thirty houses")
	sim=fresh()
	# Firefighters must walk to a real burning building and act there.
	var site=sim.s.buildings[1]
	check(Society.ignite(sim,int(site.id)),"Completed structures can catch fire")
	var firefighter=sim.s.agents[4];sim.assign_job(int(firefighter.id),"Bombero");firefighter.energy=100;firefighter.hunger=0
	sim._decide(firefighter)
	check(firefighter.task=="Apagar" and not firefighter.path.is_empty(),"Firefighter plans a route to the incident")
	for i in range(260):sim.advance_movement(0.1)
	check(sim.s.society.fires.is_empty(),"On-site fire crew extinguishes the fire")
	check(Society.ignite(sim,int(site.id)),"A later independent fire can occur")
	for i in range(10):Society.month(sim)
	check(Society.building(sim,int(site.id)).is_empty(),"Uncontrolled fire can destroy the structure")
	# Justice distinguishes a report, evidence gathering, judgment and release.
	sim=fresh();var suspect=sim.s.agents[4];var victim=sim.s.agents[5];var officer=sim.s.agents[6]
	var food=float(sim.s.resources.food)
	var case=Society.report_crime(sim,int(suspect.id),int(victim.id))
	check(not case.is_empty() and sim.s.resources.food==food-2 and suspect.carry.food==2,"A theft transfers existing food instead of creating supplies")
	check(Society.decide_case(sim,int(case.id),"sentence").begins_with("Faltan"),"A report alone cannot justify custody")
	officer.role="Vigilante";officer.x=suspect.x;officer.y=suspect.y;officer.task="Investigar caso"
	for i in range(65):Society.work(sim,officer,0.5)
	check(case.evidence>=70 and case.status=="open","Investigation gathers evidence without automatically convicting")
	check(Society.decide_case(sim,int(case.id),"sentence").begins_with("No hay"),"A sentence requires available prison capacity")
	sim.s.era=3;sim.generate_building("prison",31,21,1)
	check(Society.decide_case(sim,int(case.id),"sentence")=="Resolución anotada.","A supported judgment creates a three-month sentence")
	sim._decide(suspect)
	check(suspect.task=="Reclusión" and not Society.detained(sim,int(suspect.id)).is_empty(),"A sentenced worker goes to custody and stops normal work")
	var restored=Sim.new();check(restored.restore(JSON.parse_string(JSON.stringify(sim.s))) and not Society.detained(restored,int(suspect.id)).is_empty(),"Custody and evidence survive a save roundtrip")
	for i in range(3):Society.month(sim)
	check(case.status=="closed" and Society.detained(sim,int(suspect.id)).is_empty(),"A completed sentence releases the resident")
	var healer=officer;healer.role="Sanador";healer.task="Cuidar";healer.x=victim.x;healer.y=victim.y;victim.health=50
	food=float(sim.s.resources.food);Society.work(sim,healer,1)
	check(victim.health>50 and sim.s.resources.food<food,"Treatment improves health and consumes actual provisions")
	sim.s.civilization.wildlife["1"]=50;suspect.task="Cazar";var carried=float(suspect.carry.food);Society.work(sim,suspect,1)
	check(suspect.carry.food>carried and sim.s.civilization.wildlife["1"]<50,"Hunting produces food while depleting local wildlife")
	suspect.role="Cazador";sim.s.civilization.wildlife["1"]=0
	var hunting=false
	for option in Society.options(sim,suspect):
		if option.task=="Cazar":hunting=true
	check(not hunting,"Hunters fall back to other jobs when wildlife is depleted")
	# Independent clans can fight without declaring war on the player.
	sim=fresh();var frontier=Frontiers.pair(sim,2,3);frontier.opinion=-70;frontier.grievance=60;sim.s.month=30
	sim.stock_for(2).food=300;sim.stock_for(3).food=200
	for a in sim.s.agents:
		if a.house==2 and a.role=="Guardián":a.skills[2]=12
	var stock_before=float(sim.stock_for(2).food)
	# A clan can be stronger but unable to deploy a field army.
	var guards=[]
	for a in sim.s.agents:
		if a.house==2 and a.role=="Guardián":guards.append(a)
	for i in range(1,guards.size()):guards[i].health=40
	var battles_before=sim.s.stats.battles
	Frontiers.month(sim)
	check(frontier.status=="peace" and sim.s.stats.battles==battles_before and sim.stock_for(2).food==stock_before,"An aborted rival deployment cannot count as a war or spend supplies")
	for a in guards:a.health=100
	Frontiers.month(sim)
	check(sim.s.stats.battles==battles_before+1,"Only a successful deployment increments rival war statistics")
	check(frontier.status=="war" and sim.relation(2).status=="peace" and sim.relation(3).status=="peace","Rival war does not drag the player into conflict")
	check(sim.stock_for(2).food<stock_before,"Rival mobilization pays for actual troops")
	var attackers=[]
	for a in sim.s.agents:
		if a.house==2 and int(a.raid)==3:attackers.append(a)
	check(attackers.size()>=2,"An independent campaign mobilizes multiple existing soldiers")
	var a2={};var a3={}
	for a in sim.s.agents:
		if a.house==2:a2=a
		if a.house==3:a3=a
	check(sim._enemies(a2,a3),"Combat recognizes enemy relations between independent clans")
	restored=Sim.new();restored.restore(JSON.parse_string(JSON.stringify(sim.s)))
	var deployed=0
	for a in restored.s.agents:
		if a.house==2 and int(a.raid)==3:deployed+=1
	check(deployed>=2,"Independent campaign targets survive loading")
	sim.relation(2).status="war";sim.relation(2).strategy.peace_offer=true;sim.peace(2)
	check(int(attackers[0].raid)==3,"Peace with the player preserves a separate rival campaign")
	var target=sim.home(3)
	for a in attackers:a.x=target.x;a.y=target.y
	for a in sim.s.agents:
		if a.house==3 and a.role=="Guardián":a.morale=0
	for i in range(50):Frontiers.tick(sim,1)
	check(frontier.status=="vassal" and int(frontier.overlord)==2,"Sustained occupation yields an independent tribute agreement")
	var recipient=float(sim.stock_for(2).food);var sender=float(sim.stock_for(3).food);Frontiers.month(sim)
	check(sim.stock_for(2).food==recipient+2 and sim.stock_for(3).food==sender-2,"Tribute transfers resources between the two rival stocks")
	var bad=sim.s.duplicate(true);bad.society.fires=[{"building":1,"house":999,"heat":30,"age":0}]
	check(not sim.validate(bad),"Invalid service references are rejected")
	bad=sim.s.duplicate(true);bad.frontiers[0].status="invalid"
	check(not sim.validate(bad),"Malformed rival diplomacy is rejected")
	bad=sim.s.duplicate(true);bad.civilization.projects="bad"
	check(not sim.validate(bad),"Malformed long-term research is rejected")
	var legacy=fresh().s.duplicate(true)
	for key in ["civilization","society","frontiers","game_over","game_over_reason","regent"]:legacy.erase(key)
	check(restored.restore(legacy) and restored.s.civilization.projects==0 and restored.s.society.fires.is_empty(),"Alpha 0.10 saves migrate without resetting the settlement")
	var path="user://tests/alpha11_%d.json" % Time.get_ticks_usec()
	check(Save.save_state(sim,path) and Save.load_state(restored,path),"Extended systems pass validated disk persistence")
	for suffix in ["",".tmp",".bak",".bak2",".bak.tmp",".bak2.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("TERRANTI_ALPHA11_DONE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
