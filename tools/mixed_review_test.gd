extends "res://../tools/arm_strike_test.gd"
## Normal game, no checklist override. Check unavailable U and all sides of
## the player using the same fitted hero, kits, target capsules and web sweeps.
const Trial = preload("res://combat/review_trial.gd")
const Reviewed = preload("res://combat/review_gs.gd")

func run() -> void:
	var floor_body := _box(Vector3(-3174.,56.30,-3344.),Vector3(40.,1.,40.))
	await physics_frame
	var hz := roundi(1./root.get_process_delta_time())
	Engine.physics_ticks_per_second = hz
	var dt := 1./hz
	for id in ["B19","B03","H11","H12","H35","H36","P14","P17","P22"]:
		check(not Reviewed.BANK.has_animation(id) and not Trial.ROUTES.has(id) and not Moves.TAKES.has(id),"cut "+id)
	check(not Moves.TAKES.has("Vaulting fist") and Moves.TAKES.has("H21"),"retire only the short vault")
	check(Moves.TAKES.P12[3] < 3.16 and Moves.impact_time("P12",3) < Moves.TAKES.P12[3],"trim after final heel")
	_web_rotation()
	var scene := _scene("alabaster")
	for mode in ["ring","interrupt","swap","single","front","air","unequipped","lost","wall","close","disperse"]:
		await _volley(scene,mode,dt)
	_contexts(dt)
	_rotation()
	_arm_rotation(scene,dt)
	_air_arm_rotation(scene)
	floor_body.free()
	print("Mixed play ",hz," Hz completed with ",failures," failures")
	quit(1 if failures else 0)

func _volley(scene, mode: String, dt: float) -> void:
	var a = _link_roof() if mode == "unequipped" else _equipped(scene,0)
	a.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var at: Vector3 = a.body.position
	a.targets[0].position = at+Vector3.BACK*(1.15 if mode == "close" else 3.)
	if mode == "front":
		_add_partner(a,at+Vector3(1.,0.,3.))
	elif mode != "single":
		for dir in [Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT]: _add_partner(a,at+dir*3.)
	if mode == "air": a.body.grounded = false
	var wall: StaticBody3D
	if mode == "wall":
		wall = _box(at+Vector3(1.5,1.,0.),Vector3(.1,4.,2.))
		await physics_frame
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_U
	a.handle(event)
	if mode == "disperse":
		check(a.pending == KEY_U,"I26 buffered when surrounded")
		for i in range(1,a.targets.size()): a.targets[i].position += Vector3.RIGHT*15.
	a._physics_process(dt)
	if mode == "air":
		check(not a.pending and a.move != "Arm volley" and a.rhythm.ultimate == 0.,"air U is ignored")
		a.body.grounded = true
		a.handle(event)
		check(a.pending == KEY_U,"ground U buffered")
		a.body.grounded = false
		a.freeze = .1
		a._physics_process(dt)
		check(not a.pending and a.rhythm.ultimate == 0.,"takeoff discards queued U during hitstop")
		a.body.grounded = true
		a.freeze = 0.
		a._physics_process(dt)
		check(a.move != "Arm volley" and not a.rhythm.ultimate,"landing cannot fire cancelled U")
		a.free()
		return
	if mode in ["single","front","unequipped","disperse"]:
		check(not a.pending and not a.move and not a.rhythm.ultimate,mode+" no fallback or cooldown")
		check(not a.review.arms.take and a.review.volley.lanes.is_empty(),mode+" no arm or web effects")
		for target in a.targets: check(not target.hits and not target.bound,mode+" no hits")
		a.free()
		return
	check(a.move == "Arm volley" and a.rhythm.ultimate == 30.,mode+" U uses existing cooldown")
	check(a.review.arms.take == "I26" and a.body.hero.current == "training_I26",mode+" I26")
	var visible := false
	var damage := 0
	var stamps := {}
	for i in ceili(3./dt):
		a._physics_process(dt)
		a.review.draw()
		for silk in a.auto_strands:
			if silk.segment.size() == 2: visible = true
		if mode == "lost" and i == 0: a.targets[0].position += Vector3.BACK*10.
		if a.total != damage:
			damage = a.total
			stamps[snappedf(a.age,.001)] = damage
		if i == ceili(.25/dt):
			if mode == "interrupt": a.interrupt_sequence("dash")
			if mode == "swap": a.body.harness.generation += 1
		if not a.move: break
	print("U ",mode," ",stamps)
	check(visible and not a.move and not a.review.arms.kit and not a.review.volley.lanes and not a.caught,mode+" clean exit")
	for silk in a.auto_strands: check(silk.segment.is_empty(),mode+" no orphan strand")
	for i in a.targets.size():
		var target = a.targets[i]
		if mode in ["interrupt","swap"]:
			check(target.hits <= 1 and not target.bound,mode+" no late damage or restraint")
		elif (mode == "wall" and i == 3) or (mode == "lost" and i == 0):
			check(not target.hits and not target.bound,mode+" no phantom contact")
		else:
			var expected := 7 if mode == "close" and i == 0 else 6
			check(target.hits == expected and target.bound > 0.,mode+" victim "+str(i)+" hit "+str(target.hits))
	a.handle(event)
	check(not a.pending,mode+" cooldown enforced")
	a.free()
	if wall: wall.free()

func _contexts(dt: float) -> void:
	var a = _link_roof()
	a.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id in ["Combat_walk","B20_context","H38_context","H04_context"]:
		a.body.velocity = Vector3.RIGHT*6.
		a.body._move_intent = Vector3.RIGHT
		for tick in 5: a._hold_stance(dt)
		check(a.body.hero.current == "training_"+id,"combat run "+id)
		a.body._move_intent = Vector3.ZERO
		a.body.velocity = Vector3.ZERO
		a._hold_stance(dt)
	for id in ["Stance","P02_context"]:
		a.combo_left = .5
		a._hold_stance(dt)
		check(a.body.hero.current == "training_"+id,"guard "+id)
		a.combo_left = 0.
		a._hold_stance(dt)
	for id in ["Combat_landing","P03_context","P04_context"]:
		a.body.grounded = false
		for i in ceili(.2/dt): a._hold_stance(dt)
		a.body.grounded = true
		a._hold_stance(dt)
		check(a.body.hero.current == "training_"+id,"land "+id)
		a.cancel()
	for clear_index in 4:
		a.cleared = a.REMATCH
		a._hold_stance(dt)
		check(a.body.hero.current == "training_Power_pose","upright clear "+str(clear_index))
		a.cleared = 0.
		a.rhythm.charging = true
		a._hold_stance(dt)
		check(not a.stance and not a.targets[0].hits,"pose releases to R")
		a.rhythm.charging = false
	a.free()

func _rotation() -> void:
	var a = _link_roof()
	a.victim = a.targets[0]
	var played := {}
	for airborne in [false,true]:
		a.body.grounded = not airborne
		for tier in 4:
			a.level = tier
			for i in 24:
				var id: String = a.review.choose(a,airborne,false,0,false,false,"close")
				if id:
					played[id] = true
					a.rotation_bank.record_external(id)
	for id in ["B01","B02","H03","H14","H17","H29","H30"]: check(id in played,"mixed rotation "+id)
	a.free()

# Real neutral R requests without a trial override. Reset the guard and stamina
# between starts, keeping the same player's rotation and kit throughout.
func _arm_rotation(scene: PackedScene, dt: float) -> void:
	for ms in [60,180,390,520]:
		var a = _equipped(scene,0)
		a.body.add_capsule()
		var slams := []
		var played := []
		var iron := 0
		var arm_count := 0
		var rounds := 2 if ms == 390 else 1
		for i in 12*rounds:
			a.rhythm.stamina = 100.
			a.body.position = a.SITE
			a.body.velocity = Vector3.ZERO
			a.targets[0].reset()
			a.targets[0].actor.advance(0.)
			_press_r(a,ms)
			a._physics_process(dt)
			var move: String = a.move
			played.append(move)
			if a.review.arms.take:
				iron += 1
				arm_count += 1
				check(a.review.arms.valid(a),move+" mounted in mixed play")
				if move in ["I22","I28"]: slams.append(move)
				if ms == 60:
					check(move in ["I16","I17"] and a.rhythm.stamina == 95.,"Light keeps its cost and short thrust")
					var before: int = a.targets[0].hits
					for tick in ceili(1./dt):
						a._physics_process(dt)
						if not a.move: break
					check(a.targets[0].hits == before+1,move+" Light thrust hits once")
					check(not a.review.arms.kit and not a.body.harness.striking,move+" Light thrust folds")
			elif move in ArmStrikes.PATTERNS: arm_count += 1
			elif a.sequence.arm:
				# A Full reservation advances only when the linked kit deploys.
				for tick in ceili(1.5/dt):
					a._physics_process(dt)
					if a.move in ArmStrikes.PATTERNS: break
				check(a.move in ArmStrikes.PATTERNS,"Full deploys its reserved pattern")
				arm_count += 1
			a.cancel()
		print("Mixed neutral ",ms," ms ",played)
		check(arm_count == {60:4,180:8,390:9,520:9}[ms]*rounds,"arm frequency "+str(ms))
		if ms >= 300:
			var opener := "I02" if ms == 390 else "I14"
			check(iron == 7*rounds and played[0] == opener,"early and frequent Iron starts "+str(ms))
		if ms == 520: check(played.count("I13") >= 3,"frequent Full backflip")
		if ms == 390:
			check(slams.size() >= 3 and slams.slice(0,3) == ["I22","I28","I22"],"both slam cuts rotate "+str(slams))
			for j in range(1,played.size()):
				check(not (played[j-1] in ["I22","I28"] and played[j] in ["I22","I28"]),"space shared slam source")
		a.free()

func _air_arm_rotation(scene: PackedScene) -> void:
	var a = _equipped(scene,0)
	a.victim = a.targets[0]
	a.level = 2
	a.body.grounded = false
	a.body.position.y += 1.7
	a.victim.position.y += 1.7
	a.victim.state = "fall"
	a.air.partner = a.victim
	check(a.review.choose(a,true,false,0,false,false,"air") != "I19","single target skips I19")
	_add_partner(a,a.SITE+Vector3(1.8,0.,1.45))
	for i in 6:
		var move: String = a.review.choose(a,true,false,0,false,false,"air")
		check((move == "I19") == (i%3 != 2),"I19 on two of three eligible air pairs")
		if move: a.rotation_bank.record_external(move)
	a.free()

func _web_rotation() -> void:
	for row in [["B11",1,false],["B12",2,false],["H28",2,true],["B14",3,true],["P23",0,true]]:
		var a = _link_roof()
		a.victim = a.targets[0]
		a.level = row[1]
		a.body.grounded = not row[2]
		var seen := 0
		var last := ""
		for i in 24:
			var id: String = a.review.choose(a,row[2],false,0,false,false,"close")
			if id == row[0]:
				seen += 1
				check(last != id,"no consecutive "+id)
			if id: a.rotation_bank.record_external(id)
			last = id
		print("Web rotation ",row[0]," ",seen," / 24")
		check(seen >= 6,"frequent "+row[0])
		a.free()
