extends "res://../tools/combat_test.gd"
## godot --headless --path game --script "$PWD/tools/gwen_context_test.gd"
const Reactions = preload("res://combat/reactions.gd")

func run() -> void:
	var clips := {"Combat walk":"G26", "Power pose":"G19", "Combat landing":"G24",
		"Defeat":"G06", "Hurt 2":"G07", "Stance":"spot_wait"}
	for name in clips:
		var take: Array = Moves.TAKES[name]
		check(take[0] == clips[name] and not take[6], name+" non-damaging source")
	var saved := Engine.physics_ticks_per_second
	for hz in [60, 120]:
		Engine.physics_ticks_per_second = hz
		var roof = _link_roof()
		if not roof:
			quit(1)
			return
		roof.body.hero.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_walk(roof, 1./hz)
		_land(roof, 1./hz)
		_reactions(roof, 1./hz)
		_clear(roof, 1./hz)
		roof.free()
	Engine.physics_ticks_per_second = saved
	print("Gwen context checks completed with %d failures" % failures)
	quit(1 if failures else 0)

func _walk(roof, dt: float) -> void:
	var body: LinkPlayer = roof.body
	var hero := body.hero
	roof._physics_process(dt)
	check(not roof.stance, "no landing when entering the roof")
	roof.combo_left = 1.
	roof._physics_process(dt)
	check(hero.current == "training_Stance", "between-strike stance")
	body._move_intent = Vector3.RIGHT
	body.velocity = Vector3.RIGHT*2.15
	var start := body.position
	for i in roundi(1.3/dt): roof._physics_process(dt)
	check(not roof.stance and hero.training_heading == Vector3.ZERO, "normal walking keeps traversal foot planting")
	check(body.position == start and body.velocity == Vector3.RIGHT*2.15, "walk leaves travel alone")
	body.velocity = Vector3.RIGHT*5.
	roof._physics_process(dt)
	check(hero.current == "training_Combat_walk" and hero.player.is_playing(), "G26 runs at combat pace")
	var phase := hero.player.current_animation_position
	body.velocity = Vector3.LEFT*5.
	body._move_intent = Vector3.LEFT
	roof._physics_process(dt)
	check(hero.training_heading == Vector3.LEFT and hero.player.current_animation_position > phase, "turn preserves phase")
	body.velocity *= 3.
	roof._physics_process(dt)
	check(not roof.stance and hero.training_heading == Vector3.ZERO, "sprint hands back to traversal")
	body.velocity = Vector3.LEFT*5.
	var partner: Partner = roof.targets[0]
	var home := partner.position
	partner.position += Vector3.BACK*20.
	roof._physics_process(dt)
	check(not roof.stance, "walk outside combat range stays with traversal")
	partner.position = home
	body.velocity = Vector3.ZERO
	body._move_intent = Vector3.ZERO

func _land(roof, dt: float) -> void:
	var body: LinkPlayer = roof.body
	body.grounded = false
	roof._physics_process(dt)
	body.grounded = true
	roof._physics_process(dt)
	check(not roof.stance, "single missed floor sample does not land")
	body.grounded = false
	for i in roundi(.2/dt): roof._physics_process(dt)
	body.grounded = true
	roof._physics_process(dt)
	check(roof.stance and body.hero.current == "training_Combat_landing", "G24 after combat flight")
	for i in roundi(.55/dt): roof._physics_process(dt)
	check(not roof.stance and body.hero.training_heading == Vector3.ZERO, "G24 plays once")
	body.grounded = false
	for i in roundi(.2/dt): roof._physics_process(dt)
	body.grounded = true
	roof._physics_process(dt)
	_press_r(roof)
	roof._physics_process(dt)
	check(roof.move != "" and not roof.stance and body.hero.current != "training_Combat_landing", "immediate R during landing")
	roof.cancel()
	body.grounded = false
	for i in roundi(.2/dt): roof._physics_process(dt)
	roof.cancel()
	body.grounded = true
	roof._physics_process(dt)
	check(not roof.stance, "no queued landing after cancellation")

func _reactions(roof, dt: float) -> void:
	var health = roof.health
	var body: LinkPlayer = roof.body
	body.flow.draft_time = 0.
	roof.rhythm.stamina = 0.
	_press_r(roof)
	roof._physics_process(dt)
	check(roof.rhythm.exhaustion > 0. and not roof.stance and not health.busy() and not roof.move, "low stamina without a forced pose")
	health.hurt("light", 8, Vector3.LEFT, "Jab")
	check(body.hero.current.begins_with("training_pair_hero_jab") and not roof.stance, "matched hit during low stamina")
	health.reset()
	health.hurt("heavy", 100, Vector3.LEFT, "Haymaker")
	check(health.last_contact.response == Reactions.incoming("Haymaker", true) and body.hero.current.begins_with("training_pair_hero_hook_down"), "paired KO")
	health.reset()
	health.hurt("light", 8, Vector3.LEFT)
	check(body.hero.current == "training_Hurt_2" and is_equal_approx(health.clock, .46), "unmapped hit retains recovery")
	health.reset()
	health.hurt("light", 100, Vector3.LEFT)
	check(body.hero.current == "training_Defeat" and health.state == "dead" and health.clock == health.RESTART, "unmapped KO")
	health.reset()
	health.hurt("bullet", 50, Vector3.LEFT)
	check(body.hero.current.begins_with("training_pair_hero_shot_down"), "paired bullet")
	body.grounded = false
	health.step(dt)
	body.grounded = true
	health.top = body.position.y + health.DEADLY_DROP + 1.
	health.step(dt)
	check(health.state == "dead" and body.hero.current == "training_Defeat", "G06 on fatal fall")
	health.reset()
	roof.rhythm = Rhythm.new()
	body.velocity = Vector3.ZERO

func _clear(roof, dt: float) -> void:
	var body: LinkPlayer = roof.body
	roof.targets[0].dead = true
	roof._physics_process(dt)
	check(body.hero.current == "training_Power_pose" and roof.stance, "G19 on clear")
	body.velocity = Vector3.RIGHT*2.15
	body._move_intent = Vector3.RIGHT
	roof._physics_process(dt)
	check(not roof.stance and body.hero.training_heading == Vector3.ZERO, "movement cancels pose")
	body.velocity = Vector3.ZERO
	body._move_intent = Vector3.ZERO
	roof.cancel()
	roof._physics_process(dt)
	check(not roof.stance, "no repeated celebration during rematch countdown")
	# The dedicated Gwen trial always replays her G19. The mixed game
	# alternates it with the reviewed clears in mixed_review_test.
	roof.gwen_trial = preload("res://combat/gwen_trial.gd").new()
	roof.cleared = 0.
	_add_partner(roof, body.position + Vector3.BACK*1.25)
	roof._physics_process(dt)
	roof.targets[0].dead = true
	roof._physics_process(dt)
	check(roof.stance and body.hero.current == "training_Power_pose", "new crew rearms celebration")
	for i in roundi(.85/dt): roof._physics_process(dt)
	check(not roof.stance and body.hero.training_heading == Vector3.ZERO, "short pose returns control")
