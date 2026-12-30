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
	_perfect_dodge()
	_impact_clock()
	_recovery_counter()
	_launch_chord()
	_pursuit_failure()
	_air_exchange()
	await _air_physics()
	_crew_roles()
	_earned_finish()
	_finish_contact()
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
		arena.body.velocity = Vector3.ZERO
		arena.body.grounded = true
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
			seq.current = "Triple wheel"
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
	for row in [[0,60,"Sling strike"],[1,119,"Uppercut"],[1,120,"Swing kick"],[1,500,"Swing kick"],[2,0,"Sweep"]]:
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
		if row[2] == "Uppercut":
			for tick in 50:
				roof._physics_process(DT)
				if roof.air.partner: break
			check(roof.air.partner == who and not roof.tether and not roof.body.grounded,"manual uppercut releases the line and follows")
		if row[1] >= 500: check(not roof.sequence.remaining.is_empty(), "Full swing kick links")
		if row[0] == 2: check(roof.rhythm.stamina >= 85., "earned sweep no debit")
		roof.free()

func _perfect_dodge() -> void:
	for hz in [60,120]:
		var dt: float = 1./hz
		for scenario in ["live","departure","buffered","early","late","distant","cancel","bullet","lost"]:
			var roof = _link_roof()
			var who: Partner = roof.targets[0]
			who.squad = roof.squad
			_tap(roof,KEY_D)
			_tap(roof,KEY_D)
			roof._physics_process(dt)
			check(roof.body.combat_dodging,"double tap starts a dodge")
			who._start_strike("Front kick")
			who.strike_age = .39
			check(is_inf(roof.incoming_melee(who)),"no second warning while evading")
			var at: Vector3 = roof.SITE+Vector3.UP
			var time: float = {"early":.04,"late":.261,"live":.05}.get(scenario,.15)
			roof.age = time
			if scenario == "buffered":
				time = .26
				roof.age = time
				_press_r(roof,50)
			if scenario == "departure": roof.body.position += Vector3.RIGHT*.82
			if scenario == "distant": who.position.z += 4.
			who.strike_age = .54-dt*who.actor.speed_scale
			who.tip = at
			if scenario == "bullet": roof.hurt("bullet",50,Vector3.FORWARD,at,who)
			else: who._swing(dt,roof.body.position-who.position)
			var perfect: bool = scenario in ["live","departure","buffered","cancel","lost"]
			check(roof.finish.focus == (20 if perfect else 0) and who.structure == (35 if perfect else 60), "evade reward "+scenario)
			if perfect:
				check(not roof.perfect_evade(who,at,at,.46,true) and who.struck_player,"consume evade once")
				check(roof.health.health == 100. and roof.cinematic.elapsed == 0.,"perfect dodge slowdown")
			if scenario == "early": check(roof.health.health == 89.,"exposed startup")
			if scenario == "lost": who.position.x += 5.
			if scenario == "cancel": roof.interrupt_sequence("jump")
			for tick in hz*2:
				roof._physics_process(dt)
				if who.hits: break
			if scenario in ["live","departure","buffered"]:
				check(who.hits == 1 and roof.victim == who and roof.move == "Slip counter" and who.last_contact.move == roof.move,"automatic swept return "+scenario)
			else: check(who.hits == 0,"no free return "+scenario)
			roof.free()

func _impact_clock() -> void:
	var initial := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		var dt: float = 1./hz
		var clock = preload("res://combat/impact_time.gd").new()
		for row in [["dodge",.25,.65,0.],["launch",.25,.65,.2],["impact",.18,.9,.45],
				["break",.18,.9,0.],["throw",.18,.9,.45],["slam",.18,.9,.45],["finish",.10,1.2,.75]]:
			clock.reset()
			var kind: String = row[0]
			check(clock.trigger(kind) and not clock.trigger(kind),kind+" cannot restart")
			for tick in roundi(row[2]*hz):
				check(clock.tick(dt) > 0.,kind+" never freezes")
				if tick+1 == roundi(.1*hz):
					check(is_equal_approx(clock.scale,row[1]) and is_equal_approx(clock.push,row[3]),kind+" plateau")
			check(clock.scale == 1. and clock.push == 0.,kind+" restored")
		clock.reset()
		check(clock.trigger("launch"),"launch starts")
		for tick in roundi(.3*hz): clock.tick(dt)
		check(clock.trigger("finish") and is_equal_approx(clock.scale,.25),"finish supersedes smoothly")
		for tick in roundi(2.5*hz)-1:
			clock.tick(dt)
			if tick == 0: check(clock.scale < .25 and clock.scale > .1,"finish ramps from launch")
			if tick+1 == roundi(.1*hz): check(not clock.trigger("finish"),"no second finish")
		check(not clock.trigger(),"cooldown follows the finish")
		clock.tick(dt)
		check(clock.trigger(),"cooldown expires")
		for miss in [false,true]:
			var roof = _link_roof()
			if miss: roof.targets[0].position += Vector3.RIGHT*8.
			_press_r(roof,300 if miss else 50)
			for tick in hz: roof._physics_process(dt)
			check((roof.targets[0].hits == 0) == miss and roof.cinematic.elapsed >= clock.COOLDOWN
				and roof.body.combat_push == 0.,"miss and routine Light leave time and camera alone")
			roof.free()
	Engine.physics_ticks_per_second = initial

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
					if roof.move in ["Drive","Sling strike","Reel catch"]: break
				if scenario == "mark": who.mark = 0.
				if scenario == "reel_strike": check(roof.move == "Reel catch","T T R paid reel strike")
			"jump": roof.interrupt_sequence("jump")
			"dodge":
				_tap(roof,KEY_D)
				_tap(roof,KEY_D)
		for tick in 15: roof._physics_process(DT)
		if scenario == "buffer": check(roof.move == "Sweep" and roof.rhythm.stamina == 100.,"longer sweep suffix wins")
		elif scenario != "reel_strike":
			check(who.hits == 1 and not roof.sweep_target and roof.move not in ["Sweep","Drive","Sling strike"],"no stale manual strike "+scenario)
		roof.free()

func _launch_chord() -> void:
	for delay in [-1,0,16,80,81,999]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		_tap(roof,KEY_W)
		if delay == -1:
			_key(roof,KEY_R,true)
			roof.rhythm.pressed_at -= 60
			_key(roof,KEY_W,true)
			_key(roof,KEY_R,false)
		else:
			_key(roof,KEY_W,true)
			if delay > 0: roof._physics_process(.016)
			roof.combat_time = delay*.001
			if delay != 999: _press_r(roof,60)
		roof._physics_process(DT)
		if delay <= 80:
			check(roof.level == 0 and roof.rhythm.stamina == 95. and not roof.body.combat_dodging,"one launch debit %d"%delay)
			for i in 60:
				roof._physics_process(DT)
				if who.hits: break
			check(who.hits == 1 and roof.air.partner == who and not roof.body.grounded,"W W + R launch %d"%delay)
		else:
			check(roof.body.combat_dodging and not who.hits,"plain or late W W keeps its roll %d"%delay)
		roof.free()

func _pursuit_failure() -> void:
	for failure in ["clearance","miss","defeat","resist","interrupt"]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		match failure:
			"clearance": roof.body.follow_clear = false
			"defeat": who.health = 1.
			"resist": who.memory[Rhythm.key(KEY_W,0,false)] = 1
		_press_r(roof,60,KEY_W)
		roof._physics_process(DT)
		if failure == "defeat":
			_press_r(roof,60)
			_add_partner(roof,who.position+Vector3.BACK*.35)
		if failure == "miss": who.position.x += 5.
		if failure == "interrupt": roof.hurt("light",1,Vector3.RIGHT,who.chest(),who)
		for tick in 60:
			roof._physics_process(DT)
			if who.hits: break
		check(roof.body.grounded and not roof.air.partner,"no follow after "+failure)
		if failure == "defeat":
			for tick in 100: roof._physics_process(DT)
			check(not roof.pending and roof.rotation_bank.turn == 1 and not roof.targets[0].hits,"no stale R retarget after lethal launch")
		if failure == "clearance":
			roof.body.follow_clear = true
			roof.combat_time += .721
			check(not roof.try_follow_launch(),"pursuit expired")
			roof.combat_time -= .001
			check(roof.try_follow_launch() and not roof.body.grounded and roof.body.velocity.y > 0.,"voluntary pursuit inclusive")
			check(not roof.try_follow_launch(),"pursuit spent once")
		roof.free()

func _air_exchange() -> void:
	for direction in [KEY_W,0]:
		var roof = _link_roof()
		var who: Partner = roof.targets[0]
		if not direction:
			# A neutral heavy can draw a launcher from the standing rotation.
			for take in Catalog.candidates("close",2):
				if take != "Inverted pair": roof.rotation_bank.pick("close",2,[take],[])
		_press_r(roof,60 if direction else 340,direction)
		roof._physics_process(DT)
		var launch: String = roof.move
		_press_r(roof,60)
		for tick in 160:
			roof._physics_process(DT)
			if who.velocity.y > 0.: break
		check(not roof.body.grounded and who.velocity.y > 0. and roof.body.velocity.y == who.velocity.y and roof.air.partner == who,"rise together "+launch)
		check(roof.move == launch and roof.age > 0. and roof.pending == KEY_R and not roof.air.launch_target,"retain clip and buffered R "+launch)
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

# Exercise the actual moving capsules. Traversal still integrates during
# hitstop, whereas only the struck opponent is held in place.
func _air_tick(roof, dt: float, held := false) -> void:
	var body: LinkPlayer = roof.body
	if not body.grounded:
		var local_dt := dt*body.combat_scale
		var eased := minf(local_dt,body.combat_float)
		body.combat_float -= eased
		body.velocity.y -= 20.8*(local_dt-.55*eased)
		if held:
			body._move_intent = Vector3.BACK
			body.velocity.z = move_toward(body.velocity.z,5.,17.*local_dt)
		var time_scale := local_dt/body.get_physics_process_delta_time()
		body.velocity *= time_scale
		body.move_and_slide()
		body.velocity /= time_scale
		body.grounded = body.is_on_floor()
	roof._physics_process(dt)

func _moving_roof():
	var roof = _link_roof()
	roof.body.add_capsule()
	roof.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	roof.targets[0].mobile = true
	return roof

func _air_physics() -> void:
	var old_hz := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		var dt: float = 1./hz
		var deck: StaticBody3D
		for heavy in [false,true]:
			for held in [false,true]:
				var roof = _moving_roof()
				if not deck:
					deck = _box(roof.SITE-Vector3.UP*.5,Vector3(45.,1.,45.))
					await physics_frame
				var who: Partner = roof.targets[0]
				who.set_heavy(heavy)
				roof.easy = not held
				_press_r(roof,60,KEY_W)
				var hits := 0
				var web_hits := 0
				var max_gap := 0.
				var moves := []
				for tick in hz*7:
					if tick%roundi(hz/6.) == 5: _press_r(roof,60)
					var before := who.hits
					_air_tick(roof,dt,held)
					if roof.move and not roof.age:
						moves.append(roof.move)
						if not roof.body.grounded: check(roof.move in Catalog.AIRBORNE,"pursuit "+roof.move)
					if before and roof.body.grounded: break
					if before and who.hits > before and not who.is_on_floor() and who.last_damage > 0:
						hits += 1
						if roof.place == "air_reel": web_hits += 1
					if before and not hits: max_gap = maxf(max_gap,absf(roof.body.position.y-who.position.y))
					if hits >= 8: break
				var label := "%d Hz heavy=%s held=%s hits=%d %s"%[hz,heavy,held,hits,moves]
				check(hits >= 5 and web_hits > 0 and max_gap < 1.2,"sustained quick R "+label)
				roof.free()
		_air_automatic(hz)
		_bounce_link(hz)
		_air_switch(hz)
		await _air_reel(hz)
		deck.free()
		await physics_frame
		var exposed = _moving_roof()
		var falling: Partner = exposed.targets[0]
		exposed.body.position.y += 3.
		exposed.body.grounded = false
		falling.position.y += 3.
		falling.velocity.y = 1.
		falling.state = "fall"
		exposed.air.pursue(falling,exposed.body,true)
		_press_r(exposed,60,KEY_S)
		for tick in hz:
			_air_tick(exposed,dt)
			if falling.hits: break
		check(falling.hits == 1 and falling.velocity.y < 0. and not falling.ground_bounce and not exposed.air.falling,"no rebound or automatic descent over a drop")
		exposed.free()
	Engine.physics_ticks_per_second = old_hz

func _air_automatic(hz: int) -> void:
	for route in [0,1]:
		var roof = _moving_roof()
		var who: Partner = roof.targets[0]
		# Exercise both earned extensions without paying for another R.
		roof.sequence.bags[str(Links.AIR)] = [route]
		_press_r(roof,60,KEY_W)
		var bonus := ""
		var gap := 0.
		var followed := false
		for tick in hz*5:
			if tick == roundi(hz*.35): _press_r(roof,60)
			var before := who.hits
			_air_tick(roof,1./hz)
			if roof.sequence.automatic:
				if who.hits > before:
					bonus = roof.move
					check(roof.sequence.remaining.is_empty() and who.velocity.y > 0. and roof.body.velocity.y > 0.,"no automatic slam after "+bonus)
					_press_r(roof,60)
				if bonus: gap = maxf(gap,who.position.distance_to(roof.body.position))
			elif bonus and who.hits > before:
				followed = not roof.body.grounded and not who.is_on_floor()
				break
		check(bonus == Links.AIR[route][0][0] and gap < 2. and followed and not who.ground_bounce,"earned aerial continuation %d Hz %s gap %.2f hits %d"%[hz,bonus,gap,who.hits])
		roof.free()

func _bounce_link(hz: int) -> void:
	for interrupt in [false,true]:
		var roof = _moving_roof()
		var who: Partner = roof.targets[0]
		var bounces := 0
		var follow := false
		var second := false
		var cancelled := false
		_press_r(roof,60,KEY_W)
		for tick in hz*5:
			if tick == roundi(hz*.35): _press_r(roof,60,KEY_S)
			var armed := who.ground_bounce
			_air_tick(roof,1./hz)
			if roof.place == "air_slam": check(roof.move in Catalog.AIRBORNE,"pursuit slam "+roof.move)
			if who.ground_bounce and interrupt:
				roof.interrupt_sequence("jump")
				cancelled = true
			if armed and who.is_on_floor() and who.velocity.y > 0.:
				bounces += 1
				check(roof.air.rebound_left > 0.,"real floor rebound opens R")
				_press_r(roof,60)
			if who.hits == 3 and not follow:
				follow = not roof.body.grounded and not who.is_on_floor()
				_press_r(roof,60,KEY_S)
			if who.hits == 4 and roof.place == "air_slam": second = true
			if (cancelled or second) and who.is_on_floor() and who.velocity.y <= 0.: break
		if interrupt: check(cancelled and not bounces and not who.ground_bounce,"cancel pending slam")
		else: check(bounces == 1 and follow and second and not who.ground_bounce,"one rebound and linked strike %d Hz hits=%d bounces=%d"%[hz,who.hits,bounces])
		roof.free()

func _air_reel(hz: int) -> void:
	for scenario in ["light","heavy","covered"]:
		var roof = _moving_roof()
		var who: Partner = roof.targets[0]
		who.set_heavy(scenario == "heavy")
		who.position += Vector3(0.,3.,1.55)
		who.state = "fall"
		who.velocity.y = 2.
		roof.body.position.y += 3.
		roof.body.grounded = false
		roof.air.pursue(who,roof.body,true)
		_press_r(roof,60)
		_air_tick(roof,1./hz)
		check(roof.place == "air_reel" and not roof.melee_web.attached,"drifting partner requests a web")
		var wall: StaticBody3D
		if scenario == "covered":
			wall = _box(roof.SITE+Vector3(0.,3.,1.4),Vector3(3.,6.,.2))
			await physics_frame
		var caught := false
		var from: Vector3 = roof.body.position if who.heavy else who.position
		for tick in hz:
			_air_tick(roof,1./hz)
			caught = caught or roof.melee_web.attached
			var now: Vector3 = roof.body.position if who.heavy else who.position
			if not caught: check(absf(now.z-from.z)<.01,"no pull before catch")
			if who.hits or not roof.move: break
		if wall:
			check(not caught and not who.hits,"cover breaks the aerial line")
			wall.free()
		else:
			var to: Vector3 = roof.body.position if who.heavy else who.position
			check(caught and who.hits == 1 and absf(to.z-from.z)>1. and roof.body.position.distance_to(who.position) <= 1.4,"air reel closes to real contact "+scenario)
		roof.free()

func _air_switch(hz: int) -> void:
	for rising in [false,true]:
		var roof = _moving_roof()
		var old: Partner = roof.targets[0]
		old.position = roof.SITE+Vector3.RIGHT*1.3
		_add_partner(roof,roof.SITE+Vector3.BACK*5.)
		var who: Partner = roof.targets[1]
		who.mobile = true
		var flying: Partner = who if rising else old
		flying.position.y += 2.6
		flying.state = "fall"
		flying.velocity.y = 2.
		flying.air_hold = .8
		if not rising:
			roof.body.position.y += 2.6
			roof.body.grounded = false
			roof.air.pursue(old,roof.body,true)
		var start: Vector3 = roof.body.position
		var attached := false
		_press_r(roof,60)
		for tick in hz:
			_air_tick(roof,1./hz)
			if roof.melee_web.attached and roof.melee_web.target == who: attached = true
			if not attached: check(absf(roof.body.position.z-start.z)<.01,"no zip before wrist catch")
			if who.hits: break
		check(attached and who.hits == 1 and not old.hits and roof.body.position.distance_to(who.position) <= 1.4,"target switch rising=%s %d Hz place=%s"%[rising,hz,roof.place])
		check(roof.move in Catalog.AIRBORNE,"cross-target strike "+roof.move)
		check(roof.air.partner == (who if rising else null),"release previous pursuit on switch")
		roof.free()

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
	check(not roof.environment.pair_contact(gunner,other,5) and other.health == 160. and other.state == "react" and other.last_contact.move == "Collision", "one physical stagger")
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
	roof._count_down(DT,DT)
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
	check(finish.focus == 40 and who.structure == 55,"break restores and each earning channel counts")
	finish.focus = 50
	check(finish.offer(who) == "","focus alone")
	_tap(arena,KEY_Q)
	check(not arena.pending and not arena.move,"Q leaves combat idle")
	arena.free()
	for scenario in ["normal","heavy","lost","hurt","pause","jump","expired"]:
		var roof = _link_roof()
		var target: Partner = roof.targets[0]
		if scenario == "heavy": target.set_heavy(true)
		target.disarm()
		for i in 4: roof.finish.reward(target,false,false,true,0.,25)
		if scenario == "normal":
			roof.health.grace = .25
			var prior := target.state
			target.state = "fall"
			target.position.y += 1.
			check(roof.finish.offer(target).is_empty(),"no automatic finisher during free fall")
			target.position.y -= 1.
			target.state = prior
		check(roof.finish.focus == 80 and roof.finish.offer(target) != "","earned opening "+scenario)
		roof.finish.reserve(target)
		roof._physics_process(DT)
		check(roof.finish.target == target and roof.place == "finish","automatic finisher "+scenario)
		match scenario:
			"lost": target.position += Vector3.RIGHT*4.
			"hurt": roof.hurt("light",1,Vector3.RIGHT,target.chest(),target)
			"pause": roof.body.paused = true
			"jump": roof.interrupt_sequence("jump")
			"expired": target.broken = .001
		var peak := 0.
		for tick in 125:
			roof._physics_process(DT)
			peak = maxf(peak,roof.body.combat_push)
		if scenario in ["normal","heavy"]:
			check(target.dead and roof.finish.focus == 30 and target.hits == (2 if scenario == "heavy" else 1),"physical finish and debit "+scenario)
			check(peak > .14,"camera push "+scenario)
		else:
			check(not target.dead and roof.finish.focus == 80 and peak == 0.,"no late finish "+scenario)
		check(roof.rhythm.ultimate == 0. and roof.body.combat_push == 0.,"Barrage independent and restored camera")
		roof.free()

func _finish_contact() -> void:
	# No preloaded resources. Alternating quick and medium strikes should
	# earn the break before an ordinary opponent runs out of health.
	var fight = _link_roof()
	var enemy: Partner = fight.targets[0]
	enemy.disarm()
	var reached := false
	for ms in [60,180,60,180]:
		var turn: int = fight.rotation_bank.turn
		_press_r(fight,ms)
		for tick in 150:
			fight._physics_process(DT)
			if fight.place == "finish": reached = true
			if reached or (fight.rotation_bank.turn > turn and fight.contact and fight.beat+1 == Moves.hit_count(fight.move)): break
	for tick in 180:
		fight._physics_process(DT)
		if fight.place == "finish": reached = true
		if enemy.dead: break
	check(reached and enemy.dead and fight.finish.focus < 50,"varied R earns and confirms an automatic finish from zero")
	fight.free()
	for scenario in ["automatic","interrupt player","interrupt target","steer","quick tap"]:
		var roof = _link_roof()
		var target: Partner = roof.targets[0]
		target.disarm()
		target.set_heavy(true)
		target.structure = 5
		roof.finish.focus = 50
		_press_r(roof,60)
		for tick in 75:
			roof._physics_process(DT)
			if roof.finish.pending: break
		check(roof.finish.pending == target and not roof.finish.target,"strike reserves the broken opponent")
		if scenario == "steer": roof.body._move_intent = Vector3.FORWARD
		if scenario == "quick tap": _press_r(roof,60)
		for tick in 90:
			roof._physics_process(DT)
			if roof.finish.first_hit: break
		if scenario == "steer":
			check(target.hits == 2 and not roof.finish.target and not roof.finish.pending,"moving away declines the opening")
		else:
			check(roof.finish.first_hit and roof.finish.focus == 50 and not target.dead,"two real hits required")
			if scenario.begins_with("interrupt"):
				_add_partner(roof,target.position+Vector3.RIGHT)
				var third: Partner = roof.targets[1]
				third.strike = "Jab"
				if scenario == "interrupt player":
					roof.hurt("light",8,Vector3.RIGHT,roof.body.position+Vector3.UP,third)
					check(roof.health.last_contact.move == "Jab" and roof.health.busy(),"new hit owns the player")
				else:
					third.previous = target.position
					third.position = target.position
					roof.environment.pair_contact(third,target,123)
					check(target.last_contact.move == "Collision","outside collision owns the victim")
				check(not roof.finish.target and not roof.move and not roof.freeze,"no pending second hit")
		for tick in 90: roof._physics_process(DT)
		var completed: bool = scenario in ["automatic","quick tap"]
		check(target.dead == completed and roof.finish.focus == (0 if completed else 50),"automatic finish confirmation "+scenario)
		check(not roof.pending and roof.rotation_bank.turn == (1 if scenario == "steer" else 2),"one attempt per opening")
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
	check(other.state == "react" and other.last_contact.move == "Collision" and roof.environment.throws.is_empty(),"held line throw staggers only at contact")
	roof.free()
	roof = _link_roof()
	_key(roof,KEY_H,true)
	_tap(roof,KEY_U)
	check(roof.pending == KEY_U,"H never prevents Barrage")
	_key(roof,KEY_H,false)
	roof._physics_process(DT)
	_key(roof,KEY_H,true)
	check(roof.move == "Barrage","H leaves Barrage alone")
	var wrists := []
	for tick in 180:
		var before: int = roof.pulse
		roof._physics_process(DT)
		if roof.pulse > before: wrists.append(roof.body.hero.current)
		if not roof.move: break
	check(wrists == ["training_Twip","training_Twip_left","training_Twip","training_Twip_left","training_Twip","training_Twip_left"], "six alternating wrist casts")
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
	_tap(roof,KEY_A)
	_tap(roof,KEY_A)
	roof._physics_process(DT)
	roof.age = .10
	who.strike = "Jab"
	var hand: Vector3 = roof.body.position + Vector3.UP
	check(roof.perfect_evade(who,hand,hand,.46,true),"perfect dodge after strike")
	for i in 145:
		roof._physics_process(DT)
		if roof.sequence.automatic: break
	check(roof.sequence.automatic,"a dodge counter can earn the second clean contact")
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
