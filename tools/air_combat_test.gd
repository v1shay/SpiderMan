extends "res://../tools/rooftop_test.gd"
## Fitted airborne starts, including routes that bypass the ordinary selector.

func run() -> void:
	_fitted_contacts()
	_free_air()
	_manual_air()
	_tether_actions()
	_air_links()
	print("Air combat checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _fitted_contacts() -> void:
	var roof = _link_roof()
	var hero: Striker = roof.body.hero
	roof.body.grounded = false
	for mirror in [false,true]:
		roof.mirrored = mirror
		var attacks := []
		for name in Moves.TAKES:
			if Catalog.home(name) >= 0 or name in Moves.SPECIAL_ATTACKS or name in Moves.REVIEW_ACTIONS: attacks.append(name)
		var eligible: Dictionary = roof._eligible(attacks,"swing",0)
		check(eligible.size() == Catalog.AIRBORNE.size(),"only audited cuts in air")
		for name in Catalog.AIRBORNE:
			check(eligible.has(name),name+" available in air")
			var clip := hero.prepared.get_animation(Moves.prepare(hero,name,mirror))
			# Both web descents land before beat two. Ground contacts are
			# checked against the deck by gwen_actions_test.
			for beat in (1 if name in ["Web descent","Silk spiral"] else Moves.hit_count(name)):
				var pose := Moves.sample(hero,clip,Catalog.LIMBS,Moves.impact_time(name,beat))
				for limb in Catalog.LIMBS:
					check(pose[limb].origin.y > .24,name+" clears support at impact "+limb)
		for name in ["Jab","Lead snap","Uppercut","Reel catch","Drive","Palm slam","Sweep","Floor press","Sling strike"]:
			check(not eligible.has(name),"no planted "+name)
	roof.free()

func _free_air() -> void:
	for key in [0,KEY_W,KEY_S,KEY_A,KEY_D]:
		for ms in [60,160,340,500]:
			var roof = _link_roof()
			roof.body.grounded = false
			roof.targets[0].position.z += 20.
			_press_r(roof,ms,key)
			roof._physics_process(DT)
			check(roof.move in Catalog.AIRBORNE and not roof.victim,"free air %s %d" % [key,ms])
			roof.free()

func _manual_air() -> void:
	for row in [[[KEY_T],60,"strike"], [[KEY_T],500,"strike"], [[KEY_T,KEY_T],60,"reel_strike"],
			[[KEY_T,KEY_T],500,"reel_strike"], [[KEY_R,KEY_T],60,"uppercut"], [[KEY_R,KEY_T],160,"swing_kick"],
			[[KEY_R,KEY_T],500,"swing_kick"]]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		roof.body.grounded = false
		_held_line(roof)
		roof.cast_left = true
		for key in row[0]: roof.inputs.push(key,0,roof.combat_time)
		_press_r(roof,row[1])
		for tick in 60:
			roof._physics_process(DT)
			if who.hits: break
		var label := "manual %s %s %d" % [row[2],roof.move,row[1]]
		check(roof.move in Catalog.AIRBORNE and roof.manual_branch == row[2],label+" selection")
		check(who.hits == 1 and not roof.tether,label+" swept hit and release")
		if row[1] == 500:
			check(roof.sequence.remaining.size() == 1 and roof.sequence.remaining[0][0] in Catalog.AIRBORNE,label+" Full continuation")
		roof.free()

func _tether_actions() -> void:
	for heavy in [false,true]:
		for key in [KEY_A,KEY_D,KEY_S,KEY_W,0]:
			for ms in [60,500]:
				var roof = _link_roof()
				var who: Partner = roof.targets[0]
				who.set_heavy(heavy)
				roof.body.grounded = false
				_held_line(roof)
				_press_r(roof,ms,key)
				for tick in 48:
					roof._physics_process(DT)
					if who.hits: break
				var label := "air tether heavy=%s key=%d ms=%d %s" % [heavy,key,ms,roof.move]
				check(roof.move in Catalog.AIRBORNE and who.hits == 1,label)
				if ms == 500:
					check(roof.sequence.remaining.size() == 1 and roof.sequence.remaining[0][0] in Catalog.AIRBORNE,label+" follow-up")
				roof.free()

func _air_links() -> void:
	for route in Links.AIR:
		for step in route: check(step[0] in Catalog.AIRBORNE,"aerial route "+step[0])
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	_add_partner(roof,roof.SITE+Vector3.RIGHT*1.2)
	roof.body.grounded = false
	roof.body._move_intent = Vector3.RIGHT
	roof.sequence.begin(0,"close",who,0.)
	roof.sequence.confirmed = true
	roof.sequence.remaining = [["Haymaker","stand"]]
	roof._continue_sequence()
	check(roof.move in Catalog.AIRBORNE and roof.victim == roof.targets[1],"redirect an earned link after takeoff")
	roof.free()

	var arena = _link_roof()
	var marked: Partner = arena.targets[0]
	arena.body.grounded = false
	marked.broken = 2.
	arena.finish.focus = 50
	arena.finish.reserve(marked)
	check(arena.finish.pending == marked and not arena._start_finish() and not arena.move and arena.finish.focus == 50,"no standing finisher in air")
	marked.mark = 1.
	arena.tap_target = marked
	arena.tap_left = 1.
	arena.sweep_target = marked
	arena._start_sweep()
	check(arena.move in Catalog.AIRBORNE and arena.manual_branch == "sweep","R R T in air")
	arena.free()
