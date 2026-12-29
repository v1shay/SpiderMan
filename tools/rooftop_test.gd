extends "res://../tools/combat_test.gd"
## End-to-end input, contact and interruption checks on the fitted practice rig.
const DT := 1./60.

func run() -> void:
	_sequence_entry()
	_sequence_timing()
	_steer_and_cancel()
	print("Rooftop checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _sequence_entry() -> void:
	for ms in [119,120,299,300,499,500]:
		var roof = _link_roof()
		_press_r(roof, ms)
		roof._physics_process(DT)
		check(roof.level == Rhythm.tier(ms), "release %d" % ms)
		roof.free()
	var arena = _link_roof()
	arena.rotation_bank.random.seed = 7
	var routes := {}
	for run_index in 12:
		arena.cancel()
		arena.body.position = arena.SITE
		arena.targets[0].reset()
		arena.targets[0].position = arena.SITE + Vector3.BACK*1.25
		arena.targets[0].rotation.y = PI
		arena.targets[0].actor.advance(0.)
		arena.rhythm.stamina = 100.
		_press_r(arena,500)
		var starts := []
		for tick in 155:
			arena._physics_process(DT)
			if arena.move and arena.age == 0.:
				starts.append(arena.move)
				check(arena.rhythm.stamina >= 82., "only one Full payment")
			if tick == 0: check(arena.rhythm.stamina == 82., "Full costs 18")
			if not arena.move: break
		check(starts.size() <= 3, "bounded Full")
		if starts.size() >= 2: routes[starts[0]] = true
	check(routes.size() >= 4, "Full from neutral reaches four linked routes %s" % [routes])
	arena.free()

func _key(roof, code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	roof.handle(event)

func _tap(roof, code: int) -> void:
	_key(roof,code,true)
	_key(roof,code,false)

func _sequence_timing() -> void:
	var seq = preload("res://combat/sequence.gd").new()
	var partner := Partner.new()
	for error in [-.09,.12,-.091,.121]:
		check(seq.on_beat(error) == (absf(error) in [.09,.12]), "timing window %s"%error)
	for threshold in [2,3]:
		seq.clear()
		for index in threshold:
			seq.begin(0,"close",partner,index*.4)
			seq.current = "Flurry"
			seq.hit_at = index*.4
			for repeat in 3: seq.confirm(partner,true,threshold == 2,false)
			check(seq.remaining.is_empty() == (index < threshold-1), "one credit per action %d"%index)
		seq.next_step("close",partner)
		var left: int = seq.remaining.size()
		seq.confirm(partner,true,true,true)
		check(seq.remaining.size() == left, "no automatic recursion")
	seq.clear()
	seq.begin(0,"close",partner,0.)
	seq.hit_at = .25
	seq.confirm(partner,true,false,false)
	seq.begin(0,"close",partner,1.401)
	check(seq.count == 0,"expired hit")
	seq.confirm(partner,false,true,true)
	check(seq.remaining.is_empty(),"no blocked continuation")
	partner.free()

func _steer_and_cancel() -> void:
	for reason in ["jump","swing","dodge","hurt","pause","steer"]:
		var roof = _link_roof()
		roof.rotation_bank.random.seed = 7
		_press_r(roof,500)
		for tick in 60:
			roof._physics_process(DT)
			if roof.freeze > 0. and roof.sequence.confirmed: break
		var hits: int = roof.targets[0].hits
		check(hits > 0 and roof.freeze > 0., "hitstop before "+reason)
		if reason == "steer":
			_add_partner(roof,roof.body.position+Vector3.RIGHT*1.2)
			roof.body._move_intent = Vector3.RIGHT
			for tick in 40:
				roof._physics_process(DT)
				if roof.sequence.automatic: break
			check(roof.victim == roof.targets[1], "movement steers an automatic link")
		else:
			_press_r(roof,160)
			match reason:
				"dodge":
					_tap(roof,KEY_D)
					_tap(roof,KEY_D)
				"hurt": roof.hurt("light",2,Vector3.BACK,roof.body.position)
				"pause": roof.body.paused = true
				_: roof.interrupt_sequence(reason)
			for tick in 26: roof._physics_process(DT)
			check(roof.targets[0].hits == hits and roof.rhythm.stamina >= 82. and not roof.struck and not roof.pending and roof.sequence.remaining.is_empty(),"no late hit or debit on "+reason)
		roof.free()
