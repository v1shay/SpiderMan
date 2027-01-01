extends "res://../tools/arm_strike_test.gd"
## Exercise the people controller in Training with the original roof fixture,
## fitted hero, both animated body rigs and the ordinary impact pipeline.
const People = preload("res://combat/review_people.gd")
const Reviewed = preload("res://combat/review_gs.gd")
const Brand = preload("res://combat/review_b.gd")
const Webs = preload("res://combat/review_web.gd")

func run() -> void:
	var floor_body := _box(Vector3(-3174.,56.30,-3344.),Vector3(20.,1.,20.))
	await physics_frame
	var saved := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		_brand(1./hz)
		await _automatic(1./hz)
		await _iron(1./hz)
		for id in People.CUES:
			await _eligibility(id)
			for scenario in ["hit","stop","sever","outside","displaced"]:
				await _route(id,scenario,1./hz)
		await _route("I23","dodge",1./hz)
		await _route("B13","focus",1./hz)
	Engine.physics_ticks_per_second = saved
	floor_body.free()
	print("Reviewed people 60/120 Hz completed with %d failures"%failures)
	quit(1 if failures else 0)

# Confirm each fitted extension can intersect a live guard. Use Hard radii
# with the target in close for aerial moves, outside melee for pull openers.
func _brand(dt: float) -> void:
	var roof = _link_roof()
	roof.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	roof.easy = false
	var hero: Striker = roof.body.hero
	var who: Partner = roof.targets[0]
	var web := Webs.new()
	check(Brand.DATA.keys() == ["B01","B02","B10","B11","B12","B13","B14","B18"],"only assigned Brand attacks")
	for id in Brand.DATA:
		if id == "B13": continue
		var profile: Dictionary = Brand.DATA[id]
		var cues: Array = profile.get("web",[])
		roof.body.position = roof.SITE
		roof.forward = Vector3.BACK
		who.position = roof.SITE+Vector3.BACK*(3.5 if id in ["B11","B12"] else .65)
		Reviewed.play(hero,id,roof.forward)
		check(web.begin(roof,who,cues),id+" begin casts")
		var hits := {}
		var previous := {}
		var visible := {}
		for tick in ceili(hero.player.current_animation_length/dt)+1:
			var at := tick*dt
			if tick: hero.player.advance(dt)
			if not web.step(roof,at,dt):
				check(false,id+" broke line at "+str(at))
				break
			web.draw()
			for line in web._lines.values():
				if line.patch.visible: visible[line.cue] = true
			for beat in profile.beats:
				var limb: String = beat[1]
				var tip := hero.joint(limb)
				var start: Vector3 = previous.get(beat[0],tip)
				if not hits.has(beat[0]) and at >= beat[0]-.035 and at <= beat[0]+.075:
					var skip := Hitbox.intent(tip.y-who.position.y,at-beat[0])
					var size: float = roof._strike_radius(limb)
					var joint := hero.joint(limb.replace("Hand","ForeArm").replace("Foot","Leg"))
					if Hitbox.sweep(who.rig,start,tip,size,skip) >= 0 or Hitbox.sweep(who.rig,joint,tip,size,skip) >= 0:
						hits[beat[0]] = true
				previous[beat[0]] = tip
		check(hits.size() == profile.beats.size(),id+" fitted strikes "+str(hits.keys()))
		check(visible.size() == cues.size() and web._lines.is_empty(),id+" all casts visible then released")
		check(who.hits == 0 and who.mark == 0.,id+" automatic casts leave manual T alone")
		web.clear()
	roof.free()

func _group(id: String):
	var roof = _link_roof()
	roof.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_add_partner(roof,roof.SITE+Vector3(1.8,0.,1.45))
	if id == "I19":
		roof.body.grounded = false
		roof.body.position.y += 1.7
		roof.targets[0].position.y += 1.7
		roof.targets[0].state = "fall"
	return roof

func _eligibility(id: String) -> void:
	var roof = _group(id)
	var who = roof.targets[0]
	var other = roof.targets.pop_back()
	var people := People.new()
	await physics_frame
	check(not people.can_start(roof,who,id),id+" single target")
	roof.targets.append(other)
	check(people.can_start(roof,who,id),id+" valid pair")
	roof.web = roof.Web.LINE
	check(not people.can_start(roof,who,id),id+" no theft of manual T")
	roof.web = roof.Web.NONE
	other.set_heavy(true)
	_add_partner(roof,roof.SITE+Vector3(-1.8,0.,1.45))
	check(people.can_start(roof,who,id),id+" find a light partner in a mixed group")
	roof.targets.pop_back().free()
	other.set_heavy(false)
	for person in [who,other]:
		person.set_heavy(true)
		check(not people.can_start(roof,who,id),id+" planted heavy")
		person.set_heavy(false)
		person.bound = .5
		check(not people.can_start(roof,who,id),id+" bound")
		person.bound = 0.
		person.dead = true
		check(not people.can_start(roof,who,id),id+" defeated")
		person.dead = false
	other.state = "lie"
	check(not people.can_start(roof,who,id),id+" down on roof")
	other.state = "guard"
	if id == "I19":
		roof.body.grounded = true
		check(not people.can_start(roof,who,id),id+" requires air")
		roof.body.grounded = false
	var wall := _box(roof.SITE+Vector3(0.,2.,.65),Vector3(4.,5.,.12))
	await physics_frame
	check(not people.begin(roof,who,id),id+" blocked sight")
	wall.free()
	var ceiling := _box(roof.body.position+Vector3.UP*2.1,Vector3(7.,.15,7.))
	await physics_frame
	check(not people.can_start(roof,who,id),id+" blocked arc")
	ceiling.free()
	for actor in [who,other,roof.body]: actor.position.z += 8.5
	check(not people.can_start(roof,who,id),id+" roof edge")
	roof.free()

func _route(id: String, scenario: String, dt: float) -> void:
	var roof = _group(id)
	var people := People.new()
	var who = roof.targets[0]
	var other = roof.targets[1]
	var hero = roof.body.hero
	var label := id+" "+scenario
	var cue: Dictionary = People.CUES[id]
	var wall: StaticBody3D
	roof.victim = who
	roof.forward = Vector3.BACK
	roof.move = id
	roof.rate = Rhythm.COMBAT_RATE
	roof.sequence.begin(3,"standing",who,0.)
	if id == "B13":
		roof.place = "finish"
		who.armed = false
		who.broken = 2.5
		roof.finish.focus = 50
		check(roof.finish.commit(who,"Collision"),label+" reserve")
	Reviewed.play(hero,id,roof.forward,false,roof.rate)
	await physics_frame
	check(people.begin(roof,who,id),label+" begin")
	var paired := false
	var peak := 0.
	var released := false
	for tick in range(1,ceili((cue.hit/30.+.08)/(dt*roof.rate))):
		var age: float = tick*dt*roof.rate
		hero.player.advance(dt)
		if not released and age*30. >= cue.hit-2:
			released = true
			match scenario:
				"stop": people.clear()
				"outside": other.hit(3,Vector3.ZERO,"light",Hitbox.BODY,"Jab")
				"displaced": other.position.x += 1.
				"sever": wall = _box(roof.body.position+Vector3(0.,1.,1.25),Vector3(6.,7.,.15))
				"dodge": who.position.x -= 2.
				"focus": roof.finish.focus = 49
		if not people.step(roof,age,dt):
			check(scenario != "hit" and released,label+" interrupted at "+str(age))
			break
		people.draw()
		peak = maxf(peak,other.position.y-other.home.y)
		if roof.auto_strands.all(func(line): return line.segment.size() == 2):
			paired = true
			for i in 2:
				var line = roof.auto_strands[i]
				check(line.segment[0].is_equal_approx(hero.wrist_position(i==0)),label+" wrist")
				if age*30. >= maxf(cue.left[1],cue.right[1]):
					var patch = line.get_node("ReviewPatch")
					check(patch.visible and line.segment[1].is_equal_approx(patch.global_position),label+" moving attachment")
		if age*30. < cue.hit:
			check(who.hits == 0 and other.hits == 0,label+" no premature damage")
	check(paired and peak > .65,label+" both strands and lift")
	if scenario == "hit" and id == "I23":
		check(who.position.distance_to(other.position) > .5,label+" separate positions at impact")
	if scenario == "hit":
		check(who.hits == 1 and other.hits == 1,label+" one hit each")
		check(roof.total == who.last_damage+other.last_damage and roof.chain == 2,label+" totals")
		check(who.dead == (id == "B13") and roof.finish.focus == 0,label+" takedown only on finish")
		check(other.last_contact.get("move") == "Collision",label+" real collision")
	else:
		check(who.hits == 0 and other.hits == int(scenario == "outside"),label+" no queued hit")
	people.clear()
	check(not who.gripping and not other.gripping,label+" released both")
	for line in roof.auto_strands:
		check(line.segment.is_empty() and not line.get_node("ReviewPatch").visible,label+" lines cleared")
	if wall: wall.free()
	roof.free()

# Exercise the actual automatic finish, including the long break window
# and recovery. The ordinary Collision move remains the heavy fallback.
func _automatic(dt: float) -> void:
	for scenario in ["hit","cancel","heavy"]:
		var roof = _group("B13")
		var who = roof.targets[0]
		var other = roof.targets[1]
		who.armed = false
		who.broken = 2.5
		other.set_heavy(scenario == "heavy")
		roof.finish.focus = 50
		await physics_frame
		roof.finish.reserve(who)
		check(roof._start_finish(),"reserve group finish")
		if scenario == "heavy":
			check(roof.move == "Swing kick","ineligible partner preserves existing finish")
			roof.free()
			continue
		check(roof.move == "B13","automatic B13")
		for tick in ceili(5./dt):
			roof._physics_process(dt)
			if scenario == "cancel" and roof.age > 2.9: roof.cancel()
			if not roof.move: break
		check(not roof.move and not other.gripping and not who.gripping,"release after "+scenario)
		check(who.hits == int(scenario == "hit") and other.hits == who.hits,"automatic one each "+scenario)
		check(roof.finish.focus == (0 if scenario == "hit" else 50),"automatic focus "+scenario)
		roof.free()

func _iron(dt: float) -> void:
	var kit := _scene(Harness.STYLES[0])
	for id in ["I19","I23"]:
		for swap in [false,true]:
			var roof = _equipped(kit,0)
			var who = roof.targets[0]
			roof.review_trial = preload("res://combat/review_trial.gd").new("iron")
			_add_partner(roof,roof.SITE+Vector3(1.8,0.,1.45))
			var other = roof.targets[1]
			if id == "I19":
				roof.body.grounded = false
				roof.body.position.y += 1.7
				who.position.y += 1.7
				who.state = "fall"
				roof.air.partner = who
			else:
				roof.link_target = who
				roof.combo_left = .8
				roof.last_strike = "Cross"
			await physics_frame
			_press_r(roof,395 if id == "I19" else 550)
			roof._physics_process(dt)
			check(roof.move == id,id+" R selection "+roof.move)
			for tick in ceili(4./dt):
				if swap and roof.age >= .76: roof.body.harness.generation += 1
				roof._physics_process(dt)
				if not roof.move: break
			check(not roof.move and not who.gripping and not other.gripping,id+" R cleanup")
			check(who.hits == int(not swap) and other.hits == who.hits,id+" R hits swap "+str(swap))
			for silk in roof.auto_strands: check(silk.segment.is_empty(),id+" R line cleanup")
			roof.free()
