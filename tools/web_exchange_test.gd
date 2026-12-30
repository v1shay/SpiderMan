extends "res://../tools/combat_test.gd"
## Exercise ordinary R with the existing fitted hero, animated hitboxes and a real floor.
func run() -> void:
	var floor_body := _box(Vector3(-3174.,56.30,-3344.),Vector3(20.,1.,20.))
	await physics_frame
	var saved := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		await _outcomes(1./hz,false)
		await _outcomes(1./hz,true)
		for mode in ["pass","heavy","interrupt","crowd","wall","edge"]:
			await _route(mode,1./hz)
	Engine.physics_ticks_per_second = saved
	floor_body.free()
	print("Web exchange checks completed with %d failures"%failures)
	quit(1 if failures else 0)

func _route(mode: String, dt: float) -> void:
	var roof = _link_roof()
	var who: Partner = roof.targets[0]
	roof.rotation_bank.random.seed = 7
	roof.melee_web._random.seed = 13
	var wall: StaticBody3D
	if mode == "edge":
		roof.body.position.z += 8.
		who.position.z += 8.
	if mode == "wall":
		wall = _box(who.position + Vector3.BACK*.55+Vector3.UP, Vector3(4.,2.,.2))
	if mode == "heavy": who.set_heavy(true)
	await physics_frame
	_press_r(roof,60)
	for tick in ceili(2./dt):
		roof._physics_process(dt)
		if not roof.move: break
	check(who.hits > 0,mode+" opening contact")
	if mode == "crowd":
		for x in [-1.35,1.35]:
			_add_partner(roof,roof.body.position+Vector3.RIGHT*x)
	var before: Vector3 = roof.body.position-who.position
	_press_r(roof,60)
	roof._physics_process(dt)
	if mode in ["wall","edge"]:
		check(not roof.exchange.active, "unsafe crossing rejected "+mode)
		if wall: wall.free()
		roof.free()
		return
	var kind: String = roof.exchange.kind
	check(kind == ("Circle throw" if mode == "crowd" else ("Outside kick" if who.heavy else "Slide through")),mode+" selected "+kind)
	var first := who.hits
	var tension := false
	for tick in ceili(4./dt):
		roof._physics_process(dt)
		roof.exchange.draw()
		if roof.exchange.attached: tension = true
		if not roof.move: break
	check(tension and who.hits == first+1,mode+" tension and single contact "+str(who.hits-first))
	if mode == "crowd":
		for other in roof.targets.slice(1):
			check(other.hits == 1 and other.health < 160.,"one damaging sweep per bystander")
		check(roof.chain == first+3 and roof.total == 160.-who.health+28.,"preserve opener, both bystanders and release in totals")
		roof.free()
		return
	check(before.dot(roof.body.position-who.position)<0., mode+" crossed behind")
	if who.heavy:
		check(who.position.distance_to(who.home)<.05,"heavy stays planted")
		_press_r(roof,60)
		roof._physics_process(dt)
		check(roof.victim == who and roof.forward.dot(before.normalized()) > .8,"follow the fallen heavy after switching sides")
		roof.free()
		return
	_press_r(roof,60)
	roof._physics_process(dt)
	check(roof.exchange.kind=="Shoulder pull","third tap from behind")
	first = who.hits
	var peak := 0.
	for tick in ceili(4./dt):
		roof._physics_process(dt)
		peak = maxf(peak,who.core().y-roof.body.position.y)
		if mode == "interrupt" and roof.exchange.attached:
			roof.interrupt_pair(who)
			who.hit(4,Vector3.ZERO,"light",Hitbox.BODY,"Jab")
			break
		if not roof.move: break
	if mode == "interrupt":
		for tick in ceili(2./dt): roof._physics_process(dt)
		check(not roof.exchange.active and not who.gripping and who.last_contact.move == "Jab" and who.hits == first+1,"outside hit wins")
	else:
		check(peak > 1.75 and who.hits == first+1 and who.velocity.y > 0.,"single release above shoulder "+str(peak))
	check(not roof.exchange.active and not who.gripping,"cleared")
	roof.free()

# Reset the practice bodies between attempts while keeping both rotations.
func _outcomes(dt: float, crowd: bool) -> void:
	var roof = _link_roof()
	var exchange = roof.exchange
	roof.rotation_bank.random.seed = 7
	roof.melee_web._random.seed = 13
	var passes := 0
	var carried := 0
	var sweeps := 0
	for trial in (10 if crowd else 20):
		if trial:
			roof.cancel()
			for partner in roof.targets: partner.free()
			roof.targets.clear()
			roof.body.position = roof.SITE
			roof.body.grounded = true
			roof.focus = null
			roof.body.hero.rotation = Vector3.ZERO
			roof.body.velocity = Vector3.ZERO
			roof.rhythm.stamina = 100.
			roof.finish.clear()
			_add_partner(roof,roof.SITE+Vector3.BACK*1.25)
		var who: Partner = roof.targets[0]
		await physics_frame
		for press in (2 if crowd else 3):
			if crowd and press == 1:
				for side in [-1.35,1.35]:
					_add_partner(roof,roof.body.position+Vector3.RIGHT*side)
			var before: Vector3 = roof.body.position-who.position
			var previous := who.hits
			var cost: float = roof.rhythm.stamina
			var peak := 0.
			_press_r(roof,60)
			roof._physics_process(dt)
			var kind: String = exchange.kind
			for tick in ceili(4./dt):
				check(roof.rhythm.stamina >= cost-5.01,"one light debit per tap")
				if not roof.move: break
				roof._physics_process(dt)
				peak = maxf(peak,who.core().y-roof.body.position.y)
			if who.hits <= previous: continue
			if kind == exchange.PASS and before.dot(roof.body.position-who.position) < 0.: passes += 1
			if kind == exchange.SHOULDER and peak > 1.75 and who.velocity.y > 0.: carried += 1
			if kind == exchange.CIRCLE and roof.targets[1].hits and roof.targets[2].hits: sweeps += 1
	roof.free()
	if crowd:
		print("Groups per 10: ",sweeps)
		check(sweeps == 10,"group rotation")
	else:
		print("Crossings and releases per 20: ",passes," / ",carried)
		check(passes == 20 and carried == 20,"solo rotation")
