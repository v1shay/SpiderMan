extends "res://../tools/rooftop_test.gd"

func run() -> void:
	var old := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		for scenario in ["open","two","lethal","wall","no_floor","removed","cancel","dodge","new_input"]:
			await _crowd(hz,scenario)
	Engine.physics_ticks_per_second = old
	print("Full crowd checks completed with %d failures"%failures)
	quit(1 if failures else 0)

func _crowd(hz: int, scenario: String) -> void:
	var roof = _link_roof()
	roof.rotation_bank.random.seed = 7
	roof.body.add_capsule()
	var floor_body: StaticBody3D
	if scenario != "no_floor": floor_body = _box(roof.SITE-Vector3.UP,Vector3(32.,2.,32.))
	var wall: StaticBody3D
	if scenario == "wall": wall = _box(roof.SITE+Vector3(-1.5,1.,2.5),Vector3(9.,2.,.12))
	_add_partner(roof,roof.SITE+Vector3(-3.,0.,4.))
	if scenario == "open": _add_partner(roof,roof.SITE+Vector3(3.,0.,4.))
	var crew: Array = roof.targets.duplicate()
	if scenario == "lethal": crew[0].health = 1
	roof.focus = crew[0]
	await physics_frame
	_press_r(roof,500)
	var spent := 0.
	var traveled := false
	var starts := []
	for tick in 6*hz:
		# Traversal orients the suit from the current combat heading.
		var heading: Vector3 = roof.body.hero.training_heading
		if heading: roof.body.hero.rotation.y = atan2(heading.x,heading.z)
		var before: float = roof.rhythm.stamina
		roof._physics_process(1./hz)
		spent += maxf(0.,before-roof.rhythm.stamina)
		if roof.move and roof.age == 0. and (starts.is_empty() or starts.back() != roof.move): starts.append(roof.move)
		if roof.sequence.automatic and roof.melee_web.waiting and roof.melee_web.attached and not traveled:
			traveled = true
			match scenario:
				"removed": crew[1].dead = true
				"cancel": roof.interrupt_sequence("jump")
				"dodge":
					_tap(roof,KEY_D)
					_tap(roof,KEY_D)
				"new_input": _press_r(roof)
		if tick > hz/2 and not roof.move and roof.sequence.remaining.is_empty() and not roof.pending: break
	var hits := crew.map(func(w):return w.hits)
	var label := "%d %s %s %s" % [hz,scenario,starts,hits]
	print(label)
	check(hits[0] > 0,label+" opener")
	if scenario in ["open","two","lethal"]:
		check(traveled and hits.all(func(n):return n>0),label+" reaches crew")
	else:
		check(hits[1] == 0,label+" no remote hit")
		check(traveled == (scenario not in ["wall","no_floor"]),label+" interruption during travel")
	if scenario != "new_input": check(is_equal_approx(spent,18.),label+" single debit")
	check(not roof.melee_web.waiting and not roof.sequence.remaining,label+" cleared")
	roof.free()
	if floor_body: floor_body.free()
	if wall: wall.free()
