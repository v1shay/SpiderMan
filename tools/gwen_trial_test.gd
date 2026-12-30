extends "res://../tools/rooftop_test.gd"
const Trial = preload("res://combat/gwen_trial.gd")

func key(roof, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	roof.handle(event)
	event.pressed = false
	roof.handle(event)

func run() -> void:
	var deck := _box(Vector3(-3174.,56.30,-3344.),Vector3(40.,1.,40.))
	await physics_frame
	var saved := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await _trial(Trial.new(),1./hz)
	Engine.physics_ticks_per_second = saved
	deck.free()
	quit(1 if failures else 0)

func _trial(trial: Trial,dt: float) -> void:
	var roof = _moving_roof()
	check(not roof.gwen_trial and not roof.throwables.heave_only,"trial defaults off")
	roof.gwen_trial = trial
	roof.throwables.heave_only = true
	roof.targets[0].stun(20.)
	key(roof,KEY_6)
	check(not trial.expanded,"checklist collapses")
	key(roof,KEY_6)
	for action in [KEY_T,KEY_U]:
		key(roof,action)
		check(not roof.pending and not roof.move,"no other web animations")
	for action in Trial.POSES:
		key(roof,KEY_7)
		check(roof.move == "Review","preview "+action)
		for tick in ceili(2./dt):
			_air_tick(roof,dt)
			if not roof.move: break
		check(trial.latest == Moves.TAKES[action][0],"seen "+action)
		check(not roof.move and not roof.targets[0].hits,"preview releases without damage")
	roof.throwables.enter()
	await physics_frame
	_air_tick(roof,dt)
	check(not roof.throwables.chosen_mesh(),"no grounded Wield")
	roof.body.grounded = false
	roof.body.velocity.y = 7.2
	check(roof.try_quick_throw() and roof.object_action == "Web heave","air F")
	for tick in ceili(.25/dt): _air_tick(roof,dt)
	check(trial.latest == "G18","G18 tracked")
	roof.cancel()
	roof.free()
	for action in ["Sweep","Rising kick","Windmill","Wheel rush","Web descent","Silk spiral","Jump snap","Air scissors","Vault kick","Cartwheel kick","Inverted finish"]:
		roof = _moving_roof()
		roof.gwen_trial = trial
		roof.throwables.heave_only = true
		var who: Partner = roof.targets[0]
		who.stun(6.)
		roof.melee_web._random.seed = 7
		await physics_frame
		match action:
			"Web descent","Silk spiral":
				roof.body.grounded = false
				roof.body.position.y += 1.05
				who.position.z += 4.
				who.previous = who.position
				_press_r(roof,60 if action == "Web descent" else 340)
			"Jump snap","Air scissors","Vault kick":
				roof.body.grounded = false
				roof.body.position.y += .4
				roof.body.velocity.y = 6.
				_press_r(roof,{"Jump snap":60,"Air scissors":340,"Vault kick":170}[action])
			"Cartwheel kick":
				key(roof,KEY_A)
				key(roof,KEY_A)
			"Inverted finish":
				roof.finish.focus = 50
				who.broken = 2.5
				roof.finish.reserve(who)
			_: _press_r(roof,[60,180,340,510][Trial.GROUND.find(action)])
		for tick in ceili(5./dt):
			_air_tick(roof,dt)
			if not tick: check(roof.move == action,"chosen "+action+" got "+roof.move)
			if not roof.move: break
		check(trial.latest == Moves.TAKES[action][0],"seen "+action)
		check(not roof.move and not roof.sequence.remaining,"no mixed follow-ups "+action)
		if action != "Cartwheel kick": check(who.hits > 0,"confirmed "+action)
		roof.free()
	for id in Moves.GWEN.get_animation_list(): check(trial.seen.has(String(id)),"missing "+id)
	print("Trial ",trial.seen.keys()," failures ",failures)
