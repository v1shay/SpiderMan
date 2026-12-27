extends Node3D
## Branch-only practice area. World geometry and the city's population are read-only.
const Target = preload("res://combat/target.gd")
const Moves = preload("res://combat/moves.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Display = preload("res://combat/display.gd")
const Henchman = preload("res://combat/henchman.gd")
const Squad = preload("res://combat/squad.gd")
const Health = preload("res://combat/player_health.gd")
const CREW_MOST := 4
# Seconds of quiet after the roof is cleared before the next crew arrives.
const REMATCH := 7.
const Silk = preload("res://web_rig.gd")
const SITE := Vector3(-3174., 56.82, -3344.)
const ENTER := 54.
const EXIT := 80.
const FRESH_MS := 250
const BUFFER_MS := 320
const LINK_TIME := 1.15
const WEB_SPEED := 95.
# A press shorter than this is one shot. Longer keeps the line.
const HOLD_TIME := .22
# How long a released line waits for the second press.
const LINE_TIME := 1.6
const REEL_SPEED := 27.
enum Web { NONE, FLYING, LINE, PULLING, LOOSE }
var host
var body
var hud
var targets: Array[Target] = []
var strand: WebRig3D
var burst: MeshInstance3D
var burst_age := INF
var burst_size := 1.
var burst_roll := 0.
var easy := true
var heavy := false
var active := false
var focus: Target
var victim: Target
var chain := 0
var total := 0
var combo_left := 0.
var last := ""
var caption := ""
var move := ""
var place := ""
var turns := {}
var age := 0.
var duration := 0.
var impact := 0.
var contact := false
var limb := ""
var previous_tip := Vector3.ZERO
var forward := Vector3.FORWARD
var closing := 0.
var lunge_left := 0.
var stance := false
# Hitstop holds the striker and the struck body together for a few frames.
var freeze := 0.
var struck: Target
var shake := 0.
var shoulder := 0.
var pending := 0
var branch := 0
var queued_until := 0
var last_direction := 0
var last_press := -1000
var direction_target: Target
var branch_target: Target
var swing_side := false
var from_joint := ""
var tip_at := Vector3.ZERO
var web := Web.NONE
var web_age := 0.
var web_flight := .1
var tether: Target
var pull_wanted := false
var line_left := 0.
var held_for := 0.
var holding := false
var shot_end := Vector3.ZERO
var outline: MeshInstance3D
var outlines := false
var squad: Squad
var health := Health.new()
# Beaten henchmen lie here, out of reach of every strike and web.
var beaten: Array[Target] = []
var crew := 2
var cleared := 0.
var choice := ""
var stale := 0
var cast_point := Vector3.ZERO

static var burst_mesh := _burst_mesh()

## A comic impact star. Uneven spikes, so a random roll never repeats exactly.
static func _burst_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spikes := [1.,.52,.78,.44,.95,.6,.7,.48,.88,.5,.66,.42]
	for i in spikes.size():
		var a: float = TAU*i/spikes.size()
		var side := Vector3(cos(a+PI*.5), sin(a+PI*.5), 0.)*.085
		var out := Vector3(cos(a), sin(a), 0.)
		for row in [[-side, Color(1.,.98,.90,1.)], [side, Color(1.,.98,.90,1.)], [out*spikes[i], Color(1.,.66,.16,.9)]]:
			tool.set_color(row[1])
			tool.add_vertex(row[0])
	var mesh := tool.commit()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, glow)
	return mesh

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
	strand = Silk.new()
	strand.render_thin_strand = true
	strand.strand_scale = 1.7
	add_child(strand)
	strand.set_physics_process(false)
	burst = MeshInstance3D.new()
	burst.mesh = burst_mesh
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.hide()
	health.setup(self)
	squad = Squad.new()
	add_child(squad)
	squad.setup(self)

func threat() -> float:
	return squad.threat if active and not health.state == "dead" else 0.

## False while he is on his back, so nobody shoots or kicks a man who is down.
func player_open() -> bool:
	return health.open()

func hurt(kind: String, amount: int, way: Vector3, at: Vector3) -> void:
	if not health.hurt(kind, amount, way): return
	burst.global_position = at
	burst_age = 0.
	burst_size = .8 if kind == "bullet" else .5
	burst_roll = randf()*TAU
	shake = 1.3 if kind == "bullet" else .8

## The run is over. Back to the roof with a fresh crew.
func restart() -> void:
	health.reset()
	_clear_crew()
	host.nyc.teleport(SITE + Vector3(0., .3, 9.), 0.)
	active = false

func _clear_crew() -> void:
	cancel()
	squad.clear()
	for dummy in targets + beaten: dummy.queue_free()
	targets.clear()
	beaten.clear()
	focus = null
	cleared = 0.

## Take the beaten out of the fight. Clearing the roof treats his wounds.
func _count_down(dt: float) -> void:
	for i in range(targets.size()-1, -1, -1):
		var who := targets[i]
		if not who.dead or who == struck: continue
		if tether == who: _drop_web()
		if focus == who: focus = null
		if victim == who and contact: victim = null
		if victim == who: continue
		squad.leave(who)
		targets.remove_at(i)
		beaten.append(who)
		if targets.is_empty():
			cleared = REMATCH
			health.treat()
	for who in beaten: who.step(dt, body.global_position)
	if cleared > 0.:
		cleared = maxf(0., cleared-dt)
		if cleared == 0.:
			_clear_crew()
			enter()

func warm(camera: Camera3D) -> void:
	# Draw Henry, his webbing, the impact star and the full HUD behind the
	# opening, so their shaders and glyphs are ready before the first punch.
	set_physics_process(false)
	hud.warming = true
	hud.show()
	hud.queue_redraw()
	var stage := Node3D.new()
	camera.add_child(stage)
	stage.position = Vector3(0., -1., -3.5)
	for overlay in [null, Target.glare]:
		var arms := MeshInstance3D.new()
		arms.mesh = Henchman.RIFLE
		arms.material_override = Henchman.steel
		stage.add_child(arms)
		var sample: Node3D = Target.HENRY.instantiate()
		stage.add_child(sample)
		var skin: MeshInstance3D = sample.get_node("Turn/Skeleton3D/Body")
		skin.material_override = Target.skin
		skin.material_overlay = overlay
	for piece in [[Target.patch_mesh, Target.patch], [burst_mesh, null], [Squad.rod, Squad.streak], [Squad.rod, Squad.warning]]:
		var sample := MeshInstance3D.new()
		sample.mesh = piece[0]
		sample.material_override = piece[1]
		sample.position = Vector3(0., 1., .5)
		stage.add_child(sample)
	strand.prepare_surface(stage.global_position, stage.global_position + camera.global_basis.y)
	await RenderingServer.frame_post_draw
	var lamp := OmniLight3D.new()
	lamp.light_energy = .02
	stage.add_child(lamp)
	# The renderer pairs a new light with the mesh one frame later.
	for frame in 2: await RenderingServer.frame_post_draw
	for take in Moves.TAKES:
		if Moves.TAKES[take][6] or take in ["Yank","Stance","Hurt 1","Hurt 2","Hurt heavy","Shot","Kip up"]:
			Moves.prepare(body.hero, take, false)
			await get_tree().process_frame
	strand.clear_visual()
	stage.queue_free()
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
			# Sample the target before a movement key starts steering the body.
			direction_target = _melee_target() if body.grounded else null
			return
		KEY_1: easy = not easy
		KEY_2:
			heavy = not heavy
			for i in targets.size(): targets[i].set_heavy((i == 1) != heavy)
		KEY_3:
			cancel()
			health.reset()
			_clear_crew()
			enter()
		KEY_4: outlines = not outlines
		KEY_5:
			crew = crew % CREW_MOST + 1
			health.reset()
			_clear_crew()
			enter()
		KEY_T:
			if web == Web.LINE: pull_wanted = true
			elif web != Web.PULLING: _queue(KEY_T, now)
		KEY_R:
			branch = last_direction if now - last_press <= FRESH_MS else 0
			branch_target = direction_target if branch else null
			last_press = -1000
			_queue(KEY_R, now)
		_: return
	host.get_viewport().set_input_as_handled()

func _queue(key: int, now: int) -> void:
	pending = key
	queued_until = now + BUFFER_MS

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1, [body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func enter() -> void:
	var homes := []
	for i in crew:
		var spot: Vector3 = SITE + Vector3((i-(crew-1)*.5)*3., 0., -2. if i % 2 else 0.)
		var floor_hit := _ray(spot + Vector3.UP * 2., spot - Vector3.UP * 1.5)
		if floor_hit.is_empty() or floor_hit.normal.y < .90: return
		homes.append(floor_hit.position + Vector3.UP * .025)
	for i in homes.size():
		var at: Vector3 = homes[i]
		var dummy := Henchman.new()
		dummy.squad = squad
		# Enter the world already in place. Moving a new body here from the
		# origin sweeps it across the loaded city and stalls the first step.
		dummy.position = at
		add_child(dummy)
		dummy.setup(at, (i == 1) != heavy)
		targets.append(dummy)
		squad.members.append(dummy)
	if not squad.nav.ready: squad.nav.setup(homes[0])
	active = true

func leave() -> void:
	health.reset()
	_clear_crew()
	active = false
	shake = 0.
	shoulder = 0.
	body.camera.h_offset = 0.
	body.camera.v_offset = 0.

func _finish_move() -> void:
	body.hero.training_heading = Vector3.ZERO
	stance = false
	victim = null
	move = ""

func _drop_web() -> void:
	if tether: tether.release_pull()
	tether = null
	web = Web.NONE
	pull_wanted = false
	line_left = 0.
	strand.clear_visual()

func _break_combo() -> void:
	chain = 0
	total = 0
	last = ""
	caption = ""

func cancel() -> void:
	_finish_move()
	_drop_web()
	_break_combo()
	if struck: struck.resume()
	struck = null
	freeze = 0.
	pending = 0
	direction_target = null
	branch_target = null
	last_press = -1000
	combo_left = 0.
	turns.clear()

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
	if freeze > 0.:
		freeze = maxf(0., freeze-dt)
		queued_until += roundi(dt*1000.)
		for dummy in targets:
			if dummy == struck: dummy.hold(dt)
			else: dummy.step(dt, body.global_position)
		if body.grounded: _brake(dt)
		if freeze == 0.:
			if struck: struck.resume()
			struck = null
		return
	squad.step(dt)
	for dummy in targets: dummy.step(dt, body.global_position)
	_count_down(dt)
	health.step(dt)
	if not active or health.busy():
		pending = 0
		return
	combo_left = maxf(0., combo_left-dt)
	if combo_left == 0.: _break_combo()
	_select_target()
	if not _can_attack() or ((move != "" or stance) and body.hero.training_heading == Vector3.ZERO):
		cancel()
		return
	if move != "": _advance(dt)
	_step_web(dt)
	if pending == KEY_R and web == Web.LINE:
		# A strike on the line means: close the distance first, then hit.
		pull_wanted = true
		queued_until = Time.get_ticks_msec() + BUFFER_MS
	elif pending == KEY_R and web == Web.PULLING:
		# Hold the press until the reeled target is close enough to meet.
		queued_until = Time.get_ticks_msec() + BUFFER_MS
		if tether.global_position.distance_to(body.global_position) < 4.2: _request()
	elif pending and Time.get_ticks_msec() > queued_until: pending = 0
	elif pending and _ready_for_next(): _request()
	_hold_stance(dt)

func _ready_for_next() -> bool:
	if move == "": return true
	if move == "Yank": return web != Web.PULLING or age > .1
	if move == "Twip": return web != Web.NONE
	return age >= (lerpf(impact, duration, .38) if contact else duration*.8)

func _brake(dt: float) -> void:
	var keep := exp(-16.*dt)
	body.velocity.x *= keep
	body.velocity.z *= keep

## Keep the fists up between hits. Any movement hands the body straight back.
func _hold_stance(dt: float) -> void:
	if move != "": return
	var want: bool = (combo_left > 0. and body.grounded and body._move_intent.length_squared() < .02
		and body.velocity.slide(Vector3.UP).length() < 1.)
	if want and not stance:
		Moves.play(body.hero, "Stance", false, forward)
	elif stance and not want:
		body.hero.training_heading = Vector3.ZERO
	stance = want
	if stance: body.hero.player.advance(dt)

func _select_target() -> void:
	var camera: Camera3D = body.camera
	var eye := camera.global_position + camera.global_basis.x*camera.h_offset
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
		var tolerance := .39 + along * (.11 if easy else .018)
		if easy and dist < 2. and delta.normalized().dot(body.facing) > .25: tolerance = maxf(tolerance, 2.)
		if Hitbox.sweep(dummy.rig, eye, eye + view*(along+1.5), .05) >= 0: error = 0.
		if error > tolerance: continue
		var score := error + dist * .045
		if score >= best or not _ray(body.global_position + Vector3.UP * 1.2, center).is_empty(): continue
		focus = dummy
		best = score

## Easy finds whoever the player is steering or looking at within a lunge.
## Hard needs him under the reticle or squarely in front, from much closer.
func _melee_target() -> Target:
	var reach := (4.2 if body.grounded else 6.) if easy else 2.5
	var wish: Vector3 = body._move_intent if body._move_intent.length_squared() > .02 else -body.camera.global_basis.z
	wish = wish.slide(Vector3.UP).normalized()
	var found: Target = null
	var best := INF
	for dummy in targets:
		var delta: Vector3 = dummy.global_position - body.global_position
		var flat := delta.slide(Vector3.UP)
		if not easy and dummy != focus and flat.normalized().dot(body.facing) < .7: continue
		if flat.length() > reach or absf(delta.y) > (2.6 if body.grounded else 5.): continue
		var score := flat.length() - 1.4*flat.normalized().dot(wish) - (1. if dummy == focus else 0.)
		if score >= best or not _ray(body.global_position+Vector3.UP, dummy.global_position+Vector3.UP).is_empty(): continue
		found = dummy
		best = score
	return found

## Where the player stands relative to the target, read before the lunge moves him.
func _place(delta: Vector3) -> String:
	var flat := delta.slide(Vector3.UP)
	var v: Vector3 = body.velocity
	if victim:
		if web == Web.PULLING and victim.heavy: return "zip"
		if victim.pulled or victim.state == "stun": return "pull"
		if victim.downed():
			# Read how high his body will be when the strike arrives.
			var height: float = victim.core().y - body.global_position.y
			if not victim.is_on_floor():
				var wait := .16 + maxf(0., delta.length()-1.2)*.03
				height = maxf(.2, height + victim.velocity.y*wait - 11.*wait*wait)
			return "juggle" if height > 1.4 else ("catch" if height > .6 else "down")
	if not body.grounded:
		if delta.y < -.65 and v.y < -2.: return "above"
		if not body.anchor.is_empty() or (body._air_from_swing and body._release_age < .85): return "swing"
		return "above" if v.y < -4. else "swing"
	var heading := flat.normalized()
	var travel := v.slide(Vector3.UP)
	swing_side = travel.cross(heading).y < 0.
	var behind := victim != null and victim.global_basis.z.dot(heading) > .35
	var crossing := travel.length() > 3. and absf(travel.normalized().dot(heading)) < .63
	return Moves.spot(flat.length(), delta.y if victim else 0., behind, crossing)

## Where the web goes. The reticle picks the part. Easy falls back to the chest.
func _aim_web() -> void:
	var camera: Camera3D = body.camera
	var eye := camera.global_position + camera.global_basis.x*camera.h_offset
	var view := -camera.global_basis.z
	victim = focus if focus else (_melee_target() if easy else null)
	cast_point = eye + view*34.
	if victim:
		var along := (victim.chest()-eye).dot(view)
		if Hitbox.sweep(victim.rig, eye, eye + view*(along+1.5), .05) >= 0: cast_point = Hitbox.point
		elif easy: cast_point = victim.chest()
		else: cast_point = eye + view*along
	var wall := _ray(body.global_position + Vector3.UP * 1.25, cast_point)
	if wall:
		cast_point = wall.position
		victim = null

func _request() -> void:
	var key := pending
	pending = 0
	_finish_move()
	forward = body.facing
	var mirror := false
	if key == KEY_T:
		move = "Twip"
		_drop_web()
		_aim_web()
		held_for = 0.
		holding = Input.is_key_pressed(KEY_T)
	else:
		victim = tether if web == Web.PULLING else _melee_target()
		var delta: Vector3 = victim.global_position - body.global_position if victim else body.facing
		place = _place(delta)
		var direction := branch if victim and victim == branch_target else 0
		move = Moves.strike(place, direction, chain, last, turns)
		mirror = direction == KEY_A or (place == "side" and swing_side)
		limb = Moves.limb_of(move, mirror)
		from_joint = limb.replace("Hand","ForeArm").replace("Foot","Leg")
		# Bank the arrival speed before the lunge and brake reshape it.
		closing = maxf(0., body.velocity.dot(delta.normalized())) if victim else 0.
		lunge_left = 5. if easy else 1.1
		choice = _choice(direction)
		stale = victim.watch(choice) if victim else 0
	var flat: Vector3 = (victim.global_position - body.global_position if victim else cast_point - body.global_position if key == KEY_T else forward).slide(Vector3.UP)
	if flat.length() > .05: forward = flat.normalized()
	if forward.is_zero_approx(): forward = Vector3.FORWARD
	Moves.play(body.hero, move, mirror, forward)
	age = 0.
	duration = body.hero.player.current_animation_length
	impact = Moves.impact_time(move)
	contact = false
	if key == KEY_R:
		previous_tip = _joint(limb)
		var clip: Animation = body.hero.player.get_animation(body.hero.player.current_animation)
		if not clip.has_meta("tip"): clip.set_meta("tip", Moves.tip(body.hero, clip, limb, impact))
		tip_at = clip.get_meta("tip")

## The attack the player meant. Taps of R are all one attack, whichever clip plays.
func _choice(direction: int) -> String:
	if direction: return "R+%s" % OS.get_keycode_string(direction)
	if place in ["above", "swing"]: return "air"
	if place in ["pull", "zip"]: return "web"
	return "R"

func _joint(label: String) -> Vector3:
	var rig: Skeleton3D = body.hero.rig
	var joint: int = body.hero.bone(label)
	return rig.to_global(rig.get_bone_global_pose(joint).origin) + body.global_position - body.hero.global_position

func _advance(dt: float) -> void:
	age += dt
	# Sample the same authored limb position for physics and rendering, even
	# if several physics ticks run during one browser frame.
	body.hero.player.advance(dt)
	match move:
		"Twip":
			if web == Web.NONE and age >= impact and not contact:
				contact = true
				web = Web.FLYING
				web_age = 0.
				web_flight = clampf(body.global_position.distance_to(cast_point)/WEB_SPEED, .03, .35)
			if tether: _face(tether)
			# Keep the arm out along the line while T is held.
			if age >= duration + .06 and (web in [Web.NONE, Web.LOOSE] or (web == Web.LINE and not holding)): _finish_move()
		"Yank":
			if tether: _face(tether)
			if body.grounded: _brake(dt)
			if age >= duration and web != Web.PULLING: _finish_move()
		_:
			_melee(dt)
			if age >= duration:
				# A swing that met nothing leaves him open for a moment.
				if not contact: squad.opening = .45
				_finish_move()

func _face(dummy: Target) -> void:
	var flat: Vector3 = (dummy.global_position-body.global_position).slide(Vector3.UP)
	if flat.length() > .3:
		forward = flat.normalized()
		body.hero.training_heading = forward

func _melee(dt: float) -> void:
	if body.grounded and place not in ["juggle","catch"]: _brake(dt)
	if victim and not contact and age - dt < impact: _lunge(dt)
	var tip := _joint(limb)
	if not contact and age >= impact - .04 and age - dt <= impact + .10:
		var size := (.13 if limb.ends_with("Foot") else .10) + (.20 if easy else .10)
		var root := _joint(from_joint)
		for dummy in targets:
			var skip := Hitbox.intent(tip.y - dummy.global_position.y, age - impact) if not dummy.downed() else 0
			# Sweep in the target's frame so a fast approach cannot tunnel. The
			# second test covers the forearm or shin behind the fist or foot.
			var part := Hitbox.sweep(dummy.rig, previous_tip + dummy.global_position - dummy.previous, tip, size, skip)
			if part < 0: part = Hitbox.sweep(dummy.rig, root, tip, size, skip)
			if part < 0 or not _ray(body.global_position+Vector3.UP, Hitbox.point).is_empty(): continue
			_land(dummy, part, Hitbox.point)
			break
	previous_tip = tip

## Steer so the fist or foot arrives on his actual hitbox. The aim is the
## middle of his trunk in the pose he is in, so a bent or falling body is met.
func _lunge(dt: float) -> void:
	var loose := victim.downed()
	var aim := victim.core()
	var flat: Vector3 = (aim - body.global_position).slide(Vector3.UP)
	if flat.length() > .05:
		forward = flat.normalized()
		body.hero.training_heading = forward
	var share := dt / maxf(dt, impact - age + dt)
	var reach: float = tip_at.z + (.05 if loose else .1)
	var stride := clampf((flat.length()-reach)*share, -32.*dt, minf(32.*dt, lunge_left))
	lunge_left -= maxf(0., stride)
	# Mirrored hooks and rising blows land well off the centre line.
	var side := clampf(-tip_at.x*share, -4.*dt, 4.*dt)
	var motion := forward*stride + Vector3.UP.cross(forward)*side
	if easy and (not body.grounded or place in ["juggle","catch"]):
		var height := aim.y - tip_at.y if loose else victim.global_position.y + clampf(tip_at.y,.7,1.4) - tip_at.y
		motion.y = clampf((height-body.global_position.y)*share, -20.*dt, 16.*dt)
	if body.grounded: motion.y = maxf(0., motion.y)
	_carry(motion)

## Move and slide along whatever is touched. Without the slide, grazing the roof
## by a centimetre would stop a lunge dead and leave the strike short.
func _carry(motion: Vector3) -> void:
	for slide in 3:
		if motion.length_squared() < .000001: return
		var hit: KinematicCollision3D = body.move_and_collide(motion)
		if not hit: return
		motion = hit.get_remainder().slide(hit.get_normal())

func _land(dummy: Target, part: int, at: Vector3) -> void:
	contact = true
	var take: Array = Moves.TAKES[move]
	var zone: int = Hitbox.PARTS[part][3]
	var speed := maxf(closing, dummy.pull_approach.length())
	if dummy == tether and dummy.heavy: speed = maxf(speed, REEL_SPEED)
	var damage := Moves.damage(take[6], speed, dummy.primed, Hitbox.SCALE[zone])
	dummy.primed = false
	var seen: int = stale if dummy == victim else dummy.watch(choice)
	damage = roundi(damage*Henchman.STALE[seen])
	var reaction: String = take[10]
	var push := forward * minf(17., take[9] + speed*.2)
	match reaction:
		"launch": push.y = 8.2
		"down": push.y = -4. if move == "Axe kick" else 3.6
	dummy.hit(damage, push, reaction, zone)
	if dummy == tether: _let_go()
	chain += 1
	total += damage
	combo_left = LINK_TIME
	last = move
	caption = "HE KNOWS THAT ONE" if damage == 0 else move.to_upper() + ("   %d%%" % roundi(Henchman.STALE[seen]*100.) if seen else "") + ("   HEADSHOT" if zone == Hitbox.HEAD else "")
	_impact(dummy, at, take[8] + minf(.05, speed*.0015) + (.02 if zone == Hitbox.HEAD else 0.), damage/30.)
	# An air strike hangs for the follow-up. A swing keeps its momentum.
	if (not body.grounded and body.anchor.is_empty() and place != "swing") or place == "juggle":
		body.velocity = Vector3(body.velocity.x*.3, maxf(body.velocity.y*.2, 3.4), body.velocity.z*.3)

func _impact(dummy: Target, at: Vector3, stop: float, strength: float) -> void:
	freeze = stop
	struck = dummy
	shake = minf(1.3, maxf(shake, .35 + strength*.6))
	burst.global_position = at
	burst_age = 0.
	burst_size = .34 + strength*.36
	burst_roll = randf()*TAU

func _let_go() -> void:
	if web != Web.NONE and web != Web.LOOSE:
		if tether: shot_end = tether.web_point()
		web = Web.LOOSE
		web_age = 0.
	tether = null
	pull_wanted = false

func _clear_to(dummy: Target) -> bool:
	return _ray(body.global_position+Vector3.UP*1.2, dummy.global_position+Vector3.UP).is_empty()

## The shot has arrived. Test the path it flew against every hitbox.
func _strike_web() -> void:
	var from: Vector3 = body.hero.wrist_position(true)
	var shot := (cast_point-from).normalized()
	shot_end = cast_point
	web = Web.LOOSE
	web_age = 0.
	var nearest := INF
	var found: Target = null
	var part := -1
	for dummy in targets:
		var met := Hitbox.sweep(dummy.rig, from, cast_point + shot*.5, .22 if easy else .06)
		if met < 0 or from.distance_to(Hitbox.point) >= nearest or not _ray(from, Hitbox.point).is_empty(): continue
		nearest = from.distance_to(Hitbox.point)
		found = dummy
		part = met
		shot_end = Hitbox.point
	if not found: return
	var zone: int = Hitbox.PARTS[part][3]
	var damage := roundi(5.*Hitbox.SCALE[zone])
	found.level = 0
	found.web(part, shot_end, shot)
	found.hit(damage, shot.slide(Vector3.UP).normalized()*5., "web", zone)
	total += damage
	combo_left = maxf(combo_left, LINK_TIME)
	caption = "TWIP" + ("   HEADSHOT" if zone == Hitbox.HEAD else "")
	_impact(found, shot_end, .05, .15)
	if holding and not found.dead:
		tether = found
		web = Web.LINE
		line_left = LINE_TIME

func _start_pull() -> void:
	_finish_move()
	move = "Yank"
	web = Web.PULLING
	web_age = 0.
	pull_wanted = false
	_face(tether)
	Moves.play(body.hero, move, false, forward)
	age = 0.
	duration = body.hero.player.current_animation_length
	shake = maxf(shake, .3)
	caption = "ZIP IN" if tether.heavy else "PULL"
	if not tether.heavy: tether.begin_pull()

func _step_web(dt: float) -> void:
	holding = holding and Input.is_key_pressed(KEY_T)
	if holding: held_for += dt
	if web == Web.NONE: return
	web_age += dt
	if tether and not _clear_to(tether):
		_let_go()
		return
	match web:
		Web.FLYING:
			# Easy leads a moving target for the few frames the shot is out.
			if easy and victim: cast_point += victim.global_position - victim.previous
			if web_age >= web_flight: _strike_web()
		Web.LINE:
			combo_left = maxf(combo_left, .3)
			if holding: line_left = LINE_TIME
			elif held_for < HOLD_TIME: line_left = 0.
			else: line_left -= dt
			if pull_wanted and move in ["", "Twip"]: _start_pull()
			elif line_left <= 0. or tether.mark <= 0. or tether.global_position.distance_to(body.global_position) > 36.: _let_go()
			elif holding: tether.mark = maxf(tether.mark, 1.)
		Web.PULLING:
			combo_left = LINK_TIME
			if tether.heavy: _reel_self(dt)
			elif not tether.pulled: _let_go()
		Web.LOOSE:
			if web_age > .14: _drop_web()

## Too heavy to move, so the line brings the player in instead.
func _reel_self(dt: float) -> void:
	if move != "Yank":
		if move == "": _let_go()
		return
	var delta: Vector3 = tether.global_position - body.global_position
	var gap := delta.length() - 1.25
	if gap < .1 or web_age > 2.4:
		tether.stun(.7)
		body.velocity = Vector3.ZERO
		_let_go()
		return
	body.velocity = Vector3.ZERO
	var motion := delta.normalized() * minf(gap, minf(REEL_SPEED, 9.+web_age*100.)*dt)
	_carry(motion)

func _process(dt: float) -> void:
	if hud.visible: hud.queue_redraw()
	if outline: outline.visible = active and outlines
	if not active: return
	if outlines: _draw_outlines()
	var camera: Camera3D = body.camera
	shake = maxf(0., shake - dt*4.2)
	var throw := shake*shake*.10
	var beat := Time.get_ticks_msec()*.001
	# Step the view over his shoulder in a fight, or his back hides every hit.
	var close := combo_left > 0. or move != "" or (focus != null and focus.global_position.distance_to(body.global_position) < 5.)
	shoulder = move_toward(shoulder, .85 if close and body.grounded else 0., dt*2.2)
	camera.h_offset = shoulder + throw*sin(beat*83.)
	camera.v_offset = throw*sin(beat*71.+1.3)
	burst_age += dt
	burst.visible = burst_age < .13
	if burst.visible:
		var size := burst_size*(.55+.75*sqrt(burst_age/.13))
		burst.global_basis = camera.global_basis.rotated(camera.global_basis.z, burst_roll).scaled(Vector3.ONE*size)
		burst.transparency = smoothstep(.06, .13, burst_age)
	if web == Web.NONE: return
	var wrist: Vector3 = body.hero.wrist_position(true)
	var end := tether.web_point() if tether else shot_end
	match web:
		# A short bolt of web, not a rope growing out of the wrist.
		Web.FLYING:
			var reach := clampf(web_age/web_flight, .04, 1.)
			end = wrist.lerp(cast_point, reach)
			if not holding: wrist = wrist.lerp(cast_point, maxf(0., reach-.4))
		Web.LOOSE: wrist = wrist.lerp(end, clampf(.5+web_age/.28, 0., .98))
	strand.prepare_surface(wrist, end)

## Key 4. Draws exactly what the hit test reads. Nothing exists until it is used.
func _draw_outlines() -> void:
	if not outline:
		outline = MeshInstance3D.new()
		outline.mesh = ImmediateMesh.new()
		outline.top_level = true
		outline.custom_aabb = AABB(Vector3.ONE*-1e5, Vector3.ONE*2e5)
		var line := StandardMaterial3D.new()
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.vertex_color_use_as_albedo = true
		line.no_depth_test = true
		outline.material_override = line
		add_child(outline)
	outline.global_transform = Transform3D(Basis.IDENTITY, SITE)
	var mesh: ImmediateMesh = outline.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for dummy in targets:
		for i in Hitbox.PARTS.size():
			var row: Array = Hitbox.PARTS[i]
			var span := Hitbox.ends(dummy.rig, i)
			var world: Transform3D = dummy.rig.global_transform
			var a := world*span[0] - SITE
			var b := world*span[1] - SITE
			var radius: float = row[2]*world.basis.get_scale().x
			var up := (b-a).normalized()
			var x := up.cross(Vector3.FORWARD if absf(up.z) < .9 else Vector3.RIGHT).normalized()*radius
			var y := up.cross(x)
			var cap := up*radius
			mesh.surface_set_color([Color("ff5a5a"), Color("ffca6a"), Color("68fff0"), Color("8fb4ff")][row[3]])
			for k in 12:
				var p := x*cos(TAU*k/12.) + y*sin(TAU*k/12.)
				var q := x*cos(TAU*(k+1)/12.) + y*sin(TAU*(k+1)/12.)
				var rows := [[a+p,a+q],[b+p,b+q]]
				if k % 3 == 0: rows.append_array([[a+p,b+p],[a+p,a-cap*.7+p*.7],[a-cap*.7+p*.7,a-cap],[b+p,b+cap*.7+p*.7],[b+cap*.7+p*.7,b+cap]])
				for pair in rows:
					mesh.surface_add_vertex(pair[0])
					mesh.surface_add_vertex(pair[1])
	mesh.surface_end()
