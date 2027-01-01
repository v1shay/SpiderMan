extends "res://../tools/combat_test.gd"
const Roof = preload("res://combat/training_roof.gd")

func run() -> void:
	var floor_body := _box(Vector3(-3174.,55.80,-3344.),Vector3(120.,2.,120.))
	await physics_frame
	var hz := roundi(1./root.get_process_delta_time())
	Engine.physics_ticks_per_second = hz
	var dt := 1./hz
	var attempted := {}
	var hits := {}
	for easy in [true,false]:
		for speed in [0.,3.5,-4.]:
			for distance in [1.4,5.,12.,19.,26.]:
				for height in [0.,3.]:
					var a = _link_roof()
					var player = a.body
					player.add_capsule()
					player.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
					var who = a.targets[0]
					var axis := Vector3(Roof.V.x,0.,Roof.V.y)
					var side := axis.cross(Vector3.UP)
					player.look = -axis
					a.easy = easy
					for index in 3:
						player.position = a.SITE+Vector3.UP*height
						player.velocity = side*21.+Vector3.UP*12.
						player.grounded = height == 0.
						who.reset()
						who.position = a.SITE+axis*distance
						who.previous = who.position
						who.actor.advance(0.)
						var before: int = who.hits
						check(player.combat_opening.swing.call(),"swing acquired at "+str(distance))
						var id: String = a.move
						var key := id+(" easy" if easy else " hard")+(" moving" if speed else " still")
						attempted[key] = attempted.get(key,0)+1
						check(id == ["H16","H18","H20"][index],"kick rotation "+id)
						var attached := false
						for tick in hz:
							who.position += side*speed*dt
							player.hero.rotation.y = atan2(a.forward.x,a.forward.z)
							a._physics_process(dt)
							attached = attached or a.review.lines.connected
							if not a.move or a.connected: break
						if who.hits > before:
							hits[key] = hits.get(key,0)+1
							check(attached and who.hits == before+1,"one contact after attachment")
						else: print("miss ",key," ",distance," ",height," at ",a.age)
						a.cancel()
						check(not player.combat_opening.kicking and not a.review.lines.connected,"cleanup")
					a.free()
	for key in attempted:
		print(key," ",hits.get(key,0),"/",attempted[key])
		check(hits.get(key,0)*4 >= attempted[key]*3,key+" below 75 percent")
	await _guards(dt)
	_mouse_routes()
	_ride_into_kick(dt)
	floor_body.free()
	print("Swing kicks ",hz," Hz ",failures," failures")
	quit(1 if failures else 0)

func _ride_into_kick(dt: float) -> void:
	var a = _link_roof()
	var player = a.body
	player.add_capsule()
	player.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var opening = player.combat_opening
	var who = a.targets[0]
	var axis := Vector3(Roof.V.x,0.,Roof.V.y)
	who.position = a.SITE + axis*4.
	who.previous = who.position
	who.actor.advance(0.)
	_mouse(a,true,false,true)
	player.grounded = false
	player.anchor = {"point":a.SITE+Vector3.UP*12.}
	player.velocity = axis*8.
	check(not opening.swing.call(),"start the arc before transferring")
	player.rope_time = .22
	player.velocity = -axis*8.
	check(not opening.swing.call(),"do not reverse toward a target behind the swing")
	player.velocity = axis.cross(Vector3.UP)*8.
	check(not opening.swing.call(),"a broadside pass stays a swing")
	# At 10 m/s, the old 7 m reach and 3.2 m lateral cap scale by 1.75.
	var travel := Vector3.FORWARD*10.
	check(a._in_swing_path(Vector3(5.59,6.99,-12.24),travel),"wider approach accepts angled, high swings")
	for outside in [Vector3(5.61,0.,-10.),Vector3(0.,7.01,-10.),Vector3(0.,0.,-12.26)]:
		check(not a._in_swing_path(outside,travel),"swing assist remains bounded "+str(outside))
	player.velocity = axis*.6
	check(not opening.swing.call(),"near-stationary hangs keep their anchor")
	player.velocity = axis*.8
	_add_partner(a,a.SITE-axis*2.)
	check(opening.swing.call() and a.victim == who,"slow assisted swing picks the opponent ahead")
	check(player.anchor.is_empty() and opening.kicking,"transfer the environmental line once")
	var start: Vector3 = player.position
	var attached := false
	var drift := false
	for tick in roundi(1.5/dt):
		player.hero.rotation.y = atan2(a.forward.x,a.forward.z)
		a._physics_process(dt)
		attached = attached or a.review.lines.connected
		if not attached and (player.position-start).dot(axis) > .05: drift = true
		if not a.move: break
	check(drift and attached and who.hits == 1,"carry into the cast and land exactly one kick")
	check(not opening.swing.call() and not opening.kicking,"a held click cannot retrigger after release of the line")
	_mouse(a,false,false,true)
	a.free()

func _guards(dt: float) -> void:
	var a = _link_roof()
	var player = a.body
	player.add_capsule()
	var near = a.targets[0]
	near.position = a.SITE + Vector3.LEFT*3.
	_add_partner(a,a.SITE + Vector3.BACK*6.)
	player.look = Vector3.BACK
	var opening = player.combat_opening
	check(opening.swing.call() and a.victim == near,"nearest beats view alignment")
	a.cancel()
	var wall := _box(a.SITE+Vector3(-1.5,1.,0.),Vector3(.1,5.,3.))
	await physics_frame
	check(opening.swing.call() and a.victim == a.targets[1],"visible fallback")
	a.targets[1].dead = true
	a._physics_process(dt)
	check(not opening.kicking and not a.move and not near.hits,"lost target")
	check(not opening.swing.call(),"no swing through cover")
	wall.free()
	await physics_frame
	player.position = a.SITE
	near.position = a.SITE + Vector3.BACK*8.
	near.previous = near.position
	a.web_pressed_at = 10000
	a.web_released_at = -1
	check(a.holding and not opening.swing.call(),"leave manual T alone")
	a._release_web(10100)
	check(opening.swing.call(),"clear approach")
	check(not opening.swing.call(),"another swing cannot restart the kick")
	for tick in 50:
		a._physics_process(dt)
		if a.review.lines.connected: break
	check(a.review.lines.connected,"web attached before cover")
	wall = _box(a.SITE+Vector3(0.,1.,4.),Vector3(3.,5.,.1))
	await physics_frame
	a._physics_process(dt)
	check(not opening.kicking and not a.review.lines.connected and not near.hits,"cover cuts the tether")
	check(player.position.z < a.SITE.z+4.,"no crossing through cover")
	wall.free()
	a.free()

func _mouse(a, down: bool, shift := false, poll := false) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	click.shift_pressed = shift
	if poll:
		Input.parse_input_event(click)
		Input.flush_buffered_events()
	a.handle(click)

func _mouse_routes() -> void:
	for ms in [60,219,220,350]:
		var a = _link_roof()
		var opening = a.body.combat_opening
		a.body.grounded = ms != 350
		a.focus = a.targets[0]
		_mouse(a,true)
		check(opening.mouse_web and a.pending == KEY_T and a.holding,"click owns T")
		a.focus = null
		check(not opening.swing.call(),"no automatic kick during click")
		a.web_pressed_at -= ms
		_mouse(a,false)
		check(not opening.mouse_web and not a.holding and a.release_reel == (ms >= 220),"mouse release "+str(ms))
		_mouse(a,true)
		_mouse(a,false)
		check(a.reel_queued and a.pending == KEY_T,"second click queues one reel")
		if ms >= 220: check(a.review.follow == "P12","hold then click selects P12")
		a.free()
	var a = _link_roof()
	var opening = a.body.combat_opening
	for grounded in [true,false]:
		a.body.grounded = grounded
		a.focus = null
		_mouse(a,true)
		check(opening.mouse == opening.Mouse.SWING and not a.pending and not a.holding,"off-target press starts a swing")
		a.focus = a.targets[0]
		check(not opening.swing.call(),"changing aim cannot steal a held swing")
		a.body.paused = true
		_mouse(a,false)
		a.body.paused = false
		check(opening.mouse == opening.Mouse.DEFAULT,"release while paused returns swing control")
	a.focus = null
	_mouse(a,true)
	opening.reset()
	check(opening.mouse == opening.Mouse.DEFAULT,"crew reset clears mouse ownership")
	a.focus = a.targets[0]
	a.body.grounded = true
	for mode in ["modifier","swing","outside","clear"]:
		a.body.anchor = {"point":Vector3.UP*5.} if mode == "swing" else {}
		a.body.position = Vector3.ZERO if mode == "outside" else a.SITE
		a.targets[0].dead = mode == "clear"
		_mouse(a,true,mode == "modifier")
		check(opening.mouse == opening.Mouse.DEFAULT and not a.pending and not a.holding,mode+" leaves mouse to traversal")
		if mode == "modifier":
			check(opening.swing.call(),"shift-click still starts a kick")
			a.cancel()
		_mouse(a,false)
	a.free()
