extends "res://../tools/combat_test.gd"
## End-to-end input, contact and interruption checks on the fitted practice rig.
const DT := 1./60.

func run() -> void:
	_sequence_entry()
	_sequence_timing()
	_steer_and_cancel()
	_two_taps()
	_manual_branches()
	_manual_priority()
	_charged_reels()
	_follow_through()
	_guard_contact()
	_tap_parry()
	_recovery_counter()
	_air_exchange()
	_crew_roles()
	_earned_finish()
	await _environment_actions()
	await _edge_rescue()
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

func _two_taps() -> void:
	for timing in ["queued","flying","freeze","cooldown","expired","covered"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		who.position.z += .8
		roof.focus = who
		_tap(roof,KEY_T)
		if timing == "queued": _tap(roof,KEY_T)
		for i in 42:
			roof._physics_process(DT)
			if timing == "flying" and roof.web == roof.Web.FLYING:
				_tap(roof,KEY_T)
				break
			if who.hits: break
		if timing in ["freeze","cooldown","expired","covered"]:
			if timing == "cooldown":
				for i in 8: roof._physics_process(DT)
			if timing == "expired":
				for i in 102: roof._physics_process(DT)
			if timing == "covered": who.bound = 1.
			_tap(roof,KEY_T)
		for tick in 12: roof._physics_process(DT)
		var valid: bool = timing not in ["expired","covered"]
		check((roof.web == roof.Web.PULLING) == valid, "reconnect "+timing)
		if valid: check(who.hits == 1 and who.pulled and who.last_damage == 5, "one paid shot "+timing)
		roof.free()

func _manual_branches() -> void:
	for row in [[0,60,"Wire drive"],[1,119,"Uppercut"],[1,120,"Swing kick"],[1,500,"Swing kick"],[2,0,"Sweep"]]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		for r in row[0]:
			_press_r(roof, 0 if r == 0 else 140)
			for tick in 62:
				roof._physics_process(DT)
				if not roof.pending and roof.contact and roof.freeze > 0. and roof.sequence.confirmed: break
		roof.focus = who
		_tap(roof,KEY_T)
		for tick in 72:
			roof._physics_process(DT)
			if who.mark > 0.: break
		if row[0] != 2: _press_r(roof,row[1])
		for tick in 56:
			roof._physics_process(DT)
			if roof.web == roof.Web.PULLING and who.pulled: who.stun(.65)
			if roof.move == row[2]: break
		check(roof.move == row[2], "manual %s got %s" % [row,roof.move])
		if row[1] >= 500: check(not roof.sequence.remaining.is_empty(), "Full swing kick links")
		if row[0] == 2: check(roof.rhythm.stamina >= 85., "earned sweep no debit")
		roof.free()

func _guard_contact() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	var guard = roof.guard
	_key(roof,KEY_H,true)
	guard.step(.15)
	roof.hurt("heavy",10,Vector3.FORWARD,who.chest(),who)
	check(roof.health.health == 100. and guard.counter_target() == who, "150ms parry identifies attacker")
	check(guard.resolve("light",who,1.) == "block","parry consumed once")
	guard.step(.60)
	check(not guard.counter_target(),"parry expires")
	guard.reset()
	guard.press()
	guard.step(.151)
	check(guard.resolve("heavy",who,1.) == "block" and guard.resolve("light",who,1.) == "block", "late guard stops two")
	check(guard.resolve("heavy",who,1.) == "hit", "third hit breaks guard")
	guard.step(.46)
	guard.press()
	check(not guard.active, "release required after exhaustion")
	guard.release()
	guard.press()
	check(guard.resolve("bullet",who,1.) == "hit" and guard.resolve("heavy",who,.49) == "hit","flank and bullets bypass guard")
	guard.step(.9)
	check(not guard.active and guard.locked > 0., "guard times out")
	guard.release()
	guard.press()
	check(not guard.active, "cannot guard during punish")
	roof.free()

func _tap_parry() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	var guard = roof.guard
	# Backpedalling can leave the last travel heading pointed away from the fight.
	roof.body.facing = Vector3.FORWARD
	who.strike = "Front kick"
	who.strike_age = .39
	who.actor.speed_scale = .88
	check(is_equal_approx(roof.incoming_melee(who),.09/.88),"parry warning uses the kick's contact lead and playback rate")
	who.struck_player = true
	check(is_inf(roof.incoming_melee(who)),"consumed strike has no warning")
	who.struck_player = false
	roof.body.camera.rotation.y = 0.
	check(is_inf(roof.incoming_melee(who)),"no frontal parry prompt for an attacker behind the camera aim")
	roof.body.camera.rotation.y = PI
	_key(roof,KEY_H,true)
	for tick in 3: guard.step(DT)
	_key(roof,KEY_H,false)
	for tick in 3: guard.step(DT)
	roof.hurt("heavy",11,Vector3.FORWARD,who.chest(),who)
	check(roof.health.health == 100. and guard.counter_target() == who and who.state == "stun","50ms tap parries a frontal kick at 100ms")
	check(not guard.active and not guard.held and guard.resolve("light",who,1.) == "hit","released tap covers one blow")
	_press_r(roof,60)
	check(roof.counter == who and roof.counter_move == "Turning palm","tap parry opens the same R counter")
	roof.free()
	roof = _link_roof()
	who = roof.targets[0]
	guard = roof.guard
	_tap(roof,KEY_H)
	guard.step(.10)
	_tap(roof,KEY_H)
	guard.step(.051)
	check(not guard.active and guard.resolve("heavy",who,1.) == "hit","tapping again cannot restart parry or grant a block")
	_tap(roof,KEY_H)
	guard.step(.15)
	check(guard.resolve("light",who,1.) == "parry","released tap includes 150ms boundary")
	guard.reset()
	_tap(roof,KEY_H)
	roof.interrupt_sequence("jump")
	check(not guard.active,"jump cancels a released tap")
	_tap(roof,KEY_H)
	_tap(roof,KEY_T)
	check(not guard.active and roof.pending == KEY_T,"web cast replaces tap guard")
	roof.free()

func _recovery_counter() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	who.velocity = Vector3.FORWARD*2.
	roof.health.state = "up"
	roof.health.clock = .201
	_press_r(roof)
	check(not roof.pending and roof.health.busy(),"early recovery cannot attack")
	roof.health.clock = .2
	_press_r(roof)
	roof._physics_process(DT)
	check(roof.move == "Leg sweep" and not roof.health.busy(),"recovery into a sweep")
	roof.health.state = "dead"
	check(not roof.health.try_recovery_counter(who),"a fatal hit cannot unlock recovery")
	roof.free()

func _manual_priority() -> void:
	for scenario in ["mark","tap","reel_strike","buffer","jump","dodge"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		roof.focus = who
		if scenario in ["buffer","jump","dodge"]:
			roof.inputs.push(KEY_R,0,0.)
			roof.inputs.push(KEY_R,0,0.)
		_tap(roof,KEY_T)
		roof._physics_process(DT)
		if scenario == "buffer": _press_r(roof)
		for tick in 30:
			roof._physics_process(DT)
			if who.hits: break
		match scenario:
			"reel_strike","mark","tap":
				if scenario == "reel_strike": _tap(roof,KEY_T)
				if scenario == "tap": who.mark = 0.
				_press_r(roof)
				for tick in 25:
					roof._physics_process(DT)
					if roof.move in ["Wire drive","Reel catch"]: break
				if scenario == "mark": who.mark = 0.
				if scenario == "reel_strike": check(roof.move == "Reel catch","T T R paid reel strike")
			"jump": roof.interrupt_sequence("jump")
			"dodge":
				_tap(roof,KEY_D)
				_tap(roof,KEY_D)
		for tick in 15: roof._physics_process(DT)
		if scenario == "buffer": check(roof.move == "Sweep" and roof.rhythm.stamina == 100.,"longer sweep suffix wins")
		elif scenario != "reel_strike":
			check(who.hits == 1 and not roof.sweep_target and roof.move not in ["Sweep","Wire drive"],"no stale manual strike "+scenario)
		roof.free()

func _air_exchange() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	roof.rotation_bank.pick("up",0,["Cross jab"],[])
	_press_r(roof,60,KEY_W)
	for tick in 60:
		roof._physics_process(DT)
		if who.hits: break
	check(who.velocity.y > 0. and roof.body.grounded, "uppercut launches opponent alone")
	roof.combat_time += .551
	check(not roof.try_follow_launch(),"pursuit expired")
	roof.combat_time -= .001
	check(roof.try_follow_launch() and not roof.body.grounded and roof.body.velocity.y > 0.,"voluntary pursuit inclusive")
	check(not roof.try_follow_launch(),"pursuit spent once")
	roof.free()
	for direction in [KEY_A,KEY_D,KEY_S,0]:
		var air = AirCombat.new()
		air.direction = direction
		var push: Vector3 = air.redirect(Vector3.FORWARD)
		match direction:
			KEY_A: check(push.x < 0.,"redirect left")
			KEY_D: check(push.x > 0.,"redirect right")
			KEY_S: check(push.y == -10.,"downward redirect")
			_: check(push.z < 0.,"throw forward")

func _crew_roles() -> void:
	var roof = _link_roof()
	check(roof.crew == 2,"default crew")
	var gunner: Partner = roof.targets[0]
	gunner.squad = roof.squad
	gunner.gun = "lock"
	roof.squad.shooter = gunner
	gunner.disarm()
	check(not gunner.armed and not gunner.rifle.visible and not roof.squad.shooter and gunner.gun == "", "disarm cancels lock")
	for tick in 60:
		check(gunner._choose(1.75) != "Rifle butt", "disarmed attack")
		gunner._shoot(DT,8.)
	check(roof.squad.bullets.is_empty() and gunner.gun == "", "no shots after disarm")
	_add_partner(roof,gunner.position+Vector3.RIGHT*2.)
	var other: Partner = roof.targets[1]
	other.previous = other.position
	gunner.previous = other.position-Vector3.RIGHT
	gunner.position = other.position+Vector3.RIGHT
	gunner.velocity = Vector3.RIGHT*10.
	check(roof.environment.pair_contact(gunner,other,5),"swept throw collision")
	check(not roof.environment.pair_contact(gunner,other,5) and other.health == 160. and other.state == "stun", "one physical stagger")
	roof.free()

func _edge_rescue() -> void:
	var roof = _link_roof()
	var deck := _box(roof.SITE-Vector3.UP*.5,Vector3(6.,1.,6.))
	_add_partner(roof,roof.SITE-Vector3.BACK*1.25)
	await physics_frame
	var pair: Array = roof.targets.duplicate()
	for i in 2:
		var who: Partner = pair[i]
		var side := Vector3.BACK if i == 0 else Vector3.FORWARD
		who.position = roof.SITE+side*2.95
		roof.rescue.track(who,who.position)
		check(not roof.rescue.catch_fall(who),"supported opponent stays active")
		who.position = roof.SITE+side*3.55-Vector3.UP*.85
		who.velocity = side*4.+Vector3.DOWN*4.
		who.dead = i == 1
		check(roof.rescue.catch_fall(who) and not roof.rescue.catch_fall(who), "one arrest for each opponent")
	roof._count_down(DT)
	check(roof.targets.is_empty() and roof.beaten.is_empty() and roof.cleared > 6.9, "rematch starts immediately")
	check(roof.rescue.entries.size() == 2,"two independent rescues")
	for tick in 30: roof.rescue.step(.01)
	for tick in 499: roof.rescue.step(.01)
	check(roof.rescue.entries.size() == 2 and pair[0].visible and pair[1].visible, "visible 4.99 seconds after arrest")
	roof.rescue.step(.01)
	check(roof.rescue.entries.is_empty() and pair[0].is_queued_for_deletion(), "removed at five seconds")
	roof._clear_crew()
	roof.free()
	deck.free()

func _earned_finish() -> void:
	var arena = _link_roof()
	var who: Partner = arena.targets[0]
	var finish = arena.finish
	for input in 11: finish.reward(who,false,false,false,0.,5)
	check(finish.offer(who) == "" and finish.focus == 0,"repeated untimed R cannot finish")
	finish.reward(who,false,false,false,0.,5)
	check(finish.offer(who) == "" and who.broken > 0.,"break alone")
	finish.step(2.5)
	finish.reward(who,true,true,false,8.,5)
	check(finish.focus == 20 and who.structure == 55,"break restores and each earning channel counts")
	finish.focus = 50
	check(finish.offer(who) == "","focus alone")
	_tap(arena,KEY_Q)
	check(arena.body.claims == 0,"Q alone swings")
	arena.free()
	for scenario in ["normal","heavy","lost","hurt","pause","jump","expired"]:
		var roof = _link_roof()
		var target: Partner = roof.targets[0]
		if scenario == "heavy": target.set_heavy(true)
		target.disarm()
		for i in 4: roof.finish.reward(target,false,false,true,0.,25)
		if scenario == "normal": roof.health.grace = .25
		check(roof.finish.candidate() == target and roof.finish.focus == 80 and roof.finish.offer(target) != "","earned prompt "+scenario)
		_tap(roof,KEY_H)
		_tap(roof,KEY_Q)
		check(not roof.body.claims and not roof.finish.target,"Q after released H belongs to traversal")
		_key(roof,KEY_H,true)
		_key(roof,KEY_Q,true)
		check(roof.body.claims == 1 and roof.finish.target == target,"finisher claims one Q")
		_key(roof,KEY_Q if scenario == "heavy" else KEY_H,false)
		_key(roof,KEY_H if scenario == "heavy" else KEY_Q,false)
		match scenario:
			"lost": target.position += Vector3.RIGHT*4.
			"hurt": roof.hurt("light",1,Vector3.RIGHT,target.chest(),target)
			"pause": roof.body.paused = true
			"jump": roof.interrupt_sequence("jump")
			"expired": target.broken = .001
		var peak := 0.
		for tick in 85:
			roof._physics_process(DT)
			peak = maxf(peak,roof.body.combat_push)
		if scenario in ["normal","heavy"]:
			check(target.dead and roof.finish.focus == 30 and target.hits == (2 if scenario == "heavy" else 1),"physical finish and debit "+scenario)
			check(peak > .14,"camera push "+scenario)
		else:
			check(not target.dead and roof.finish.focus == 80 and peak == 0.,"no late finish "+scenario)
		check(roof.rhythm.ultimate == 0. and roof.body.combat_push == 0.,"Barrage independent and restored camera")
		roof.free()

func _environment_actions() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	var floor_body := _box(roof.SITE-Vector3.UP*.5,Vector3(12.,1.,12.))
	var wall := _box(roof.SITE+Vector3(.45,1.,0.),Vector3(.2,2.,4.))
	roof.body.add_capsule()
	await physics_frame
	var motion := Vector3(.08,0.,.14)
	who.position = roof.SITE-Vector3.RIGHT*2.
	check(roof.environment.rebound(motion) and roof.body.velocity.x < 0.,"oblique capsule wall contact rebounds")
	wall.free()
	roof.free()
	roof = _link_roof()
	who = roof.targets[0]
	var high := _box(roof.SITE+Vector3(0.,4.29,0.),Vector3(4.,1.,4.))
	await physics_frame
	roof.rescue.track(who,roof.SITE+Vector3(0.,4.79,1.9))
	who.position = roof.SITE+Vector3(0.,3.9,2.5)
	who.velocity = Vector3.DOWN*3.
	check(not roof.rescue.catch_fall(who),"lower playable slab prevents false rescue")
	who.position = roof.SITE+Vector3.BACK*2.5
	roof.rescue.track(who,who.position)
	check(absf(roof.rescue.supported[who].y-roof.SITE.y)<.01,"reacquire lower deck")
	high.free()
	floor_body.free()
	roof.free()
	roof = _link_roof()
	who = roof.targets[0]
	_held_line(roof)
	_press_r(roof,60,KEY_A)
	for tick in 70:
		roof._physics_process(DT)
		if roof.web == roof.Web.PULLING and who.pulled: who.stun(.65)
		if who.hits > 0: break
	check(who.hits == 1 and roof.environment.throws.has(who),"ground throw registers for physical collision")
	_add_partner(roof,who.position+who.velocity.normalized()*1.2)
	var other: Partner = roof.targets[1]
	other.previous = other.position
	who.previous = who.position
	who.position += who.velocity*.2
	roof.environment.step(DT)
	check(other.state == "stun" and roof.environment.throws.is_empty(),"held line throw staggers only at contact")
	roof.free()
	roof = _link_roof()
	_key(roof,KEY_H,true)
	_tap(roof,KEY_U)
	check(not roof.pending,"held guard excludes Barrage")
	_key(roof,KEY_H,false)
	_tap(roof,KEY_U)
	roof._physics_process(DT)
	_key(roof,KEY_H,true)
	check(roof.move == "Barrage" and not roof.guard.active,"Barrage excludes parry")
	roof.free()

func _charged_reels() -> void:
	for heavy in [false,true]:
		for ms in [180,500]:
			var roof = _link_roof()
			var who: Partner = roof.targets[0]
			who.set_heavy(heavy)
			roof.focus = who
			_tap(roof,KEY_T)
			_tap(roof,KEY_T)
			for tick in 40:
				roof._physics_process(DT)
				if roof.move == "Yank": break
			_key(roof,KEY_R,true)
			if not heavy: who.stun(.9)
			for tick in ceili(ms*.06): roof._step_web(DT)
			check(roof.tether == who and roof.web == roof.Web.PULLING,"reel holds through charge %d"%ms)
			roof.rhythm.pressed_at -= ms
			_key(roof,KEY_R,false)
			for tick in 10:
				roof._physics_process(DT)
				if roof.victim: break
			check(roof.victim == who and roof.move == "Reel catch" and roof.manual_branch == "reel_strike","T T held R retains the target")
			roof.free()
	for fail in ["miss","bound"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		roof.focus = who
		_tap(roof,KEY_T)
		for tick in 40:
			roof._physics_process(DT)
			if roof.web == roof.Web.FLYING: break
		_key(roof,KEY_R,true)
		if fail == "miss":
			who.position += Vector3.RIGHT*3.
			roof.cast_point = roof.launch_point+Vector3.UP*3.
		else: who.bound = 1.
		roof._strike_web()
		if fail == "miss": check(not who.hits,"the wrist ray actually missed")
		_key(roof,KEY_R,false)
		check(not roof.pending and not roof.rhythm.charging and roof.rhythm.stamina == 100., "failed cast discards held R "+fail)
		roof.free()
	var arena = _link_roof()
	arena.inputs.push(KEY_R,0,0.)
	arena.inputs.push(KEY_R,0,0.)
	arena.focus = arena.targets[0]
	_tap(arena,KEY_T)
	for tick in 30:
		arena._physics_process(DT)
		if arena.sweep_target: break
	check(arena.sweep_target != null,"earned sweep pending during freeze")
	_press_r(arena,180)
	for tick in 14: arena._physics_process(DT)
	check(arena.move != "Sweep" and not arena.sweep_target and arena.rhythm.stamina == 90., "a fresh R overrides an unstarted sweep")
	arena.free()

func _follow_through() -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	_press_r(roof,60)
	for i in 55:
		roof._physics_process(DT)
		if roof.sequence.count: break
	check(roof.sequence.count == 1,"first strike credit")
	_key(roof,KEY_H,true)
	roof.hurt("heavy",10,Vector3.FORWARD,who.chest(),who)
	_key(roof,KEY_H,false)
	_press_r(roof,60)
	for i in 55:
		roof._physics_process(DT)
		if roof.sequence.automatic: break
	check(roof.sequence.automatic,"a parry counter can earn the second clean contact")
	roof.free()
	var arena = _link_roof()
	arena.targets[0].position = arena.SITE+Vector3.BACK
	arena.focus = arena.targets[0]
	_add_partner(arena,arena.SITE+Vector3.RIGHT*2.5)
	arena.body._move_intent = Vector3.RIGHT
	check(arena._link_opponent(arena.targets[0]) == arena.targets[1],"steering outranks a nearer reticle target")
	arena.free()
	var seq = preload("res://combat/sequence.gd").new()
	var target := Partner.new()
	target.state = "fall"
	seq.begin(2,"close",target,0.)
	seq.current = "Palm slam"
	seq.count = 1
	seq.confirm(target,true,true,true)
	check(seq.next_step("down",target) == "Floor press","low extension fits a clean knockdown")
	target.free()
