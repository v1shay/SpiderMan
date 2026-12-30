extends "res://../tools/rooftop_test.gd"
## Review IDs are action-specific. Drive actual R through the live input and hitbox path.
func run() -> void:
	var kept := PackedStringArray(["G01","G02","G03","G06","G07","G10","G11","G13","G14",
		"G15","G18","G19","G20","G21","G22","G23","G24","G26"])
	check(PackedStringArray(Moves.GWEN.get_animation_list()) == kept,"exact review selection")
	var used := {}
	for take in Moves.TAKES.values():
		used[take[0]] = true
	for id in kept: check(used.has(id),id+" has a gameplay route")
	check(not used.has("gwen_wait") and not used.has("gwen_skill01_01"),"retired stance and punch")
	check(Catalog.home("Rising kick") == 1,"G01 belongs to Medium")
	check(Moves.source_id("Sweep") == Moves.source_id("Windmill"),"G13 and G14 share rotation")
	check(Moves.TAKES["Web descent"][2] == 139,"G21 ends before the hanging tail")
	var deck := _box(Vector3(-3174.,56.30,-3344.),Vector3(40.,1.,40.))
	await physics_frame
	var saved := Engine.physics_ticks_per_second
	for hz in [60,120]:
		Engine.physics_ticks_per_second = hz
		for action in ["Web descent","Silk spiral","Wheel rush","Web heave","Inverted finish","Jump snap","Air scissors","Vault kick","Cartwheel kick"]:
			await _action(action,1./hz)
	Engine.physics_ticks_per_second = saved
	deck.free()
	print("Reviewed attacks completed with %d failures"%failures)
	quit(1 if failures else 0)

func _action(action: String,dt: float) -> void:
	var roof = _moving_roof()
	var body: LinkPlayer = roof.body
	var who: Partner = roof.targets[0]
	who.disarm()
	who.stun(5.)
	roof.rotation_bank.random.seed = 9
	roof.melee_web._random.seed = 7
	await physics_frame
	match action:
		"Web descent", "Silk spiral":
			body.position += Vector3.UP*1.05
			body.grounded = false
			who.position.z += 5.
			who.previous = who.position
			_press_r(roof,60 if action == "Web descent" else 500)
		"Wheel rush":
			roof.solo_full = 1
			_press_r(roof,500)
		"Web heave":
			roof.link_target = who
			roof.combo_left = .9
			roof.last_strike = "Cross"
			_press_r(roof,340)
		"Inverted finish":
			roof.finish.focus = 70
			who.broken = 2.5
			roof.finish.reserve(who)
		"Jump snap","Air scissors","Vault kick":
			body.grounded = false
			body.position.y += .4
			body.velocity.y = 6.
			_press_r(roof,{"Jump snap":60,"Air scissors":340,"Vault kick":170}[action])
		"Cartwheel kick":
			roof.dodge.attacker = who
			roof.rotation_bank.pick("counter",1,["Slip counter"],[])
			roof._dodge_counter()
	var was := ""
	var beats := []
	var line := false
	var previous := 0
	for tick in ceili(5./dt):
		_air_tick(roof,dt)
		if not tick: was = roof.move
		if who.hits > previous:
			beats.append(who.last_contact.get("beat",-1))
			previous = who.hits
		if roof.melee_web.attached or roof.exchange.attached: line = true
		if not roof.move: break
	print(action," selected ",was," hits ",beats," age ",roof.age," pos ",who.position-body.position," line ",line)
	check(was == action,action+" selected")
	check(beats == range(Moves.hit_count(action)),action+" all swept contacts in order")
	if action in ["Web heave","Web descent","Silk spiral"]: check(line,action+" tether")
	if action == "Inverted finish": check(who.dead and roof.finish.focus==20,"two finish beats and one spend")
	roof.free()
