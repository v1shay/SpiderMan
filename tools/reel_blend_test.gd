extends "res://../tools/rooftop_test.gd"
## Use input edges and real moving bodies, including key-up during projectile flight.
func run() -> void:
	var hz := Engine.physics_ticks_per_second
	var floor_body := _box(Vector3(-3174.,55.82,-3344.),Vector3(80.,2.,80.))
	await physics_frame
	for rate_hz in [60,120]:
		Engine.physics_ticks_per_second = rate_hz
		for heavy in [false,true]:
			for action in ["release","early","queued","override","blocked","cancel","tap"]:
				await _reel(heavy,action,1./rate_hz)
	Engine.physics_ticks_per_second = hz
	floor_body.free()
	print("Reel blend checks completed with %d failures"%failures)
	quit(1 if failures else 0)

func _reel(heavy: bool, action: String, dt: float) -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	var gap := 18. if action == "early" else 8.
	who.position = roof.SITE+Vector3.BACK*gap
	who.home = who.position
	who.mobile = not heavy
	who.set_heavy(heavy)
	who.stun(4.)
	roof.body.add_capsule()
	roof.body.hero.actor.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	await physics_frame
	roof.focus = who
	_key(roof,KEY_T,true)
	# The fixture drives key-up explicitly because key events do not hold
	# the global hardware state across physics frames.
	if action in ["release","queued"]:
		roof._request()
		for tick in ceili(.4/dt):
			if roof.move: roof._advance(dt)
			roof._step_web(dt)
			if roof.web == roof.Web.LINE: break
		check(roof.web == roof.Web.LINE,"held shot attached")
	roof.web_pressed_at -= 340 if action != "tap" else 40
	_key(roof,KEY_T,false)
	if action == "queued": _press_r(roof,180,KEY_D if not heavy else 0)
	var barrier: StaticBody3D
	var start := 0.
	var overlap := 0.
	var name := ""
	var contact_gap := INF
	var debit := 0.
	for tick in ceili(2.3/dt):
		var before: float = roof.rhythm.stamina
		roof._physics_process(dt)
		debit += maxf(0.,before-roof.rhythm.stamina)
		var distance: float = who.position.distance_to(roof.body.position)
		if roof.reel_attack and not roof.connected:
			if not name:
				name = roof.move
				start = distance
				if action == "cancel": roof.cancel()
				elif action == "blocked":
					barrier = _box(who.position.lerp(roof.body.position,.5)+Vector3.UP,Vector3(4.,2.,.1))
					await physics_frame
			if distance > Target.REEL_REACH and roof.age > 0.: overlap += dt
		if action == "override" and roof.auto_reel_pending:
			_press_r(roof,180,KEY_D if not heavy else 0)
		if who.hits > 1:
			contact_gap = distance
			break
	var label := "%s heavy=%s hz=%d "%[action,heavy,roundi(1./dt)]
	if action in ["cancel","blocked","tap"]:
		check(who.hits == 1 and not roof.tether and not roof.pending,label+"no phantom attack")
		if action == "tap": check(name.is_empty() and debit == 0.,label+"shot only")
		else: check(start > 2.,label+"interrupted in motion")
	else:
		print(label,name," start ",start," overlap ",overlap," impact gap ",contact_gap)
		check(start > 2. and overlap > .035,label+"attack winds up before arrival")
		check(who.hits == 2 and contact_gap <= Target.REEL_REACH and not roof.tether,label+"real contact releases the line")
		check(is_equal_approx(debit,10. if action in ["queued","override"] else 5.),label+"one paid strike")
		if action in ["queued","override"] and not heavy: check(roof.place == "throw",label+"directional R wins")
	if barrier: barrier.free()
	roof.free()
