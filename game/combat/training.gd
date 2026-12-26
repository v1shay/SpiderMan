extends Node3D
## Branch-only practice area. World geometry and the city's population are read-only.
const Target = preload("res://combat/target.gd")
const Moves = preload("res://combat/moves.gd")
const Clips = preload("res://combat/clips.gd")
const Display = preload("res://combat/display.gd")
const Silk = preload("res://web_rig.gd")
const SITE := Vector3(-3174., 56.82, -3344.)
const ENTER := 54.
const EXIT := 80.
const RADIUS := 8.
const FRESH_MS := 150
const LINK_TIME := .72
var host
var body
var hud
var targets: Array[Target] = []
var threads := []
var easy := true
var heavy := false
var active := false
var focus: Target
var victim: Target
var previous_hit: Target
var chain := 0
var total := 0
var combo_left := 0.
var last := ""
var caption := ""
var move := ""
var age := 0.
var duration := 0.
var cooldown := 0.
var pulse := 0
var caught := []
var burst_ends := PackedVector3Array()
var contact := false
var limb := ""
var previous_tip := Vector3.ZERO
var forward := Vector3.FORWARD
var pending := 0
var branch := 0
var queued_until := 0
var last_direction := 0
var direction_target: Target
var branch_target: Target
var branch_heading := Vector3.ZERO
var direction_heading := Vector3.ZERO
var last_press := -1000
var pull_time := 0.
var pulled_target: Target
var cast_point := Vector3.ZERO
var aim_height := 1.
var assist_left := 0.
var swing_side := false

func setup(game) -> void:
	name = "CombatTraining"
	host = game
	body = game.player
	hud = Display.new()
	hud.arena = self
	game.instruments.get_parent().add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.hide()
	Clips.hold(self)

func warm(camera: Camera3D) -> void:
	# Draw the dummy, its webbing and the full HUD behind the opening, so their
	# shaders and glyphs are ready before the player swings into the roof.
	Clips.hold(self)
	set_physics_process(false)
	hud.warming = true
	hud.show()
	hud.queue_redraw()
	var sample := Target.new()
	camera.add_child(sample)
	sample.setup(Vector3(0., -1., -3.5), true)
	for skin in sample.skins:
		skin.material_overlay = Target.wrap
	await RenderingServer.frame_post_draw
	var lamp := OmniLight3D.new()
	lamp.light_energy = .02
	camera.add_child(lamp)
	lamp.position = sample.position
	# The renderer pairs a new light with the mesh one frame later.
	for frame in 2: await RenderingServer.frame_post_draw
	lamp.queue_free()
	sample.queue_free()
	hud.warming = false
	hud.hide()
	set_physics_process(true)

func _exit_tree() -> void:
	if is_instance_valid(hud): hud.queue_free()

func blocked() -> bool:
	return (not host.nyc.ready_for_play or host.paused or host.browser_open or host.starter != null
		or body.preview_mode or body.ui_pointer or (host.quick_locker and host.quick_locker.open))

func handle(event: InputEvent) -> void:
	if not active or not (event is InputEventKey) or event.echo or not event.pressed or blocked(): return
	var now := Time.get_ticks_msec()
	match event.keycode:
		KEY_W, KEY_A, KEY_S, KEY_D:
			last_direction = event.keycode
			last_press = now
			# Sample the stance before a movement key starts steering the body.
			direction_target = null
			if focus and body.grounded:
				var delta: Vector3 = focus.global_position - body.global_position
				var flat := delta.slide(Vector3.UP).normalized()
				var travel: Vector3 = body.velocity.slide(Vector3.UP)
				if delta.length() <= 2.1 and body.facing.dot(flat) >= .58 and (travel.length() <= 3. or travel.normalized().dot(flat) >= .63):
					direction_target = focus
					direction_heading = body.facing
			return
		KEY_1: easy = not easy
		KEY_2:
			heavy = not heavy
			targets[1].heavy = heavy
		KEY_3:
			cancel()
			for dummy in targets: dummy.reset()
			cooldown = 0.
		KEY_R, KEY_T, KEY_H, KEY_U:
			pending = event.keycode
			branch = last_direction if now - last_press <= FRESH_MS else 0
			branch_target = direction_target if branch else null
			branch_heading = direction_heading
			last_press = -1000
			queued_until = now + 240
		_: return
	host.get_viewport().set_input_as_handled()

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1, [body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func enter() -> void:
	var homes := []
	for dx in [-2., 2.]:
		var spot: Vector3 = SITE + Vector3.RIGHT * dx
		var floor_hit := _ray(spot + Vector3.UP * 2., spot - Vector3.UP * 1.5)
		if floor_hit.is_empty() or floor_hit.normal.y < .90: return
		homes.append(floor_hit.position + Vector3.UP * .025)
	for i in 2:
		var dummy := Target.new()
		# Enter the world already in place. Moving a new body here from the
		# origin sweeps it across the loaded city and stalls the first step.
		dummy.position = homes[i]
		add_child(dummy)
		dummy.setup(homes[i], i == 0)
		dummy.heavy = heavy
		targets.append(dummy)
	active = true

func leave() -> void:
	cancel()
	for dummy in targets: dummy.queue_free()
	for strand in threads: strand.queue_free()
	threads.clear()
	targets.clear()
	focus = null
	active = false
	cooldown = 0.

func _finish_move() -> void:
	if move == "Pull" and victim:
		victim.release_pull()
		if victim == pulled_target: pull_time = .24
	body.hero.training_heading = Vector3.ZERO
	for strand in threads: strand.clear_visual()
	victim = null
	move = ""
	assist_left = 0.
	caught.clear()
	burst_ends.clear()

func cancel() -> void:
	_finish_move()
	pending = 0
	direction_target = null
	branch_target = null
	last_press = -1000
	chain = 0
	total = 0
	last = ""
	caption = ""
	combo_left = 0.
	previous_hit = null
	pull_time = 0.
	pulled_target = null

func _can_attack() -> bool:
	return not (body.wall_run.active or body.access.active() or body.grind.active
		or body.thread_gap.active or body.sling.active or body.web_moves.pulling()
		or body.web_moves.zipping() or body.pole.active or body.facade.active
		or body.actions.skim or body.actions.goal or body.flow.wings.active
		or body.street.carrying() or body.dash_age < 1.2 or body.flair.move >= 0)

func _physics_process(dt: float) -> void:
	var live: bool = host.nyc.ready_for_play and host.ready_for_play
	hud.visible = live and host.hud_enabled and not blocked()
	if not live:
		if active: leave()
		return
	var distance: float = body.global_position.distance_to(SITE)
	if active and distance > EXIT: leave()
	if blocked():
		if active: cancel()
		return
	if not active:
		if distance < ENTER: enter()
		if not active: return
	for dummy in targets:
		dummy.step(dt, body.global_position)
	cooldown = maxf(0., cooldown-dt)
	combo_left = maxf(0., combo_left-dt)
	pull_time = maxf(0., pull_time-dt)
	if combo_left == 0.:
		chain = 0
		total = 0
		previous_hit = null
		last = ""
		caption = ""
	_select_target()
	if not _can_attack() or (move != "" and body.hero.training_heading == Vector3.ZERO):
		cancel()
		return
	if move != "": _advance(dt)
	if pending and Time.get_ticks_msec() > queued_until: pending = 0
	var intercept := (move == "Pull" and pending == KEY_R and victim.pulled
		and victim.global_position.distance_to(body.global_position) <= .95)
	if pending and (move == "" or intercept or (contact and age >= duration * .64)):
		_request()

func _select_target() -> void:
	var camera: Camera3D = body.camera
	var eye := camera.global_position
	var view := -camera.global_basis.z
	focus = null
	var best := INF
	for dummy in targets:
		var center := dummy.global_position + Vector3.UP
		var delta: Vector3 = center - (body.global_position + Vector3.UP)
		var dist := delta.length()
		var along := (center-eye).dot(view)
		if along < .1 or dist > 34.: continue
		var offset := eye + view * along - center
		var error := Vector2(Vector2(offset.x,offset.z).length(),maxf(0.,absf(offset.y)-.76)).length()
		var tolerance := .39 + along * (.085 if easy else .018)
		if easy and dist < 2. and delta.normalized().dot(body.facing) > .25: tolerance = maxf(tolerance, 2.)
		if error > tolerance: continue
		var score := error + dist * .045
		if score >= best or not _ray(body.global_position + Vector3.UP * 1.2, center).is_empty(): continue
		focus = dummy
		aim_height = clampf(1.+offset.y, .15, 1.74)
		best = score

func _approach(delta: Vector3) -> String:
	if victim and victim == pulled_target and (victim.pulled or pull_time > 0.) and delta.length() < 3.: return "pull"
	var v: Vector3 = body.velocity
	if delta.y > .45 and (victim != previous_hit or last not in ["Uppercut","Rising blow"]): return "below"
	if not body.grounded:
		if delta.y < -.65 and v.y < -2.: return "above"
		if not body.anchor.is_empty() or (body._air_from_swing and body._release_age < .85): return "swing"
		if v.y < -4.: return "above"
	var flat := delta.slide(Vector3.UP).normalized()
	var travel := v.slide(Vector3.UP)
	swing_side = travel.cross(flat).y < 0.
	if travel.length() > 3. and absf(travel.normalized().dot(flat)) < .63: return "side"
	if body.facing.dot(flat) < .58 and delta.length() > .35: return "side"
	return "front"

func _request() -> void:
	var key := pending
	pending = 0
	if key == KEY_U and cooldown > 0.: return
	if key == KEY_H and (not focus or focus.bound > 0. or not Input.is_key_pressed(KEY_H)): return
	if move != "": _finish_move()
	victim = focus
	if key == KEY_R and pulled_target and pull_time > 0. and pulled_target.global_position.distance_to(body.global_position)<2.5:
		victim = pulled_target
	var delta: Vector3 = victim.global_position - body.global_position if victim else body.facing
	forward = body.facing
	var mirror := false
	if key == KEY_U:
		move = "Barrage"
		cooldown = 8.
		pulse = 0
	elif key in [KEY_T,KEY_H]:
		move = "Tag" if key == KEY_T else "Pull"
		cast_point = victim.global_position + Vector3.UP * aim_height if victim else body.camera.global_position - body.camera.global_basis.z * 30.
		var obstruction := _ray(body.global_position + Vector3.UP * 1.25, cast_point)
		if obstruction:
			cast_point = obstruction.position
			victim = null
		if move == "Pull" and not victim:
			_finish_move()
			return
	else:
		var approach := _approach(delta)
		var direction := 0
		if victim and victim == branch_target and body.grounded and approach in ["front","side"]:
			approach = "front"
			forward = branch_heading
			direction = branch
		var zone := ""
		if victim and Input.is_key_pressed(KEY_W) and body.velocity.slide(Vector3.UP).length() > 1.:
			zone = "legs" if aim_height < .8 else ("chin" if aim_height >= 1.43 else "chest")
		var same := victim != null and victim == previous_hit
		move = Moves.strike(approach,direction,zone,chain if same else 0,last if same else "")
		mirror = direction == KEY_A or (approach == "side" and swing_side)
		var take: Array = Moves.TAKES[move]
		limb = take[6]
		if mirror: limb = limb.replace("Right","Left")
		previous_tip = _tip()
		if easy and victim and body.grounded and approach == "front" and delta.length() < 1.9:
			assist_left = clampf(delta.slide(Vector3.UP).length() - .91, 0., .55)
	var flat := delta.slide(Vector3.UP).normalized()
	if victim and not flat.is_zero_approx() and (key != KEY_R or (easy and flat.dot(forward) > .25)):
		forward = flat
	if forward.is_zero_approx(): forward = Vector3.FORWARD
	Moves.play(body.hero, move, mirror, forward)
	age = 0.
	duration = body.hero.player.current_animation_length
	contact = false

func _tip() -> Vector3:
	var rig: Skeleton3D = body.hero.rig
	var joint: int = body.hero.bone(limb)
	return rig.to_global(rig.get_bone_global_pose(joint).origin) + body.global_position - body.hero.global_position

func _advance(dt: float) -> void:
	age += dt
	# Sample the same authored limb position for physics and rendering, even
	# if several physics ticks run during one browser frame.
	body.hero.player.advance(dt)
	match move:
		"Tag":
			if not contact and age >= .085:
				contact = true
				if (victim and _ray(body.global_position+Vector3.UP*1.2,cast_point).is_empty()
						and (cast_point-victim.global_position).slide(Vector3.UP).length() < .65
						and absf(cast_point.y-victim.global_position.y-1.) < 1.):
					victim.mark = 5.
					caption = "WEB TAG"
					combo_left = LINK_TIME
		"Pull":
			if not Input.is_key_pressed(KEY_H) or victim.bound > 0. or not _ray(body.global_position+Vector3.UP, victim.global_position+Vector3.UP).is_empty():
				_finish_move()
				return
			if age >= .10 and not victim.fixed:
				victim.pulled = true
				pulled_target = victim
				pull_time = .25
		"Barrage":
			if pulse < 6 and age >= .16 + .25*pulse:
				_barrage()
				pulse += 1
		_:
			_melee(dt)
	if age >= duration:
		if move == "Barrage":
			for dummy in caught:
				if _in_barrage(dummy): dummy.restrain()
		_finish_move()

func _melee(dt: float) -> void:
	var take: Array = Moves.TAKES[move]
	var impact: float = duration * (take[5]-take[2]) / maxf(.001, take[3]-take[2])
	if assist_left > 0. and age < impact and body.grounded:
		var distance := minf(assist_left, 5.*dt)
		body.move_and_collide(forward * distance)
		assist_left -= distance
	var tip := _tip()
	if not contact and age >= impact - .075 and age - dt <= impact + .095:
		for dummy in targets:
			# Sweep in the target's frame so a fast approach cannot tunnel.
			var point := Moves.contact_point(previous_tip - dummy.previous, tip - dummy.global_position)
			if not point.is_finite(): continue
			if not _ray(body.global_position+Vector3.UP, dummy.global_position+point).is_empty(): continue
			var relative: Vector3 = body.velocity - dummy.incoming
			var axis: Vector3 = (dummy.previous-body.global_position+body.velocity*dt).normalized()
			var speed := maxf(0.,relative.dot(axis))
			if move == "Intercept" and dummy == pulled_target:
				speed = maxf(speed, -dummy.pull_approach.dot(axis))
			var damage := Moves.damage(take[7],speed,dummy.mark>0.)
			var lift := move in ["Uppercut","Rising blow"]
			var strength := 2.1 if move in ["Jab","Cross"] else (11. if move == "Push kick" else 5.)
			var push := forward * minf(14.,strength+speed*.24)
			if lift: push = forward*1.8 + Vector3.UP*9.
			elif move == "Overhead": push.y = -9.
			dummy.mark = 0.
			dummy.hit(damage,push,lift)
			_record(dummy,damage)
			contact = true
			break
	previous_tip = tip

func _record(dummy: Target, amount: int) -> void:
	if previous_hit != dummy and move != "Barrage":
		chain = 0
		total = 0
	previous_hit = dummy
	chain += 1
	total += amount
	combo_left = LINK_TIME
	last = move
	caption = move.to_upper()

func _in_barrage(dummy: Target) -> bool:
	var center: Vector3 = body.global_position + Vector3.UP
	var end := dummy.global_position + Vector3.UP
	return center.distance_squared_to(end) <= RADIUS * RADIUS and _ray(center, end).is_empty()

func _barrage() -> void:
	# Fire from the animated wrists. A burst remains anchored until the next
	# pulse, so each strand stops at the first surface it actually reached.
	burst_ends.clear()
	var center: Vector3 = body.global_position + Vector3.UP
	for dummy in targets:
		if not _in_barrage(dummy): continue
		burst_ends.append(dummy.global_position + Vector3.UP)
		dummy.hit(8, Vector3.ZERO, false)
		_record(dummy,8)
		if not caught.has(dummy): caught.append(dummy)
	var wrist: Vector3 = body.hero.wrist_position(true)
	var out := (wrist-center).slide(Vector3.UP).normalized()
	if out.is_zero_approx(): out = forward
	for i in range(burst_ends.size(), 8):
		var end := center + out.rotated(Vector3.UP, (i/2)*TAU/8. + (i%2)*PI)*RADIUS
		var wall := _ray(center, end)
		burst_ends.append(wall.get("position", end))

func _strand(index: int, start: Vector3, end: Vector3) -> void:
	if threads.size() <= index:
		var silk := Silk.new()
		silk.render_thin_strand = true
		add_child(silk)
		silk.set_physics_process(false)
		threads.append(silk)
	threads[index].prepare_surface(start,end)

func _process(_dt: float) -> void:
	if hud.visible: hud.queue_redraw()
	if move == "Tag" or move == "Pull":
		if age < .04: return
		var start: Vector3 = body.hero.hand_position()
		var end := cast_point if move == "Tag" else victim.global_position + Vector3.UP
		_strand(0, start, start.lerp(end, minf(1.,(age-.04)/.05)))
	elif move == "Barrage":
		for i in burst_ends.size():
			var start: Vector3 = body.hero.wrist_position(i%2==0)
			_strand(i,start,burst_ends[i])
