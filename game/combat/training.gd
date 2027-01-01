extends Node3D
## Branch-only practice area. World geometry and the city's population are read-only.
const ArmStrikes = preload("res://combat/arm_strikes.gd")
const AirCombat = preload("res://combat/air_combat.gd")
const Target = preload("res://combat/target.gd")
const MeleeWeb = preload("res://combat/melee_web.gd")
const Links = preload("res://combat/links.gd")
const CombatEnvironment = preload("res://combat/environment.gd")
const Sequence = preload("res://combat/sequence.gd")
const Intent = preload("res://combat/intent.gd")
const Rotation = preload("res://combat/rotation.gd")
const Catalog = preload("res://combat/catalog.gd")
const Moves = preload("res://combat/moves.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Spacing = preload("res://combat/body_spacing.gd")
var last_body_position := Vector3.INF
const Display = preload("res://combat/display.gd")
const Henchman = preload("res://combat/henchman.gd")
const Squad = preload("res://combat/squad.gd")
const Health = preload("res://combat/player_health.gd")
const Opening = preload("res://combat/opening.gd")
const DashContact = preload("res://combat/dash_contact.gd")
const ChargeRoof = preload("res://combat/training_roof.gd")
const CREW_MOST := 4
# Seconds of quiet after the roof is cleared before the next crew arrives.
const REMATCH := 7.
const Silk = preload("res://web_rig.gd")
const SITE := Vector3(-3174., 56.82, -3344.)
const ENTER := 54.
const EXIT := 80.
const FRESH_MS := 250
const BUFFER_MS := 300
const Dodge = preload("res://combat/dodge.gd")
const Rhythm = preload("res://combat/rhythm.gd")
const RETICLE := Vector2(.5, .45)
const VOLLEY_RADIUS := 8.
const LINK_TIME := 1.15
const LUNGE_SPEED := 14.
const WEB_SPEED := 125.
const AIM_GRACE_MS := 200
const WEB_RANGE := 46.
const LINE_RANGE := WEB_RANGE + 2.
const WEB_ASSIST := 1.35
# Expand acquisition on a regular swing only. The kick still needs contact.
const SWING_KICK_ASSIST := 1.75
# A press shorter than this is one shot. Longer keeps the line.
const HOLD_MS := 220
# How long a released line waits for the second press.
const LINE_TIME := 1.6
const REEL_SPEED := 27.
enum Web { NONE, FLYING, LINE, PULLING, LOOSE }
var host
var body
var hud
var targets: Array[Target] = []
var melee_web := MeleeWeb.new()
var strike_silk := preload("res://combat/strike_silk.gd").new()

var exchange := preload("res://combat/web_exchange.gd").new()
var auto_strands: Array[WebRig3D] = []
var strand: WebRig3D
var burst: MeshInstance3D
var burst_age := INF
var burst_size := 1.
var burst_roll := 0.
var easy := true
var heavy := false
var active := false
var focus: Target
var aim_until := 0
var victim: Target
var chain := 0
var total := 0
var combo_left := 0.
var arm_strikes := ArmStrikes.new()
var rotation_bank := Rotation.new()
var environment := CombatEnvironment.new()
var rescue := preload("res://combat/rescue.gd").new()
var air := AirCombat.new()
var cinematic := preload("res://combat/impact_time.gd").new()
var impact_audio := preload("res://combat/impact_audio.gd").new()
var throwables := preload("res://combat/throwables.gd").new()
var object_action := ""
var dodge_link := false
var finish := preload("res://combat/finish.gd").new()
var strike_direction := 0
var precise_link := false
var counter: Target
var counter_move := ""
var sequence := Sequence.new()
var inputs := Intent.new()
var combat_time := 0.
var release_time := 0.
var last_strike := ""
var link_target: Target
var beat := 0
var mirrored := false
var rate := 1.
var connected := false
var observed: Array[Target] = []
var caption := ""
var web_assist := ""
var move := ""
var place := ""
var rhythm := Rhythm.new()
var dodge := Dodge.new()
var dash_contact := DashContact.new()
var _dash_pending: Array[Dictionary] = []
var held_ms := 0
var queued_direction := 0
var queued_airborne := false
var queued_target: Target
var queued_ms := 0
var queued_aim := Vector3.FORWARD
var level := 0
var intent := ""
var cast_left := true
var caught: Array[Target] = []
var age := 0.
var duration := 0.
var impact := 0.
var contact := false
var spent_hit := false
var limb := ""
var previous_tip := Vector3.ZERO
var forward := Vector3.FORWARD
var attack_origin := Vector3.ZERO
var approach := Vector3.ZERO
var lunge_left := 0.
var stance := false
const GwenTrial = preload("res://combat/gwen_trial.gd")
var gwen_trial: GwenTrial
const ReviewTrial = preload("res://combat/review_trial.gd")
const ReviewClip = preload("res://combat/review_gs.gd")
const ReviewCombat = preload("res://combat/review_combat.gd")
var review_trial: ReviewTrial
var review := ReviewCombat.new()
var reviewed_cast := false
var solo_full := 0
var linked_heavy := 0
var gwen_context := preload("res://combat/gwen_context.gd").new()
# Hitstop holds the striker and the struck body together for a few frames.
var freeze := 0.
var freeze_brake := true
var struck: Target
var shake := 0.
var shoulder := 0.
var pending := 0
var branch := 0
var queued_until := 0
var strike_left := 0.
var last_direction := 0
var last_press := -1000
var direction_target: Target
var branch_target: Target
var charging_on_line := false
var swing_side := false
var from_joint := ""
var tip_at := Vector3.ZERO
var web := Web.NONE
var web_age := 0.
var web_flight := .1
var tether: Target
var reel_heavy := false
var release_reel := false
var auto_reel_pending := false
var reel_attack := false
var reel_speed := 0.
var pull_wanted := false
var line_left := 0.
var tap_target: Target
var tap_left := 0.
var reel_queued := false
var strike_after_cast := false
var sweep_target: Target
var manual_branch := ""
var web_pressed_at := -1
var web_released_at := -1
var holding: bool:
	get: return web_pressed_at >= 0 and web_released_at < 0
var web_origin := Vector3.ZERO
var web_delta := Vector3.ZERO
var shot_end := Vector3.ZERO
var outline: MeshInstance3D
var outlines := false
var squad: Squad
var health := Health.new()
# Beaten henchmen lie here, out of reach of every strike and web.
var beaten: Array[Target] = []
var crew := 2
var cleared := 0.
var cast_point := Vector3.ZERO
var launch_point := Vector3.ZERO
var queued_web: Target
var queued_part := -1
var queued_ray := Vector3.ZERO
var cast_target: Target
var cast_part := -1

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
	environment.arena = self
	finish.arena = self
	impact_audio.setup()
	rescue.arena = self
	if body.has_method("combat_follow"): body.combat_pursuit = try_follow_launch
	body.combat_opening.blocked = blocked
	body.combat_opening.charge.crew = _charge_crew
	body.combat_opening.charge.acquire = _charge_target
	body.combat_opening.swing = _try_swing_kick
	body.dash_started.connect(_on_dash_started)
	if body.has_signal("combat_departed"): body.combat_departed.connect(interrupt_sequence)
	body.dash_segment.connect(_on_dash_segment)
	body.dash_discarded.connect(_discard_dash)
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
	throwables.heave_only = gwen_trial != null
	throwables.setup(self)
	squad = Squad.new()
	add_child(squad)
	squad.setup(self)

func _auto_strand(index: int) -> WebRig3D:
	while auto_strands.size() <= index:
		var silk := Silk.new()
		silk.render_thin_strand = true
		silk.strand_scale = 1.22
		add_child(silk)
		silk.set_physics_process(false)
		auto_strands.append(silk)
	return auto_strands[index]

func threat() -> float:
	return squad.threat if active and not health.state == "dead" else 0.

## False while he is on his back, so nobody shoots or kicks a man who is down.
func recovering() -> bool:
	return health.state == "up" and health.clock <= .65

func player_open() -> bool:
	return health.open()

# Called only during the active sweep of an unspent melee strike.
func perfect_evade(who: Henchman, start: Vector3, end: Vector3, radius: float, live_hit: bool) -> bool:
	if not body.combat_dodging or not dodge.perfect(age) or not health.open(): return false
	if who.dead or who not in targets or not who.strike or who.struck_player: return false
	var feet: Vector3 = body.global_position if live_hit else dodge.departure
	var delta: Vector3 = feet-who.global_position
	if absf(delta.y) > 1. or delta.length() > who.STRIKES[who.strike][3]+.85: return false
	if delta.slide(Vector3.UP).normalized().dot(who.global_basis.z) < .25: return false
	var pair := Geometry3D.get_closest_points_between_segments(start,end,feet+Vector3.UP*squad.BODY_LOW,feet+Vector3.UP*squad.BODY_HIGH)
	if pair[0].distance_to(pair[1]) >= radius or not squad.sight(who.chest(),pair[1]): return false
	dodge.claim(who)
	# Plant close enough for the return blow on a lateral slip. A backward
	# evade still takes the player out of reach when it opens a big gap.
	if absf(dodge.travel.normalized().dot(delta.normalized())) < .65:
		dodge.travel = dodge.travel.limit_length(1.25)
	finish.reward(who,false,false,true,0.,25)
	cinematic.trigger("dodge")
	_opening_hit(who)
	return true

func hurt(kind: String, amount: int, way: Vector3, at: Vector3, source: Target = null) -> void:
	if body.combat_dodging and Dodge.evades(age): return
	var attack: String = "Bullet" if kind == "bullet" else (source.strike if source else "")
	if not health.hurt(kind, amount, way, attack, at): return
	_opening_hit(source if kind == "bullet" else squad.brawler)
	burst.global_position = at
	burst_age = 0.
	burst_size = .8 if kind == "bullet" else .5
	burst_roll = randf()*TAU
	shake = 1.3 if kind == "bullet" else .8

## The run is over. Back to the roof with a fresh crew.
func restart() -> void:
	rhythm = Rhythm.new()
	health.reset()
	_clear_crew()
	host.nyc.teleport(SITE + Vector3(0., .3, 9.), 0.)
	active = false

func rescue_cast(at: Vector3) -> void:
	if gwen_trial: return
	if move or health.busy() or pending or rhythm.charging or throwables.active or web != Web.NONE: return
	if not body.grounded or not body.anchor.is_empty() or not _can_attack(): return
	forward = (at-body.global_position).slide(Vector3.UP).normalized()
	if forward.is_zero_approx(): return
	move = "Safety"
	age = 0.
	stance = false
	Moves.play(body.hero,"Twip",false,forward, false, Rhythm.COMBAT_RATE)
	duration = body.hero.player.current_animation_length/Rhythm.COMBAT_RATE

func rescue_strand():
	var line := Silk.new()
	line.render_thin_strand = true
	line.strand_scale = 2.2
	add_child(line)
	line.set_physics_process(false)
	return line

func _clear_crew() -> void:
	throwables.clear()
	cinematic.reset()
	finish.clear()
	rescue.clear()
	environment.clear()
	body.combat_opening.reset()
	dash_contact.reset()
	cancel()
	squad.clear()
	for dummy in targets + beaten: dummy.queue_free()
	targets.clear()
	beaten.clear()
	focus = null
	aim_until = 0
	cleared = 0.

## Take the beaten out of the fight. Clearing the roof treats his wounds.
func _count_down(dt: float, real_dt: float) -> void:
	for i in range(targets.size()-1, -1, -1):
		var who := targets[i]
		if who == struck: continue
		rescue.track(who,who.global_position)
		rescue.catch_fall(who)
		if not who.dead: continue
		if tether == who: _break_line()
		if focus == who: focus = null
		if pending == KEY_R and queued_target == who: pending = 0
		if victim == who: victim = null
		if cast_target == who: cast_target = null
		squad.leave(who)
		targets.remove_at(i)
		if not rescue.owns(who): beaten.append(who)
		if targets.is_empty():
			if place == "finish":
				if pending == KEY_R: pending = 0
				rhythm.charging = false
			cleared = REMATCH
			health.treat()
	for i in range(beaten.size()-1,-1,-1):
		var who := beaten[i]
		rescue.track(who,who.global_position)
		_step_target(who,dt)
		if rescue.catch_fall(who): beaten.remove_at(i)
	if cleared > 0.:
		cleared = maxf(0., cleared-real_dt)
		if cleared == 0.:
			_clear_crew()
			enter()

func _warm_takes() -> void:
	# Fit two clips per frame while the opening hides the roof. Reflected
	# variants still bind on demand to the current suit.
	var count := 0
	for take in Moves.TAKES:
		if Moves.TAKES[take][6] or take in ["Object pull","Object hold","Yank","Stance","Combat walk","Power pose","Combat landing","Defeat","Hurt 1","Hurt 2","Hurt heavy","Shot","Kip up"]:
			if Catalog.home(take) >= 0: Catalog.profile(body.hero, take, false)
			else: Moves.prepare(body.hero, take, false)
			count += 1
			if count%2 == 0: await get_tree().process_frame
	if count%2: await get_tree().process_frame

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
	for overlay in [null, Target.glare, Target.wrap]:
		var sample: Node3D = Target.HENRY.instantiate()
		stage.add_child(sample)
		var skin: MeshInstance3D = sample.get_node("Turn/Skeleton3D/Body")
		skin.material_override = Target.skin
		skin.material_overlay = overlay
	for piece in [[Henchman.RIFLE, Henchman.steel], [Target.patch_mesh, Target.patch], [Target.cast_mesh, Target.cast_material], [burst_mesh, null], [Squad.rod, Squad.streak], [Squad.rod, Squad.warning]]:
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
	await _warm_takes()
	for pair in Dodge.OPTIONS.values():
		for row in pair: Moves.prepare(body.hero, row[0], row[1])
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

func _web_exchange_live() -> bool:
	return pending == KEY_T or move == "Twip" or web in [Web.LINE,Web.FLYING,Web.PULLING] or can_reconnect()

func click_route() -> Opening.Mouse:
	if gwen_trial or not body.anchor.is_empty() or not _live_deck(): return Opening.Mouse.DEFAULT
	if holding or (is_instance_valid(focus) and not focus.dead) or _web_exchange_live(): return Opening.Mouse.WEB
	return Opening.Mouse.SWING

func handle(event: InputEvent) -> void:
	if not active: return
	# An aimed shot or follow-up shares T's buffer. A fresh off-target
	# press on the roof must keep its swing even if a foe crosses the aim.
	var mouse := event is InputEventMouseButton
	if mouse:
		if event.button_index != MOUSE_BUTTON_LEFT: return
		var opening: Opening = body.combat_opening
		if not event.pressed:
			if opening.mouse_web and not Input.is_key_pressed(KEY_T):
				_release_web(Time.get_ticks_msec())
			opening.mouse = Opening.Mouse.DEFAULT
			return
		opening.mouse = Opening.Mouse.DEFAULT if event.shift_pressed else click_route()
		if not opening.mouse_web: return
		if Input.is_key_pressed(KEY_T): return
		event = InputEventKey.new()
		event.keycode = KEY_T
		event.pressed = true
	if not (event is InputEventKey) or event.echo or blocked(): return
	if event.keycode == KEY_U:
		if not event.pressed or rhythm.ultimate > 0. or rhythm.charging: return
		if review.volley.targets_for(self).is_empty(): return
	if review_trial and event.keycode in [KEY_6,KEY_7,KEY_8,KEY_9]:
		if event.pressed: review_trial.input(self,event.keycode)
		host.get_viewport().set_input_as_handled()
		return
	if gwen_trial and event.keycode in [KEY_6,KEY_7,KEY_T,KEY_U]:
		if event.pressed:
			if event.keycode == KEY_6: gwen_trial.expanded = not gwen_trial.expanded
			if event.keycode == KEY_7: gwen_trial.preview(self)
		host.get_viewport().set_input_as_handled()
		return
	if not Dodge.OPTIONS.has(event.keycode) and event.keycode not in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_R,KEY_T,KEY_U]: return
	var now := Time.get_ticks_msec()
	if not event.pressed:
		dodge.release(event.keycode)
		if event.keycode == KEY_T and not body.combat_opening.mouse_web: _release_web(now)
		if event.keycode == KEY_R and rhythm.charging:
			rhythm.charging = false
			if pending != KEY_R and move != "Arm volley":
				queued_ms = clampi(now-rhythm.pressed_at, 0, Rhythm.FULL)
				queued_direction = branch
				queued_airborne = not body.grounded
				queued_target = branch_target
				queued_aim = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
				_queue(KEY_R, now)
			host.get_viewport().set_input_as_handled()
		return
	if throwables.active and event.keycode in [KEY_R,KEY_T,KEY_U]: return
	if place == "crowd_zip" and melee_web.waiting and event.keycode in [KEY_R,KEY_T,KEY_U]:
		interrupt_sequence("new input")
	# A forward roll can start between the two key events. Keep travel already
	# made, but give a simultaneous strike the rest of the roll.
	if (event.keycode == KEY_R and (pending == KEY_W or (body.combat_dodging and dodge.rolling_key == KEY_W))
			and dodge.launch_chord(now) and not tether and not health.busy()):
		if body.combat_dodging: _finish_move()
		pending = 0
		last_direction = KEY_W
		last_press = now
		direction_target = _front_target()
	if Dodge.OPTIONS.has(pending) and event.keycode in [KEY_R,KEY_T,KEY_U]: return
	if not Dodge.OPTIONS.has(event.keycode): dodge.clear_tap()
	match event.keycode:
		KEY_W, KEY_A, KEY_S, KEY_D:
			if event.keycode == KEY_W and rhythm.charging and not charging_on_line and body.grounded:
				branch = KEY_W
				branch_target = _front_target()
				dodge.clear_tap()
				return
			if Dodge.OPTIONS.has(pending) or pending == KEY_T or web in [Web.FLYING,Web.LINE,Web.PULLING]:
				dodge.clear_tap()
			elif dodge.press(event.keycode, now) and _can_dodge():
				last_press = -1000
				direction_target = null
				var linked := sequence.count > 0 and combat_time-sequence.last_hit <= LINK_TIME
				interrupt_sequence("evade")
				dodge_link = linked
				_queue(event.keycode, now)
				host.get_viewport().set_input_as_handled()
				return
			last_direction = event.keycode
			last_press = now
			# Sample the target before a movement key starts steering the body.
			direction_target = _front_target()
			return
		KEY_1: easy = not easy
		KEY_2:
			heavy = not heavy
			for i in targets.size(): targets[i].set_heavy((i == 1) != heavy)
		KEY_3:
			rhythm = Rhythm.new()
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
			# Remember a second press through the cast, flight and hitstop.
			# Explicit R always wins over a T follow-up or automatic reel.
			if review.allows(self,"P") and not rhythm.charging and (pending != KEY_R or auto_reel_pending) \
					and _web_exchange_live():
				if web_released_at >= 0 and _web_ms() >= HOLD_MS and (web != Web.PULLING or move == "Yank"):
					review.follow = "P12"
				elif _web_ms() < HOLD_MS and (review_trial or review.every("draw",3)):
					review.follow = "P19"
			if cinematic.target:
				_release_frame()
				_select_target()
			if web == Web.LINE:
				if not holding and _web_ms() < HOLD_MS and _valid_tether():
					tether.velocity += web_delta
					web_delta = Vector3.ZERO
				pull_wanted = true
				inputs.push(KEY_T,0,combat_time)
			elif pending == KEY_T or web == Web.FLYING or (move == "Twip" and not contact):
				reel_queued = true
			elif can_reconnect() and _clear_to(tap_target) and (not focus or focus == tap_target or rhythm.shot > 0.):
				try_reconnect()
			elif rhythm.shot <= 0. and web not in [Web.FLYING, Web.PULLING] and move != "Twip":
				tap_target = null
				reel_queued = false
				review.follow = ""
				review.air_shot = null
				web_pressed_at = now
				release_reel = false
				web_released_at = -1
				_snapshot_web()
				_queue(KEY_T, now)
		KEY_U:
			_queue(KEY_U, now)
		KEY_R:
			if move == "Arm volley" or rhythm.charging: return
			review.follow = ""
			if auto_reel_pending:
				# The player can still choose a charge or direction during Yank.
				auto_reel_pending = false
				if pending == KEY_R: pending = 0
			if place == "finish" and (targets.is_empty() or (targets.size() == 1 and targets[0].dead)): return
			if health.busy():
				var approaching := _front_target()
				if not health.try_recovery_counter(approaching): return
				counter = approaching
				counter_move = "Leg sweep"
			sweep_target = null
			rhythm.charging = true
			rhythm.pressed_at = now
			branch = last_direction if now - last_press <= FRESH_MS else 0
			if not branch and body.grounded and Input.is_key_pressed(KEY_W):
				branch = KEY_W
				direction_target = null
			# A held web identifies its own target beyond melee range.
			branch_target = direction_target if branch and direction_target else _front_target()
			charging_on_line = tether != null or pending == KEY_T or web == Web.FLYING or (move == "Twip" and not contact)
			if tether: branch_target = tether
			last_press = -1000
		_: return
	if not mouse: host.get_viewport().set_input_as_handled()

func incoming_melee(who: Henchman) -> float:
	if not who.strike or who.struck_player or who.dead or who.actor.speed_scale <= 0.: return INF
	if not health.open() or body.combat_dodging or not _can_attack(): return INF
	var row: Array = who.STRIKES[who.strike]
	var lead: float = row[0]-who.strike_age
	if lead <= -Henchman.CONTACT_LATE: return INF
	var delta: Vector3 = who.global_position-body.global_position
	var flat := delta.slide(Vector3.UP)
	var heading: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
	if absf(delta.y) > 1. or flat.length() > row[3]+.85 or heading.dot(flat.normalized()) < .5: return INF
	if not _clear_to(who): return INF
	return maxf(0.,(lead-Henchman.CONTACT_EARLY)/who.actor.speed_scale)

func _start_finish() -> bool:
	# Finishers require a standing base, including the two-hit heavy route.
	if not body.grounded:
		finish.pending = null
		return false
	var who := finish.take()
	if not who: return false
	var style := finish.offer(who)
	interrupt_sequence("finish")
	_finish_move()
	if not finish.commit(who,style): return false
	victim = who
	move = "Inverted finish" if gwen_trial else finish.move_name()
	if style == "Collision" and review.allows(self,"B") and review.people.can_start(self,who,"B13"):
		move = "B13"
	rotation_bank.record_external(move)
	place = "finish"
	level = 2
	age = 0.
	mirrored = false
	manual_branch = ""
	intent = "finish"
	spent_hit = false
	var delta: Vector3 = who.global_position-body.global_position
	queued_aim = delta.slide(Vector3.UP).normalized()
	_play_strike(delta,true,false)
	return true

func _queue(key: int, now: int) -> void:
	# T can come up during hitstop, before the next unfrozen request.
	if key == KEY_R:
		if pending == KEY_T:
			strike_after_cast = true
			release_time = combat_time
			return
		if web == Web.LINE and holding: pull_wanted = true
		elif tap_left > 0. and web in [Web.NONE,Web.LOOSE] and inputs.suffix([KEY_T]):
			if not try_reconnect(false):
				inputs.clear()
				return
	pending = key
	if key == KEY_R:
		strike_left = BUFFER_MS*.001
		release_time = combat_time
	else: queued_until = now + BUFFER_MS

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
		if crew == 3 and i < 2:
			dummy.disarm()
			dummy.mind = Henchman.Mind.PATROL
		targets.append(dummy)
		squad.members.append(dummy)
	if not squad.nav.ready: squad.nav.setup(homes[0])
	throwables.enter()
	if gwen_trial or (review_trial and review_trial.family == "B"): finish.focus = 50
	active = true

func leave() -> void:
	rhythm = Rhythm.new()
	health.reset()
	_clear_crew()
	active = false
	shake = 0.
	shoulder = 0.
	body.combat_scale = 1.
	body.camera.h_offset = 0.
	body.camera.v_offset = 0.

func _finish_move() -> void:
	body.combat_opening.kicking = false
	strike_silk.clear()
	if move == "P20": throwables.end_zip()
	review.clear(self)
	exchange.clear()
	air.closing = false
	if finish.target: finish.cancel()
	air.release()
	if move in ArmStrikes.PATTERNS: arm_strikes.clear()
	body.combat_dodging = false
	observed.clear()
	melee_web.clear()
	web_assist = ""
	if move == "Arm volley":
		caught.clear()
	body.hero.training_heading = Vector3.ZERO
	stance = false
	if _committed_line() and tether:
		tether.release_pull()
		_let_go()
	reel_attack = false
	place = ""
	victim = null
	move = ""

# Losing a committed line must not turn its queued R into a free swing
# at a bystander. Ordinary follow-ups after a landed beat stay buffered.
func can_reconnect() -> bool:
	return tap_left > 0. and is_instance_valid(tap_target) and tap_target in targets and not tap_target.dead and tap_target.bound <= 0. and tap_target.mark > 0. and tap_target.global_position.distance_to(body.global_position) <= LINE_RANGE

func try_reconnect(second_t := true) -> bool:
	if not can_reconnect() or not _clear_to(tap_target): return false
	var who := tap_target
	tap_target = null
	tap_left = 0.
	sweep_target = null
	if second_t: inputs.push(KEY_T,0,combat_time)
	cast_target = who
	tether = who
	web = Web.LINE
	line_left = LINE_TIME
	pull_wanted = true
	return true

func _committed_line() -> bool:
	return reel_attack or place in AirCombat.TETHERED or manual_branch in ["strike","reel_strike","uppercut","swing_kick"]

func _break_line() -> void:
	review.follow = ""
	review.air_shot = null
	inputs.clear()
	tap_target = null
	reel_queued = false
	if rhythm.charging and charging_on_line:
		rhythm.charging = false
		branch_target = null
	if pending == KEY_R and (web == Web.LINE or move == "Yank" or _committed_line()): pending = 0
	_drop_web()
	if move == "Yank" or _committed_line():
		_finish_move()
		manual_branch = ""
		sequence.clear()

func _drop_web() -> void:
	if web in [Web.LINE,Web.PULLING,Web.FLYING]: review.follow = ""
	auto_reel_pending = false
	if web in [Web.LINE, Web.PULLING] and move not in ArmStrikes.PATTERNS: arm_strikes.clear()
	web_delta = Vector3.ZERO
	cast_target = null
	if tether: tether.release_pull()
	tether = null
	web = Web.NONE
	pull_wanted = false
	line_left = 0.
	strand.clear_visual()

func _break_combo() -> void:
	exchange.behind = null
	link_target = null
	chain = 0
	total = 0
	caption = ""

func can_follow_launch() -> bool:
	var who: Target = air.launch_target
	if not active or blocked() or health.busy() or not _can_attack() or not body.grounded or combat_time > air.expires+.000001: return false
	if tether or air.grip or not body.has_method("combat_follow"): return false
	if not is_instance_valid(who) or who.dead or who not in targets or not who.downed() or not _clear_to(who): return false
	var gap: float = who.global_position.distance_to(body.global_position)
	if gap > 4. or (who.velocity.y <= 0. and gap > 2.5): return false
	return not who.is_on_floor() or who.velocity.y > 0.

func _follow_hit(who: Target) -> bool:
	air.launch_target = who
	air.expires = combat_time+.72
	if not can_follow_launch() or not body.combat_follow(who.global_position): return false
	# The launch still owns its recovery and any input buffered through it.
	air.pursue(who,body,true)
	return true

func try_follow_launch() -> bool:
	if not can_follow_launch(): return false
	var who: Target = air.launch_target
	if not body.combat_follow(who.global_position): return false
	interrupt_sequence("pursuit")
	air.pursue(who,body)
	return true

func interrupt_sequence(_reason: String) -> void:
	review.follow = ""
	review.post = false
	review.air_shot = null
	if review.arms.take == "I31": review.arms.clear()
	if not active or health.busy(): return
	if _reason not in ["finish","pursuit"]: _cancel_impact()
	finish.cancel()
	counter = null
	counter_move = ""
	air.clear()
	if body.has_method("combat_air_hit"): body.combat_float = 0.
	throwables.cancel()
	dodge_link = false
	dodge.begin(body.global_position)
	sweep_target = null
	tap_target = null
	strike_after_cast = false
	reel_queued = false
	if move in ["Twip","Yank"] or _committed_line():
		_drop_web()
		_finish_move()
		manual_branch = ""
	sequence.clear()
	inputs.clear()
	if move in ["Safety","Review"] or review.arms.take == "I26" or (move in Moves.TAKES and Moves.TAKES[move][6]):
		_finish_move()
		_break_combo()
		if struck: struck.resume()
		struck = null
		freeze = 0.
	pending = 0
	rhythm.charging = false
	queued_target = null

func cancel() -> void:
	gwen_context.reset()
	review.follow = ""
	review.air_shot = null
	review.post = false
	last_body_position = Vector3.INF
	_cancel_impact()
	finish.cancel()
	air.clear()
	if body.has_method("combat_air_hit"): body.combat_float = 0.
	strike_after_cast = false
	throwables.cancel()
	dodge_link = false
	dodge.begin(body.global_position)
	counter = null
	counter_move = ""
	tap_target = null
	reel_queued = false
	sweep_target = null
	manual_branch = ""
	sequence.clear()
	inputs.clear()
	arm_strikes.clear()
	_discard_dash()
	dodge.clear_tap()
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
	rhythm.charging = false
	queued_target = null
	queued_web = null
	web_pressed_at = -1
	release_reel = false
	web_released_at = -1

func _can_dodge() -> bool:
	return (body.grounded and body.anchor.is_empty() and not health.busy()
		and not body.combat_dodging and web not in [Web.FLYING, Web.PULLING]
		and move != "Arm volley" and _can_attack())

func _begin_dodge(key: int) -> void:
	var look: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
	if look.is_zero_approx(): look = body.facing
	var row := dodge.choose(key, look)
	_drop_web()
	body.combat_dodging = true
	dodge.begin(body.global_position)
	body.velocity.x = 0.
	body.velocity.z = 0.
	move = "Cartwheel kick" if gwen_trial else row[0]
	var retreat := review.dodge(self) if key == ReviewClip.DODGE_KEY else ""
	if retreat:
		move = retreat
		var speed := 2. if move == "GS02" else 1.4
		ReviewClip.play(body.hero,move,look,false,speed)
		duration = body.hero.player.current_animation_length/speed
		return
	Moves.play(body.hero, move, row[1], look, false, Rhythm.COMBAT_RATE)
	duration = body.hero.player.current_animation_length/Rhythm.COMBAT_RATE

func _dodge_counter() -> bool:
	var who: Target = dodge.attacker
	if not is_instance_valid(who) or who not in targets or who.dead or who.downed(): return false
	var delta: Vector3 = who.global_position-body.global_position
	if absf(delta.y) > .85 or delta.length() > 2.8 or not _clear_to(who): return false
	var heading := delta.slide(Vector3.UP).normalized()
	if heading.is_zero_approx(): return false
	victim = who
	level = 1
	mirrored = false
	queued_aim = heading
	_aim_strike(delta,false)
	var options := _eligible(["Cartwheel kick"] if gwen_trial else ["Slip counter","Cartwheel kick"],"counter",0)
	victim = null
	if options.is_empty(): return false
	_finish_move()
	victim = who
	move = rotation_bank.pick("counter",1,options.keys(),[])
	place = "counter"
	held_ms = Rhythm.HEAVY-1
	age = 0.
	intent = "evade"
	strike_direction = 0
	precise_link = true
	spent_hit = false
	sequence.begin(level,"close",who,combat_time)
	sequence.current = move
	sequence.count = int(dodge_link)
	sequence.timed = true
	last_strike = move
	_play_strike(delta,true,false)
	return true

func _step_dodge(dt: float) -> void:
	if not body.grounded or not body.anchor.is_empty():
		_finish_move()
		return
	# Exit the travel only when a fitted counter can take over.
	var exit_at := duration*.78
	if move == "GS02": exit_at = ReviewClip.GS_EXIT/2.
	elif move == "H33": exit_at = ReviewClip.H_EXIT/1.4
	elif not gwen_trial: exit_at = Moves.COUNTER_EXIT[move]/Rhythm.COMBAT_RATE
	if dodge.attacker and age >= exit_at and age-dt < exit_at and pending in [0,KEY_R]:
		if _dodge_counter(): return
	var step := Dodge.progress(age/duration) - Dodge.progress((age-dt)/duration)
	if step > 0.:
		# Stop short of drops. The normal body sweep handles solid obstacles.
		var motion := dodge.travel * step
		var ahead: Vector3 = body.global_position + motion + motion.normalized()*.32
		var floor_hit := _ray(ahead+Vector3.UP*.35, ahead-Vector3.UP*.55)
		if environment.rebound(motion): return
		if floor_hit and floor_hit.normal.y > .7: _carry(motion)
	if age >= duration: _finish_move()

func _opening_hit(who: Target) -> void:
	if not who: return
	var distance: float = body.global_position.distance_to(who.global_position)
	if distance <= Opening.RANGE:
		body.combat_opening.update(0., true, distance)
	if who.dead: _update_opening(0.)

func _update_opening(dt: float) -> void:
	var opening: Opening = body.combat_opening
	if opening.state == Opening.State.SPENT: return
	var nearest := INF
	var alert := false
	for who: Henchman in targets:
		if who.dead: continue
		var distance: float = body.global_position.distance_to(who.global_position)
		nearest = minf(nearest, distance)
		if alert or opening.state != Opening.State.IDLE or distance > Opening.RANGE: continue
		if who.unseen <= 1. and who.mind in [Henchman.Mind.CHASE, Henchman.Mind.ATTACK, Henchman.Mind.SHOOT, Henchman.Mind.COVER]:
			alert = _clear_to(who)
	opening.update_alert(dt, alert, nearest, body.grounded, body.velocity.length())

func _can_attack() -> bool:
	return not (body.dash_age < 1.2 or body.wall_run.active or body.access.active() or body.grind.active
		or body.thread_gap.active or body.sling.active or body.web_moves.pulling()
		or body.web_moves.zipping() or body.pole.active or body.facade.active
		or body.actions.skim or body.actions.goal or body.flow.wings.active
		or body.street.carrying() or body.flair.move >= 0)

func _charge_crew() -> bool:
	return _live_deck() and not health.busy()

func _live_deck() -> bool:
	if not active or not host.ready_for_play or blocked(): return false
	if not ChargeRoof.over_deck(body.global_position): return false
	for dummy in targets:
		if not dummy.dead: return true
	return false

func _charge_target() -> Target:
	var best: Target
	var score := INF
	for dummy in targets:
		if dummy.dead or not ChargeRoof.over_deck(dummy.global_position): continue
		var line: Vector3 = (dummy.global_position-body.global_position).slide(Vector3.UP)
		var alignment: float = body.look.dot(line.normalized())
		if alignment < 0. and line.length() > 1.: continue
		var cost: float = (1.-alignment)*34.+line.length()*.36
		if cost >= score or not _ray(body.global_position+Vector3.UP, dummy.core()).is_empty(): continue
		score = cost
		best = dummy
	return best

# A regular mouse swing can lead into a kick only after takeoff. Look
# partway down the arc, allowing a small steering correction as we close.
func _in_swing_path(offset: Vector3, travel: Vector3) -> bool:
	var heading := travel.normalized()
	var ahead := offset.dot(heading)
	var reach := clampf(2.5 + travel.length() * .45, 5., 11.)
	if ahead < .35 or ahead > reach * SWING_KICK_ASSIST: return false
	var height := 4. + clampf(-body.velocity.y * .2,0.,2.)
	if absf(offset.y) > height * SWING_KICK_ASSIST: return false
	var side := offset.slide(Vector3.UP) - heading * ahead
	return side.length() <= minf(3.2, 1.35 + .3 * ahead) * SWING_KICK_ASSIST

# Q and Shift-click can start a kick on foot. For a regular swing, keep
# the environment line until a reachable opponent enters the flight path.
func _try_swing_kick() -> bool:
	var riding: bool = body.combat_opening.mouse == Opening.Mouse.SWING and not Input.is_key_pressed(KEY_Q)
	var travel: Vector3 = body.velocity.slide(Vector3.UP)
	# The first assisted catch on the deck has only 20% propulsion.
	if riding and (body.anchor.is_empty() or body.rope_time < .08 or travel.length() < 1.25 / SWING_KICK_ASSIST): return false
	if not _charge_crew() or gwen_trial or review_trial or not _can_attack(): return false
	if pending or move or object_action or rhythm.charging or freeze > 0. or body.combat_dodging: return false
	if web not in [Web.NONE,Web.LOOSE] or holding or throwables.active or finish.pending: return false
	var who: Target
	var nearest := 28. * 28.
	for other in targets:
		if other.dead or other.pulled or other.gripping or other.bound > 0. or other.downed(): continue
		if not ChargeRoof.over_deck(other.global_position): continue
		var offset: Vector3 = other.global_position-body.global_position
		if riding and not _in_swing_path(offset,travel): continue
		var gap := offset.length_squared()
		if gap >= nearest or not _clear_to(other): continue
		who = other
		nearest = gap
	if not who: return false
	if not body.anchor.is_empty(): body.detach(false)
	_finish_move()
	air.clear()
	sequence.clear()
	inputs.clear()
	manual_branch = ""
	victim = who
	move = review.pick(self,["H16","H18","H20"])
	var delta: Vector3 = who.global_position-body.global_position
	queued_aim = delta.slide(Vector3.UP).normalized()
	body.velocity = Vector3.ZERO
	held_ms = 0
	level = 0
	age = 0.
	mirrored = false
	spent_hit = false
	strike_direction = 0
	precise_link = false
	place = "swing_kick"
	intent = move
	sequence.begin(level,"air",who,combat_time)
	sequence.current = move
	_play_strike(delta,false,false)
	if not move: return false
	if riding: review.lines.carry_swing(travel)
	rotation_bank.record_external(move)
	last_strike = move
	lunge_left = 0.
	body.combat_opening.kicking = true
	return true

func _on_dash_started() -> void:
	if active and not health.busy(): cancel()

func _discard_dash() -> void:
	body.combat_opening.charge.stop(body)
	_dash_pending.clear()

# Traversal runs first. Capture its time window now, but wait until step/hold
# has updated every target's previous and current position for this tick.
func _on_dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float) -> void:
	if not active or not host.ready_for_play or blocked() or health.busy():
		_discard_dash()
		return
	var tick: Vector2 = body.dash_tick
	var charge = body.combat_opening.charge
	_dash_pending.append({
		"id": id, "start": start, "end": end, "frame": Engine.get_physics_frames(),
		"kind": charge.kind, "power": charge.power,
		"first": inverse_lerp(tick.x, tick.y, from_age), "last": inverse_lerp(tick.x, tick.y, to_age),
	})

func _resolve_dash_segments() -> void:
	if _dash_pending.is_empty(): return
	for segment in _dash_pending:
		if segment.frame != Engine.get_physics_frames() or health.busy(): continue
		dash_contact.set_motion_window(segment.first, segment.last)
		var powered: bool = segment.kind != ""
		# Include the reach of the extended arms on a powered approach.
		var reach := .52 if powered else Squad.BODY_RADIUS
		var hits := dash_contact.collect(segment.id, segment.start, segment.end, targets, _ray, reach)
		if hits.is_empty(): continue
		if powered:
			# Stop at first contact on the accepted segment, even if this tick
			# would have carried us all the way through another fighter.
			body.global_position = segment.start.lerp(segment.end, hits[0].t)
			body.combat_opening.charge.stop(body, true)
			hits.resize(1)
		_apply_dash_hits(hits, segment.end-segment.start, segment.kind, segment.power)
		if powered: break
	_dash_pending.clear()

func _apply_dash_hits(hits: Array[Dictionary], travel: Vector3, kind := "arm", power := 1.) -> void:
	var last: Henchman
	var point := Vector3.ZERO
	for hit in hits:
		var dummy: Henchman = hit.target
		var damage := DashContact.strike(dummy, hit.part, travel, body.global_position, kind, power)
		if damage == 0:
			if not last:
				caption = "VARY YOUR STRIKES"
				combo_left = .7
			continue
		_opening_hit(dummy)
		chain += 1
		total += damage
		combo_left = LINK_TIME
		caption = ("SLINGSHOT" if kind == "sling" else "ARM DASH") + ("   HEADSHOT" if dummy.last_zone == Hitbox.HEAD else "")
		last = dummy
		point = hit.point
	if last: _hitstop(last, point, .09, last.last_damage/30., false)

func _physics_process(dt: float) -> void:
	_combat_tick(dt)
	if gwen_trial and active: gwen_trial.observe(body.hero)
	if review_trial and active: review_trial.observe(body.hero)
	last_body_position = body.global_position if active else Vector3.INF

func _combat_tick(dt: float) -> void:
	var live: bool = host.nyc.ready_for_play and host.ready_for_play
	hud.visible = live and host.hud_enabled and not blocked()
	if not live:
		if active: leave()
		return
	var distance: float = body.global_position.distance_to(SITE)
	if active and distance > EXIT: leave()
	if blocked():
		if active:
			body.combat_opening.suspend()
			cinematic.reset()
			body.combat_scale = 1.
			cancel()
		return
	if not active:
		if distance < ENTER: enter()
		if not active: return
	if body.grounded: review.air_shot = null
	if pending == KEY_U and (not body.grounded or not body.anchor.is_empty()): pending = 0
	if body.combat_opening.mouse != Opening.Mouse.DEFAULT and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		body.combat_opening.mouse = Opening.Mouse.DEFAULT
	if review.arms.take and not review.arms.valid(self): cancel()
	# A solo preview is observational. Keep the crew from interrupting it
	# and return immediately to play on a live input or traversal change.
	if review_trial and move == "Review":
		if not pending and not rhythm.charging and body.grounded and _can_attack() and body._move_intent.is_zero_approx():
			_advance(dt)
			return
		_finish_move()
	if (arm_strikes.kit != null or move in ArmStrikes.PATTERNS) and not arm_strikes.valid(body):
		if move in ArmStrikes.PATTERNS or rhythm.charging: cancel()
		else: arm_strikes.clear()
	_update_opening(dt)
	var real_dt := dt
	var was_framing := cinematic.push > 0.
	dt = cinematic.tick(real_dt)
	body.combat_scale = cinematic.scale
	if cinematic.push > 0. and is_instance_valid(cinematic.target):
		if body.has_method("frame_impact"): body.frame_impact(cinematic.target.chest(),cinematic.push)
	elif was_framing: _release_frame()
	dodge.cue = maxf(0.,dodge.cue-dt)
	rhythm.tick(dt)
	if rhythm.charging and not Input.is_key_pressed(KEY_R):
		rhythm.charging = false
	if holding and not body.combat_opening.mouse_web and not Input.is_key_pressed(KEY_T): _release_web(Time.get_ticks_msec())
	if freeze > 0.:
		if air.partner and victim == air.partner and not air.grip: air.track(body,forward,true)
		if web == Web.LINE: _resolve_web_tap()
		if arm_strikes.kit: arm_strikes.hold(self)
		if review.arms.kit: review.arms.step(self,review.arms.last_age,0.,beat,false)
		freeze = maxf(0., freeze-real_dt)
		for dummy in targets:
			if dummy == struck: dummy.hold(dt)
			else: _step_target(dummy,dt)
		if freeze_brake and body.grounded: _brake(dt)
		if _can_attack(): Spacing.separate(self,last_body_position)
		if freeze == 0.:
			if struck: struck.resume()
			struck = null
		_resolve_dash_segments()
		return
	air.rebound_left = maxf(0.,air.rebound_left-dt)
	if air.partner and (not is_instance_valid(air.partner) or body.grounded or not body.anchor.is_empty()
			or air.partner.dead or (air.partner.is_on_floor() and air.partner.velocity.y <= 0.)):
		air.clear()
	finish.step(dt)
	combat_time += dt
	tap_left = maxf(0.,tap_left-dt)
	if tap_left <= 0.: tap_target = null
	squad.step(dt)
	for dummy in targets: _step_target(dummy,dt)
	if air.partner and (victim == air.partner or air.falling or air.rebound_left > 0.) and not air.grip:
		air.track(body,forward,false,tip_at.y if not contact else 0.)
	environment.step(dt)
	if _can_attack(): Spacing.separate(self,last_body_position)
	_resolve_dash_segments()
	if freeze > 0.: return
	rescue.step(dt)
	_count_down(dt,real_dt)
	health.step(dt)
	if not active or health.busy():
		pending = 0
		return
	# A committed carry can take longer than the gap allowed between taps.
	if not exchange.active or contact: combo_left = maxf(0., combo_left-dt)
	if combo_left == 0.: _break_combo()
	_select_target()
	# The launch already cancelled the old move. Keep dash credit and hitstop
	# while ordinary strikes are unavailable, including after the first hit.
	if body.dash_age < 1.2:
		pending = 0
		rhythm.charging = false
		return
	if not _can_attack() or ((move != "" or stance or object_action != "") and body.hero.training_heading == Vector3.ZERO):
		cancel()
		return
	if object_action:
		var heading: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
		if not heading.is_zero_approx(): body.hero.training_heading = heading
	throwables.step(dt)
	if throwables.active or freeze > 0.: return
	if move != "": _advance(dt)
	_step_web(dt)
	if freeze > 0.: return
	# Only a released strike uses combat time. A shot or reel keeps the
	# full buffer until the line resolves, including a provisional T hold.
	# The tether stays visible through the overlapping windup until contact.
	if finish.pending and _ready_for_next() and _start_finish(): return
	if sweep_target and not pending and freeze <= 0.:
		_start_sweep()
	elif pending == KEY_R and ((move == "Twip" and not contact) or web in [Web.FLYING, Web.LINE] or (web == Web.PULLING and move == "Yank")):
		strike_left = BUFFER_MS*.001
		if web == Web.LINE: pull_wanted = true
		elif web == Web.PULLING and (_in_reel_reach() or _reel_eta() <= .34):
			_request()
	elif pending == KEY_R:
		if not _buffering_strike() and not air.falling: strike_left -= dt
		if strike_left < -1e-9:
			pending = 0
			counter = null
			counter_move = ""
		elif _ready_for_next(): _request()
	elif pending and Time.get_ticks_msec() > queued_until and not (pending == KEY_T and (not move or _buffering_strike())):
		pending = 0
		strike_after_cast = false
		reel_queued = false
	elif pending and (Dodge.OPTIONS.has(pending) or _ready_for_next(pending == KEY_T)): _request()
	elif not finish.pending and not pending and not rhythm.charging and not sequence.remaining.is_empty() and not air.grip and _ready_for_next():
		_continue_sequence()
	_hold_stance(dt)
	if not gwen_trial and not review.arms.kit: _arm_visuals(dt)

# Raise as R approaches heavy charge. The grapple keeps the same grip
# through the internal transitions into and out of Yank, until hand contact.
func _arm_visuals(dt: float) -> void:
	if move in ArmStrikes.PATTERNS: return
	var grip := tether != null and ((place in AirCombat.TETHERED and not contact)
		or (pending == KEY_R and (web == Web.LINE or (move == "Yank" and web == Web.PULLING)))
		or (rhythm.charging and charging_on_line and branch_target == tether))
	var lift := 0.
	if rhythm.charging and not branch and not charging_on_line and body.grounded:
		var held := Time.get_ticks_msec()-rhythm.pressed_at
		var candidate := _melee_target(true) if held > 150 else null
		if candidate and not candidate.dead and not candidate.downed():
			var delta: Vector3 = candidate.global_position-body.global_position
			if delta.slide(Vector3.UP).length() <= 1.75 and absf(delta.y) <= .45:
				lift = smoothstep(150.,float(Rhythm.HEAVY),float(held))
	if grip or lift > 0. or arm_strikes.kit:
		arm_strikes.display(body.get("harness"),lift,grip,dt)

func _buffering_strike() -> bool:
	return move in Moves.TAKES and Moves.TAKES[move][6] > 0 and move != "Twip"

func _ready_for_next(melee := true) -> bool:
	if exchange.throwing or review.bridge or move == "H25": return false
	if air.falling and pending == KEY_R and (not queued_target or queued_target == air.falling): return false
	if move in ["","Safety","Review"]: return true
	if air.grip: return false
	if move == "Yank": return web != Web.PULLING or (melee and age > .1)
	if move == "Twip": return web != Web.NONE
	if body.combat_dodging or move == "Arm volley": return false
	var final_hit := beat+1 == Moves.hit_count(move)
	var end: float = Moves.TAKES[move][3]/rate
	return freeze <= 0. and Links.ready(age,end,final_hit,contact,spent_hit)

func _brake(dt: float) -> void:
	var keep := exp(-16.*dt)
	body.velocity.x *= keep
	body.velocity.z *= keep

func _hold_stance(dt: float) -> void:
	if review.hold_pose(self):
		body.hero.player.advance(dt)
		review.arms.step(self,body.hero.player.current_animation_position,dt,0,false)
		if not body.hero.player.is_playing():
			review.arms.clear()
			body.hero.training_heading = Vector3.ZERO
			stance = false
		return
	gwen_context.step(self,dt)

func _select_target() -> void:
	var camera: Camera3D = body.camera
	var pixel := camera.get_viewport().get_visible_rect().size * RETICLE
	var eye := camera.project_ray_origin(pixel)
	var view := camera.project_ray_normal(pixel)
	var previous := focus
	if not is_instance_valid(previous) or previous.dead or previous not in targets: previous = null
	var speed := clampf(body.velocity.length()/24., 0., 1.)
	focus = null
	var best := INF
	for dummy in targets:
		if dummy.dead: continue
		var center := dummy.global_position + Vector3.UP
		var delta: Vector3 = center - (body.global_position + Vector3.UP)
		var dist := delta.length()
		var along := (center-eye).dot(view)
		if along < .1 or dist > WEB_RANGE: continue
		var offset := eye + view * along - center
		var error := Vector2(Vector2(offset.x,offset.z).length(),maxf(0.,absf(offset.y)-.76)).length()
		var tolerance := .48 + along * (.062 if easy else .025)
		tolerance += speed * minf(2.8, .6+along*.10) * (1. if easy else .65)
		if dummy == previous: tolerance += .25
		if dist < 3. and delta.normalized().dot(view) > .65: tolerance = maxf(tolerance, 1.35 if easy else .95)
		var direct := Hitbox.sweep(dummy.rig, eye, eye + view*(along+1.5), .05) >= 0
		if direct: error = 0.
		if error > tolerance*WEB_ASSIST: continue
		var score := dist*.035 + (-3. if direct else error - (.22 if dummy == previous else 0.))
		if score >= best or not _ray(body.global_position + Vector3.UP * 1.2, center).is_empty(): continue
		focus = dummy
		best = score
	# Keep a fast pass selectable through the player's reaction time. Never
	# extend the grace from a retained lock, or override a fresh selection.
	var now := Time.get_ticks_msec()
	if focus:
		aim_until = now + AIM_GRACE_MS if speed > .45 else 0
	elif previous and now < aim_until:
		var delta: Vector3 = previous.global_position - body.global_position
		if delta.length() <= WEB_RANGE and (previous.chest()-eye).dot(view) > 0. and _clear_to(previous):
			focus = previous

# At punching range the over-the-shoulder reticle can sit beside the target.
# Remember the opponent straight ahead before an A/D/S press turns the body.
func _front_target() -> Target:
	var view: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
	var closest: Target
	var best := 3.5
	for dummy in targets:
		var delta: Vector3 = dummy.global_position-body.global_position
		var flat := delta.slide(Vector3.UP)
		if absf(delta.y) > 1. or flat.length() > best: continue
		if flat.normalized().dot(view) < .8: continue
		best = flat.length()
		closest = dummy
	return closest

## Easy finds whoever the player is steering or looking at within a lunge.
## Hard needs him under the reticle or squarely in front, from much closer.
func _melee_target(charging := false) -> Target:
	var reach := (3.4 if body.grounded else 4.) if easy else 2.8
	var aim: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized() if charging else queued_aim
	var lock_target := branch_target if charging else queued_target
	var wish := aim
	if not (branch if charging else queued_direction) and body._move_intent.length_squared() > .02:
		wish = body._move_intent
	wish = wish.slide(Vector3.UP).normalized()
	var found: Target = null
	var best := INF
	for dummy in targets:
		var delta: Vector3 = dummy.global_position - body.global_position
		var flat := delta.slide(Vector3.UP)
		var locked := dummy == lock_target and flat.normalized().dot(aim) > (.3 if easy else .6)
		if flat.normalized().dot(wish) < (.42 if easy else .78) and dummy != focus and not locked: continue
		if flat.length() > reach or absf(delta.y) > (2.6 if body.grounded else 5.): continue
		var score := flat.length() - 1.4*flat.normalized().dot(wish) - (1. if dummy == focus else 0.)
		if locked: score -= 2.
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
		if victim.pulled or (victim.state == "stun" and victim.bound <= 0.): return "pull"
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

# Preserve the highlighted opponent and the aimed body part through windup.
# The camera can travel several metres in the time it takes to extend the wrist.
func _snapshot_web() -> void:
	var camera: Camera3D = body.camera
	var pixel := camera.get_viewport().get_visible_rect().size * RETICLE
	var eye := camera.project_ray_origin(pixel)
	var view := camera.project_ray_normal(pixel)
	queued_ray = eye + view*WEB_RANGE
	queued_web = focus
	queued_part = -1
	if focus:
		queued_part = Hitbox.sweep(focus.rig, eye, eye + view*((focus.chest()-eye).dot(view)+1.5), .05)
		queued_ray = focus.chest()

func _track_web() -> void:
	if not cast_target or cast_target.dead: return
	if cast_part < 0:
		cast_point = cast_target.chest()
	else:
		var ends := Hitbox.ends(cast_target.rig, cast_part)
		cast_point = cast_target.rig.global_transform * ends[0].lerp(ends[1], .5)

# Fit against the current body, not a fixed standing height. The live sweep
# still decides whether an opponent dodges or intercepts after commitment.
func _target_heights() -> Vector2:
	var bounds := Vector2(INF, -INF)
	var rig := victim.rig
	for i in Hitbox.PARTS.size():
		var radius: float = Hitbox.PARTS[i][2]
		for point in Hitbox.ends(rig, i):
			var y: float = (rig.global_transform*point).y-body.global_position.y
			bounds.x = minf(bounds.x, y-radius)
			bounds.y = maxf(bounds.y, y+radius)
	return bounds

# These two kicks already rise in the source take. Keep a close target
# at head height through the first contact without pulling a high jump down.
func _jump_speed(action: String, speed: float) -> float:
	if action not in ["Jump snap","Air scissors"] or not victim or speed <= 0.: return speed
	var gap: Vector3 = victim.global_position-body.global_position
	if absf(gap.y) > .85 or gap.slide(Vector3.UP).length() > 2.6: return speed
	var at := Moves.impact_time(action,0)/rate
	return minf(speed, (gap.y+.06)/at + 10.4*at)

func _can_reach(profile: Dictionary, offset: Vector3, heights: Vector2, action := "") -> bool:
	var first: Dictionary = profile.contacts[0]
	var tip: Vector3 = first.tip
	var at: float = first.at/rate
	var radius := _strike_radius(first.limb)
	var side := Vector3.UP.cross(forward)
	var vertical := 0.
	var arc := 0.
	if not body.grounded:
		var eased := minf(at,body.combat_float)
		var speed := _jump_speed(action,approach.y)
		vertical = speed*at-10.4*(at*at-.55*eased*(2.*at-eased))
		arc = absf(speed-20.8*at)*.075
		if speed > 0.: arc += first.get("rise",0.)
		if vertical < 0.:
			var feet: Vector3 = body.global_position + approach.slide(Vector3.UP)*at
			var support := _ray(feet, feet + Vector3.UP*vertical)
			if support: vertical = support.position.y-feet.y
	var height := tip.y+vertical
	if victim.downed() and not victim.is_on_floor():
		var floating := minf(at,victim.air_hold)
		height -= maxf(.2-offset.y, victim.velocity.y*at-11.*(at*at-.55*floating*(2.*at-floating)))
	if height < heights.x-radius-arc or height > heights.y+radius+arc: return false
	# Match the speed cap, total step budget and lateral correction in _lunge.
	var drift := approach.slide(Vector3.UP) * (minf(.06, at) if body.grounded else at)
	var gap := offset-drift
	var travel := _lunge_motion(gap, tip).limit_length(minf(LUNGE_SPEED*at, lunge_left))
	var reach: Vector3 = travel + side*tip.x + forward*first.reach
	var remaining := gap-reach
	var tolerance: float = radius + Hitbox.PARTS[1][2]
	if remaining.dot(forward) > tolerance or absf(remaining.dot(side)) > tolerance: return false
	if not travel.is_zero_approx() and body.test_move(body.global_transform, travel): return false
	var start: Vector3 = body.global_position + Vector3.UP
	var finish: Vector3 = body.global_position + reach + drift + Vector3.UP*(tip.y+vertical)
	return _ray(start, finish).is_empty()

func _eligible(candidates: Array, group: String, direction: int) -> Dictionary:
	var profiles := {}
	var heights := _target_heights() if victim else Vector2.ZERO
	var offset: Vector3 = victim.core()-body.global_position if victim else Vector3.ZERO
	if victim and victim == tether and web == Web.PULLING:
		# Select for the closing distance. Actual damage still needs a live limb sweep.
		var gap: Vector3 = victim.global_position-body.global_position
		offset += gap.limit_length(1.25 if reel_heavy else Target.HOLD)-gap
	var occupied := ""
	if not body.anchor.is_empty():
		occupied = "LeftHand" if body.hero.web_left else "RightHand"
	for candidate in candidates:
		var flip := mirrored
		if group == "hook":
			flip = Moves.limb_of(candidate, false).begins_with("Left") != (direction == KEY_A)
		var profile := Catalog.profile(body.hero, candidate, flip)
		if profile.is_empty() or (profile.requires_floor and not body.grounded): continue
		if occupied and profile.contacts.any(func(c): return c.limb == occupied): continue
		if victim and not _can_reach(profile, offset, heights, candidate): continue
		profiles[candidate] = profile
	return profiles

func _air_candidates(group: String, tier: int, direction: int) -> Array:
	if group == "rise" and approach.y > 4.: return ["Spring kick"]
	if group == "dive" and victim and victim.global_position.y < body.global_position.y-.65:
		return ["Spring kick","Swinging fist"]
	if not direction and tier == 0 and air.chasing(victim,body):
		# Short recoveries leave time to pursue a rebound while steering.
		return ["Spring kick"] if victim.core().y-body.global_position.y < .72 else ["Jump snap","Rising blow"]
	var options := Catalog.air_options(group,tier)
	# The longer windup brings the foot down after the apex.
	if group == "rise_low" and victim and approach.y > 0.: return ["Web vault"] + options
	return options

func _ordinary(group: String, tier: int, direction: int, preferred: Array, previous: Dictionary, turn: Basis) -> String:
	var airborne: bool = not body.grounded or (web == Web.PULLING and queued_airborne)
	var candidates := _air_candidates(group,tier,direction) if airborne else Catalog.candidates(group,tier)
	if airborne and not direction and body.anchor.is_empty() and web != Web.PULLING and not air.chasing(victim,body):
		var jump: String = ["Jump snap","Vault kick","Air scissors"][tier]
		if tier == 0 and body.velocity.y <= 0.: jump = "Air scissors"
		candidates = [jump] + candidates
		if preferred.is_empty(): preferred = [jump]
	if group == "up" and victim:
		# A directed ground strike requests a launcher, including from a held W.
		candidates = candidates.filter(func(name): return Moves.TAKES[name][10] == "launch")
	if victim and not direction and MeleeWeb._available(self,true):
		if tier == 0 and Catalog.family(group) == "ground" and not victim.downed():
			candidates = candidates + ["Silk hook"]
			var cycle: Dictionary = rotation_bank.buckets.get("ground0",{})
			if preferred.is_empty() and cycle and cycle.used.size() == 1: preferred = ["Silk hook"]
		elif tier == 1 and group in ["swing","above","juggle","catch"]:
			candidates = candidates + ["Web vault"]
			if preferred.is_empty(): preferred = ["Web vault"]
	if victim and Catalog.family(group) == "ground" and tier and MeleeWeb.moving(victim):
		var sweep := "Leg sweep" if tier == 1 else "Sweep"
		candidates = candidates + [sweep]
		if preferred.is_empty(): preferred = [sweep]
	var profiles := _eligible(candidates, group, direction)
	if profiles.is_empty() and group == "up" and victim:
		profiles = _eligible(["Uppercut","Rising blow","Rising kick","Leaping uppercut"],group,direction)
	if profiles.is_empty() and group in Moves.DIRECTIONS.values():
		var neutral := _eligible(Catalog.options("close", tier), group, direction)
		for option in neutral:
			if Catalog.matches_intent(group, neutral[option]): profiles[option] = neutral[option]
		if profiles.is_empty(): profiles = neutral
	# A free-air release outside any compatible height can still whiff.
	# Drop the lock and its lunge, never select an impossible targeted hit.
	if profiles.is_empty() and victim and not body.grounded and web != Web.PULLING:
		victim = null
		lunge_left = 0.
		profiles = _eligible(candidates, group, direction)
	if profiles.is_empty(): return ""
	rotation_bank.match_pose(previous, profiles, turn)
	var chosen := rotation_bank.pick(group, tier, profiles.keys(), preferred)
	mirrored = profiles[chosen].mirrored
	if airborne: body.velocity.y = _jump_speed(chosen,body.velocity.y)
	return chosen

func _web_opener(distant: bool) -> String:
	var routes := {}
	for route in (Links.ZIP_ROUTES if distant else Links.TRIP_ROUTES):
		routes[route[0][0]] = route
	# The zip pulls us into range before starting the punch. A trip must
	# already reach the moving target from the current stance.
	var choices := routes.keys() if distant else _eligible(routes.keys(),"ground",0).keys()
	if choices.is_empty(): return ""
	var first := rotation_bank.pick("approach" if distant else "trip",level,choices,[])
	return sequence.full("","",[routes[first]])

func _full_opener(group: String, direction: int, explicit: String, reserved: String, contextual: bool) -> String:
	var routes := Links.routes(sequence.group,"")
	var names := []
	for route in routes: names.append(route[0][0])
	if explicit: names = [explicit]
	elif contextual: names = _air_candidates(group,2,direction) if sequence.group == "air" else Catalog.options(group,2)
	var fitted := _eligible(names,group,direction)
	# A reeled target can still be moving toward the wrist. The live sweep
	# owns the cast-to-kick contact, just as it does for a shorter hold.
	if explicit and contextual and fitted.is_empty() and _valid_tether():
		var profile := Catalog.profile(body.hero,explicit,mirrored)
		if not profile.is_empty(): fitted[explicit] = profile
	if fitted.is_empty(): return ""
	var forced := explicit
	if contextual and not forced:
		forced = fitted.keys()[rotation_bank.random.randi_range(0,fitted.size()-1)]
	if reserved:
		# A canceled kit route stays due. Give the retry a different lead
		# hand motion if another short punch fits the same opening.
		var just_crossed := not rotation_bank.recent.is_empty() and rotation_bank.recent[-1] == Moves.source_id("Cross")
		if fitted.has("Lead snap") and (just_crossed or not fitted.has("Cross")):
			forced = "Lead snap"
		elif fitted.has("Cross"):
			forced = "Cross"
		else:
			reserved = ""
	var legal := routes.filter(func(route): return fitted.has(route[0][0]))
	if sequence.crowd and victim and _crowd_target(victim) != victim:
		var standing := legal.filter(func(route): return route.size() == 3 and route.all(func(step): return step[1] == "stand"))
		if standing: legal = standing
	var opener := sequence.full(forced,reserved,legal)
	mirrored = fitted[opener].mirrored
	return opener

func _request() -> void:
	var key := pending
	pending = 0
	var volley_targets := {}
	if key == KEY_U:
		if rhythm.ultimate > 0.: return
		volley_targets = review.volley.targets_for(self)
		if volley_targets.is_empty(): return
	auto_reel_pending = false
	if Dodge.OPTIONS.has(key) and (not _can_dodge() or rhythm.charging): return
	if counter_move and (key != KEY_R or not is_instance_valid(counter) or counter.dead
			or not _clear_to(counter) or counter.global_position.distance_to(body.global_position) > 2.8):
		counter = null
		counter_move = ""
	if key == KEY_R and rhythm.stamina < Rhythm.COST[Rhythm.tier(queued_ms)]:
		rhythm.spend(Rhythm.tier(queued_ms))
		counter = null
		counter_move = ""
		return
	if key == KEY_T and rhythm.shot > 0.: return
	if key in [KEY_R,KEY_T]: inputs.push(key,queued_ms if key == KEY_R else 0,combat_time)
	manual_branch = ""
	var previous_target := link_target
	var linked := previous_target != null and combo_left > 0.
	var previous := Catalog.profile(body.hero, last_strike, mirrored) if linked and key == KEY_R else {}
	var previous_heading := forward
	link_target = null
	_finish_move()
	forward = body.facing
	age = 0.
	contact = false
	spent_hit = false
	if key != KEY_R:
		sequence.clear()
		if key != KEY_T: inputs.clear()
	if Dodge.OPTIONS.has(key):
		_begin_dodge(key)
		return
	if key == KEY_U:
		_drop_web()
		duration = 1.75/Rhythm.COMBAT_RATE
		if review.volley.begin(self,volley_targets):
			move = "Arm volley"
			rhythm.ultimate = Rhythm.VOLLEY_WAIT
		return
	if key == KEY_T:
		_drop_web()
		cast_target = queued_web
		cast_part = queued_part
		cast_point = queued_ray
		_track_web()
		move = "Twip"
		var flat: Vector3 = (cast_point-body.global_position).slide(Vector3.UP)
		if flat.length() > .05: forward = flat.normalized()
		_play_cast()
		if strike_after_cast:
			strike_after_cast = false
			pending = KEY_R
			strike_left = BUFFER_MS*.001
		return

	held_ms = queued_ms
	level = Rhythm.tier(held_ms)
	var on_line := web == Web.PULLING
	victim = tether if on_line else (counter if counter else _melee_target())
	var switching: Target
	var descending: Node
	if not on_line and not counter:
		descending = air.descent_target(self)
		if descending: victim = descending
		if not descending and level == 0 and not queued_direction: switching = air.switch_target(self)
		if switching:
			victim = switching
			queued_aim = (victim.global_position-body.global_position).slide(Vector3.UP).normalized()
		elif (air.chasing(air.partner,body) and (not queued_target or queued_target == air.partner)
				and _clear_to(air.partner)):
			victim = air.partner
		if victim != air.partner and air.partner: air.clear()
	if not switching and not counter and not on_line and body.grounded and level < 2:
		var rear := exchange.rear_target(self)
		if rear:
			victim = rear
			queued_aim = (rear.global_position-body.global_position).slide(Vector3.UP).normalized()
	var distant := not victim and not on_line
	if distant:
		victim = MeleeWeb.distant(self)
		distant = victim != null
	if victim != previous_target: previous = {}
	var delta: Vector3 = victim.global_position - body.global_position if victim else body.facing
	place = _place(delta)
	# A free-air attack can whiff without a lock. A zip can reach the
	# roof by the time the strike starts, so remember the airborne release.
	var airborne: bool = not body.grounded or (on_line and queued_airborne) or switching != null
	var directed: bool = (airborne and not on_line) or (victim != null and victim == queued_target)
	var direction := queued_direction if directed else 0
	if not queued_airborne and direction == KEY_W and air.chasing(victim,body): direction = 0
	var special := AirCombat.family(place, direction, airborne, on_line, victim != null and victim.heavy)
	if special: place = special
	if on_line and not special: manual_branch = inputs.web_branch()
	var group := AirCombat.rising_group(delta.y) if place == "rise" else Moves.family(place, direction)
	if direction == KEY_W and body.grounded and victim and not victim.downed() and not on_line and not distant and level < 3:
		group = "up"
	# A left input must never mirror a later aerial follow-up.
	_aim_strike(delta,on_line)
	mirrored = (group == "throw" and direction == KEY_A) or (group == "side" and swing_side)
	# Change striking side once drift exceeds the available lateral lunge.
	var follow_tap := not on_line and not direction and level == 0 and air.chasing(victim,body)
	if follow_tap:
		mirrored = delta.dot(Vector3.UP.cross(queued_aim)) > .36
	var preferred := []
	if victim and victim == previous_target and not victim.dead and combo_left > 0. and _clear_to(victim):
		preferred = Links.preferred(last_strike, group, level)
	var reserved := ""
	if not gwen_trial and victim and not counter and not on_line and not queued_airborne and not queued_direction:
		var harness = body.get("harness")
		var equipped: bool = harness != null and harness.strike_ready()
		if ArmStrikes.eligible(group, level, delta.slide(Vector3.UP).length(), equipped, body.grounded):
			reserved = arm_strikes.reserve()
	sequence.random = rotation_bank.random
	var follow := sequence.remaining.duplicate() if combat_time-sequence.last_hit <= LINK_TIME else []
	# The rolling torso may briefly read as "down" even several metres up.
	# Earn an aerial continuation, never a floor attack from that snapshot.
	sequence.begin(level, "air" if airborne else group, victim, combat_time)
	var manual := AirCombat.MANUAL if airborne else {"strike":"Drive", "reel_strike":"Reel catch", "uppercut":"Uppercut", "swing_kick":"Swing kick"}
	var explicit: String = manual.get(manual_branch,"")
	var web_variant := not airborne and manual_branch == "strike" and level < 3 and not mirrored and cast_left
	if web_variant:
		explicit = rotation_bank.pick("web strike",level,["Drive","Sling strike"],["Sling strike"])
	var route := "air_switch" if switching else air.air_route(victim,body,direction,level)
	var reviewed := review.choose(self,airborne,descending != null,direction,linked,reserved != "",group) if not switching else ""
	if reviewed:
		move = reviewed
		if reserved: arm_strikes.due = false
		reserved = ""
		explicit = ""
		mirrored = false
		manual_branch = ""
		place = "review"
		if on_line:
			_drop_web()
			on_line = false
		rotation_bank.record_external(move)
	elif reserved and level != 3:
		move = arm_strikes.choose(rotation_bank)
		reserved = ""
	elif gwen_trial:
		move = gwen_trial.choose(self,airborne,descending != null,direction)
		rotation_bank.record_external(move)
		if airborne: body.velocity.y = _jump_speed(move,body.velocity.y)
	elif descending:
		place = "web_dive"
		move = "Silk spiral" if level >= 2 else "Web descent"
		rotation_bank.record_external(move)
	elif route and not on_line and not counter and not move:
		place = route
		explicit = AirCombat.approach_move(route,victim.core().y-body.global_position.y)
	elif (level < 3 and not on_line and direction != KEY_W and not follow_tap
			and air.can_catch(victim,body) and victim.has_grip_space()):
		place = "intercept"
		air.direction = queued_direction
		explicit = "Swinging fist"
	var countered := counter_move != ""
	sequence.crowd = not reviewed and not gwen_trial and level == 3 and not airborne and not on_line and not countered and not direction and not reserved and not explicit and victim != null and not victim.downed()
	if countered:
		if not gwen_trial: explicit = "Intercept" if airborne else counter_move
		counter_move = ""
		counter = null
	# A linked heavy can spend its own attack on a two-line shoulder throw.
	# Maintain the existing arm slots and Full transfers through a crowd.
	if not move and not explicit and not reserved and not airborne and not distant and not direction and not on_line and victim:
		if linked and level >= 2 and not victim.heavy and (not sequence.crowd or _crowd_target(victim) == victim):
			linked_heavy += 1
			if linked_heavy % 2 == 1: move = exchange.select(self,victim,true)
		if not move and level == 3 and not victim.downed() and _crowd_target(victim) == victim:
			solo_full += 1
			if solo_full % 3 == 2 and _eligible(["Wheel rush"],group,0):
				move = "Wheel rush"
		if move: rotation_bank.record_external(move)
	if explicit: inputs.clear()
	elif (not move and not airborne and not distant and not on_line and not manual_branch and not queued_direction
			and level < 2 and linked and victim == previous_target and not inputs.suffix([KEY_T,KEY_R])):
		explicit = exchange.select(self,victim)
	if distant and level < 3 and not gwen_trial and not reviewed:
		move = rotation_bank.pick("approach",level,Links.APPROACH[level],[])
	if level == 3 and victim and not move and not reserved and not explicit and not special and not on_line:
		if distant or (Catalog.family(group) == "ground" and MeleeWeb.moving(victim) and not (sequence.crowd and _crowd_target(victim) != victim)):
			move = _web_opener(distant)
	if level == 3 and victim and not move:
		move = _full_opener(group,direction,explicit,reserved,on_line or special != "")
		if move: rotation_bank.record_external(move)
	elif explicit:
		move = explicit
		if not web_variant: rotation_bank.record_external(move)
	if not move and (level < 3 or not victim):
		var turn := Basis(Vector3.UP, forward.signed_angle_to(previous_heading, Vector3.UP))
		move = _ordinary(group, mini(level,2), direction, preferred, previous, turn)
	if not move or (airborne and move not in Catalog.AIRBORNE and move not in Moves.AIR_REVIEW):
		if on_line: _break_line()
		_finish_move()
		sequence.clear()
		inputs.clear()
		return
	rhythm.spend(level)
	last_strike = move
	var chosen_direction := direction if special or group in ["up","back","hook"] else 0
	intent = exchange.kind if exchange.active else Rhythm.key(chosen_direction, level, on_line)
	if follow_tap:
		# A juggle rotates distinct short takes. Repeating the same take is
		# still readable, and the ordinary input memory resumes on descent.
		intent = "air/"+move
	strike_direction = direction
	precise_link = Sequence.on_beat(release_time-sequence.last_hit)
	sequence.timed = countered or precise_link
	sequence.changed = sequence.last_key != "" and intent != sequence.last_key
	sequence.last_key = intent
	sequence.current = move
	if level != 3 and follow.size() > 1 and move == follow[0][0] and not manual_branch:
		if not airborne or follow.all(func(step): return step[0] in Catalog.AIRBORNE):
			sequence.remaining = follow.slice(1)
	_play_strike(delta, linked, on_line)

func _link_opponent(current: Target) -> Target:
	var reach := 3.4 if easy else 2.8
	var steer: Vector3 = body._move_intent.slide(Vector3.UP)
	if steer.length_squared() > .02:
		var best := INF
		var chosen: Target
		for other in targets:
			if other.dead: continue
			var delta: Vector3 = other.global_position-body.global_position
			var flat := delta.slide(Vector3.UP)
			var alignment := steer.normalized().dot(flat.normalized())
			if alignment < .55 or flat.length() > reach or absf(delta.y) > 2.6: continue
			var score := flat.length()-alignment*2.
			if score < best and _clear_to(other):
				best = score
				chosen = other
		if chosen: return chosen
	if focus and focus != current and not focus.dead:
		var delta: Vector3 = focus.global_position-body.global_position
		var flat := delta.slide(Vector3.UP)
		var aim: Vector3 = (-body.camera.global_basis.z).slide(Vector3.UP).normalized()
		if flat.length() <= reach and absf(delta.y) <= 2.6 and aim.dot(flat.normalized()) >= .85 and _clear_to(focus):
			return focus
	return current

func _crowd_target(current: Target) -> Target:
	var chosen := current
	var best := INF
	var steer: Vector3 = body._move_intent.slide(Vector3.UP).normalized()
	for other in targets:
		if other.dead or other.downed() or other.gripping or other.pulled or other.bound > 0.: continue
		var delta: Vector3 = other.global_position-body.global_position
		var flat := delta.slide(Vector3.UP)
		var distance := flat.length()
		if distance > 8. or absf(delta.y) > .5 or not _clear_to(other): continue
		var alignment := steer.dot(flat.normalized())
		var score := distance + (20. if other == current else (10. if sequence.visited.has(other.get_instance_id()) else 0.))
		if alignment >= .55: score -= 30.+alignment*8.
		if score >= best: continue
		if other != current and distance > 1.85 and not MeleeWeb.transfer_clear(self,flat): continue
		best = score
		chosen = other
	return chosen

func _continue_sequence() -> void:
	var flexible: bool = sequence.flexible() and body.grounded
	var who := _crowd_target(sequence.target) if flexible else _link_opponent(sequence.target)
	if not is_instance_valid(who) or who.dead or who not in targets or not _clear_to(who):
		sequence.clear()
		return
	var delta: Vector3 = who.global_position - body.global_position
	var transfer: bool = flexible and who != sequence.target and delta.slide(Vector3.UP).length() > 1.85
	if not transfer and (delta.slide(Vector3.UP).length() > (3.4 if easy else 2.8) or absf(delta.y) > 2.6):
		sequence.clear()
		return
	# During a launch, wait for the legs to descend into the returning
	# kick. Keep the route buffered without replaying the uppercut.
	if (sequence.remaining[0][1] == "air" and who.downed() and who.velocity.y > .4
			and not air.chasing(who,body) and combat_time-sequence.last_hit < .4):
		return
	var old := victim
	victim = who
	var here := _place(delta)
	var next := sequence.next_step(here, who, not body.grounded)
	victim = old
	if not next:
		sequence.clear()
		return
	if next in ArmStrikes.PATTERNS:
		var harness = body.get("harness")
		if tether or not ArmStrikes.eligible(here,2,delta.slide(Vector3.UP).length(),harness != null and harness.strike_ready(),body.grounded):
			next = "Haymaker"
			sequence.current = next
	if next not in ArmStrikes.PATTERNS and not transfer:
		var previous_level := level
		var previous_aim := queued_aim
		var previous_mirror := mirrored
		victim = who
		level = Catalog.home(next)
		mirrored = false
		queued_aim = delta.slide(Vector3.UP).normalized()
		_aim_strike(delta,false)
		var fits := not _eligible([next],here,0).is_empty()
		victim = old
		if not fits:
			sequence.clear()
			level = previous_level
			queued_aim = previous_aim
			mirrored = previous_mirror
			return
	manual_branch = ""
	var seen := observed.duplicate()
	_finish_move()
	observed.assign(seen)
	victim = who
	link_target = null
	move = next
	place = "crowd_zip" if transfer else here
	age = 0.
	spent_hit = false
	mirrored = false
	level = 2 if move in ArmStrikes.PATTERNS else Catalog.home(move)
	last_strike = move
	if move in ArmStrikes.PATTERNS: arm_strikes.commit_pattern(rotation_bank)
	else: rotation_bank.record_external(move)
	queued_aim = delta.slide(Vector3.UP).normalized()
	_play_strike(delta, true, false)

func _play_strike(delta: Vector3, linked: bool, on_line: bool) -> void:
	if victim and victim not in observed:
		victim.watch(intent)
		observed.append(victim)
	_aim_strike(delta,on_line)
	# These long, continuous takes include their own anticipation and recovery.
	if move in ["Wheel rush","Silk spiral","Web descent","Inverted finish"] or move in Moves.reviewed: rate = 1.
	reel_attack = on_line
	Moves.play(body.hero, move, mirrored, forward, linked or on_line, rate)
	var final_hit := Moves.impact_time(move, Moves.hit_count(move)-1)/rate
	duration = maxf(body.hero.player.current_animation_length/rate, final_hit+Rhythm.RECOVERY[level])
	connected = false
	_set_beat(0)
	if move in Moves.reviewed:
		review.air_shot = null
		sequence.remaining.clear()
		if move == "H25": sequence._divide([["H25"],["H27"]],roundi(1.25*Rhythm.power(28,held_ms)))
		if not review.begin(self):
			_finish_move()
			sequence.clear()
		return
	if place == "crowd_zip":
		lunge_left = 0.
		if not melee_web.begin(MeleeWeb.ZIP,self,victim):
			_finish_move()
			sequence.clear()
	elif exchange.active: exchange.start()
	elif place == "web_dive":
		air.closing = melee_web.begin(MeleeWeb.ZIP,self,victim)
		if not air.closing: _finish_move()
	elif place in AirCombat.WEB_ROUTES:
		air.closing = melee_web.begin(MeleeWeb.ZIP,self,victim)
	elif air.partner == victim and victim and queued_direction == KEY_S:
		# A pursuit slam applies its floor impulse on confirmed contact.
		melee_web.begin(MeleeWeb.KICK,self,victim)
	else: melee_web.start(self,on_line)

func _set_beat(index: int) -> void:
	beat = index
	contact = false
	limb = Moves.limb_of(move, mirrored, beat)
	from_joint = limb.replace("Hand","ForeArm").replace("Foot","Leg")
	impact = Moves.impact_time(move, beat)/rate
	if move in ArmStrikes.PATTERNS:
		var clip: Animation = body.hero.player.get_animation(body.hero.player.current_animation)
		arm_strikes.start(body.harness,move)
		tip_at = Moves.tip(body.hero,clip,"Spine2",impact*rate)
		tip_at.z += body.harness.strike_reach(move)
		return
	previous_tip = _joint(limb)
	tip_at = Catalog.profile(body.hero, move, mirrored).contacts[beat].tip
	if move in Moves.reviewed:
		lunge_left = minf(lunge_left,.55) if beat else lunge_left
		if beat in Moves.reviewed[move].get("tips",[]):
			tip_at = Vector3(0.,1.,ReviewCombat.ARM_GAP.get(move,1.)-.08)

func _play_cast() -> void:
	var hero = body.hero
	cast_left = true
	var high: bool = cast_point.y > body.global_position.y+2.
	reviewed_cast = hero.get("rig") != null and not high and review.allows(self,"GS") and (review_trial != null or review.every("cast",3))
	if reviewed_cast:
		cast_left = body.grounded
		ReviewClip.play(hero,"GS01",forward,cast_left != ReviewClip.SHOT_LEFT,2.4)
		duration = hero.player.current_animation_length/2.4
		impact = ReviewClip.SHOT_TIME/2.4
		return
	if high or (not body.grounded and body.velocity.y >= 0.):
		# Use the forward WireAttack cut for takeoff. The suit's ordinary
		# swing cast raises both arms overhead and only fits elevated targets.
		var name_key := "zip_cast_over" if high else "venom_zip_cast_quick"
		var clip: Animation = hero.prepare_motion(name_key) if high else hero.prepare_venom("zip_cast_quick")
		if clip:
			hero.training_heading = forward
			hero.current = name_key
			hero.current_venom = ""
			hero.player.speed_scale = Rhythm.COMBAT_RATE
			hero.player.play("motion/"+name_key, .04)
			hero.player.seek(0., true)
			duration = clip.length/Rhythm.COMBAT_RATE
			impact = duration*.84
			# Follow the hand extending most toward the shot in this suit.
			cast_left = Moves.tip(hero, clip, "LeftHand", impact*Rhythm.COMBAT_RATE).z >= Moves.tip(hero, clip, "RightHand", impact*Rhythm.COMBAT_RATE).z
			return
	cast_left = body.grounded
	Moves.play(hero, move, not cast_left, forward, false, Rhythm.COMBAT_RATE)
	duration = hero.player.current_animation_length/Rhythm.COMBAT_RATE
	impact = Moves.impact_time(move)/Rhythm.COMBAT_RATE

func _joint(label: String) -> Vector3:
	var rig: Skeleton3D = body.hero.rig
	var joint: int = body.hero.bone(label)
	return rig.to_global(rig.get_bone_global_pose(joint).origin) + body.global_position - body.hero.global_position

func _advance(dt: float) -> void:
	if exchange.active and exchange.step(dt): return
	# Keep the web cast visible until it attaches. During a direct zip, let
	# anticipation run up to the edge of the contact window while traveling.
	var closing := melee_web.waiting or air.closing
	var stride := minf(dt,maxf(0.,impact*.30-age)) if closing else dt
	if place == "web_dive" and closing: stride = minf(dt,maxf(0.,impact-.085-age))
	if melee_web.waiting and melee_web.attached and melee_web.kind == MeleeWeb.ZIP and not air.closing:
		var distance: float = (melee_web.target.global_position-body.global_position).slide(Vector3.UP).length()
		var eta := (distance-MeleeWeb.SEPARATION)/REEL_SPEED
		stride = dt*clampf((impact-age-.035)/maxf(dt,eta),0.,1.)
	if reel_attack and not connected and tether and not _in_reel_reach():
		# Stretch anticipation over the last part of the pull. Never consume
		# the contact window while the line is stalled or the lane closes.
		var lead := maxf(0.,impact-age-.035)
		stride = dt*minf(1.,lead/maxf(dt,_reel_eta()))
	age += stride
	# Sample the same authored limb position for physics and rendering, even
	# if several physics ticks run during one browser frame.
	body.hero.player.advance(stride)
	if melee_web.kind: melee_web.step(dt)
	if closing and place == "crowd_zip":
		if not melee_web.kind or not body.grounded or victim.downed() or victim.gripping:
			_finish_move()
			sequence.clear()
			return
		if not melee_web.waiting:
			approach = Vector3.ZERO
			if _eligible([move],"close",0).is_empty():
				_finish_move()
				sequence.clear()
				return
	if place in AirCombat.WEB_ROUTES and not connected:
		if not melee_web.kind or (air.closing and not air.close_gap(self,dt)):
			_finish_move()
			sequence.clear()
			return
	if closing:
		# The mechanical arms sweep their own harness tips. They have
		# no hand or foot bone in the hero skeleton.
		if move not in ArmStrikes.PATTERNS: previous_tip = _joint(limb)
		return
	if body.combat_dodging:
		_step_dodge(dt)
		return
	match move:
		"Safety","Review":
			if review.arms.kit: review.arms.step(self,age,dt,0,false)
			if age >= duration: _finish_move()
		"Arm volley":
			_step_volley(stride)
		"Twip":
			if web == Web.NONE and age >= impact and not contact:
				contact = true
				_track_web()
				web_origin = body.global_position
				launch_point = body.hero.wrist_position(cast_left)
				rhythm.shot = Rhythm.SHOT_WAIT
				web = Web.FLYING
				web_age = 0.
				web_flight = clampf(launch_point.distance_to(cast_point)/WEB_SPEED, .03, LINE_RANGE/WEB_SPEED)
			if tether: _face(tether)
			# Keep the arm out along the line while T is held.
			if age >= duration + .06 and (web in [Web.NONE, Web.LOOSE] or (web == Web.LINE and not holding)): _finish_move()
		"Yank":
			if tether: _face(tether)
			if body.grounded: _brake(dt)
			if age >= duration and web != Web.PULLING: _finish_move()
		_:
			if move in Moves.reviewed:
				if not review.step(self,dt):
					_finish_move()
					sequence.clear()
					return
				if review.bridge: return
				if move == "P20": throwables.step_zip(dt)
			if move not in ReviewCombat.GROUP and (move not in Moves.reviewed or is_instance_valid(victim)):
				_melee(dt)
			if age >= duration:
				# A swing that met nothing leaves him open for a moment.
				if not connected:
					squad.opening = .45
					if body.has_method("combat_air_hit"): body.combat_float = 0.
				if not sequence.confirmed or not contact:
					if pending == KEY_R and release_time < combat_time-BUFFER_MS*.001: pending = 0
					sequence.clear()
					inputs.clear()
				review.post = review.arms.kit != null and connected and is_instance_valid(victim) and victim.state == "fall"
				_finish_move()

func _face(dummy: Target) -> void:
	var flat: Vector3 = (dummy.global_position-body.global_position).slide(Vector3.UP)
	if flat.length() > .3:
		forward = flat.normalized()
		body.hero.training_heading = forward

func _melee(dt: float) -> void:
	# The opponent can die, become bound or lose the line this very tick,
	# before _step_web runs. Never sweep a grapple onto a different body.
	if air.grip:
		air.step(self,dt)
		return
	var grapple := _committed_line()
	if grapple and not connected and not _valid_tether():
		_break_line()
		return
	if melee_web.kind != MeleeWeb.PENDULUM:
		if body.grounded and place not in ["juggle","catch"]: _brake(dt)
		if reel_attack and not connected and not _in_reel_reach():
			_face(tether)
			previous_tip = _joint(limb)
			return
		if victim and move != "H16" and lunge_left > 0. and not contact and age - dt < impact: _lunge(dt)
	Spacing.pose(self)
	if move in ArmStrikes.PATTERNS:
		arm_strikes.step(self,dt)
		return
	if place == "intercept": air.reach(self,dt)
	if move in Moves.reviewed and review.mechanical(self,dt):
		_next_beat()
		return
	var tip := _joint(limb)
	if not contact and age >= impact - .035 and age - dt <= impact + .075:
		var size := _strike_radius(limb)
		var root := _joint(from_joint)
		for dummy in targets:
			if move in Moves.reviewed and dummy != victim: continue
			if place == "finish" and dummy != finish.target: continue
			if (exchange.active or place in ["counter","crowd_zip"] or place in AirCombat.WEB_ROUTES) and dummy != victim: continue
			if place == "intercept" and (dummy != victim or not air.can_catch(dummy,body)): continue
			if dummy.dead or ((grapple or manual_branch == "sweep") and dummy != victim): continue
			var skip := Hitbox.intent(tip.y - dummy.global_position.y, age - impact) if not dummy.downed() else 0
			# Sweep in the target's frame so a fast approach cannot tunnel. The
			# second test covers the forearm or shin behind the fist or foot.
			var part := Hitbox.sweep(dummy.rig, previous_tip + dummy.global_position - dummy.previous, tip, size, skip)
			if part < 0: part = Hitbox.sweep(dummy.rig, root, tip, size, skip)
			if part < 0 or not _ray(body.global_position+Vector3.UP, Hitbox.point).is_empty(): continue
			_land(dummy, part, Hitbox.point)
			break
	previous_tip = tip
	_next_beat()

func _next_beat() -> void:
	if beat+1 < Moves.hit_count(move) and not (sequence.flexible() and sequence.target.dead):
		var next := Moves.impact_time(move, beat+1)/rate
		if contact or age >= minf(impact+.075, next-.05):
			_set_beat(beat+1)

func _strike_radius(label: String) -> float:
	return (.13 if label.ends_with("Foot") else .10) + (.12 if easy else .07)

# A bounded step with room for the sideways offset of the striking limb.
func _lunge_motion(to_target: Vector3, tip: Vector3) -> Vector3:
	if to_target.slide(Vector3.UP).normalized().dot(forward) < .72: return Vector3.ZERO
	var side := Vector3.UP.cross(forward)
	return forward*maxf(0., to_target.dot(forward)-tip.z-.08) + side*clampf(to_target.dot(side)-tip.x, -.36, .36)

func _lunge(dt: float) -> void:
	var remaining := _lunge_motion(victim.core()-body.global_position, tip_at)
	var step := (remaining*dt/maxf(dt, impact-age+dt)).limit_length(minf(LUNGE_SPEED*dt,lunge_left))
	lunge_left -= step.length()
	_carry(step)

## Move and slide along whatever is touched. Without the slide, grazing the roof
## by a centimetre would stop a lunge dead and leave the strike short.
func _carry(motion: Vector3) -> void:
	for slide in 3:
		if motion.length_squared() < .000001: return
		motion = Spacing.travel(self,body.global_position,motion)
		var hit: KinematicCollision3D = body.move_and_collide(motion)
		if not hit: return
		motion = hit.get_remainder().slide(hit.get_normal())

func _land(dummy: Target, part: int, at: Vector3) -> void:
	contact = true
	var take: Array = Moves.TAKES[move]
	var zone: int = Hitbox.PARTS[part][3]
	if place == "finish":
		finish.contact(dummy,zone,at)
		if review_trial and connected and move == "B13": review_trial.hits[move] = true
		return
	# Fast swings can start outside target selection range. Reward the
	# approach to the body actually struck, even when no target was selected.
	var closing := approach.dot((dummy.global_position-attack_origin).normalized())
	var speed := maxf(closing, dummy.pull_approach.length())
	if dummy == tether and dummy.heavy: speed = maxf(speed, REEL_SPEED)
	# An unselected opponent can intercept a swing. Only teach him once.
	if dummy not in observed:
		dummy.watch(intent)
		observed.append(dummy)
	var scale_hit: float = Henchman.STALE[dummy.level]
	var base := Rhythm.power(take[6], held_ms)
	var finisher := beat+1 == Moves.hit_count(move)
	base = sequence.share(beat) if sequence.budget else Moves.beat_power(move, base)
	var damage := roundi(Moves.damage(base, speed, dummy.primed, Hitbox.SCALE[zone])*scale_hit)
	spent_hit = damage == 0
	if spent_hit:
		melee_web.clear()
		sequence.remaining.clear()
		sequence.count = 0
		sequence.last_hit = -INF
		inputs.clear()
		caption = "VARY YOUR STRIKES"
		combo_left = .7
		if dummy == tether:
			tether.release_pull()
			_let_go()
		return
	connected = true
	if finisher: link_target = dummy
	dummy.primed = false
	var reaction: String = take[10]
	var push := forward * minf(17., take[9] + speed*.2)
	match reaction:
		"launch": push.y = 8.2
		"down": push.y = -4. if move == "Axe kick" else 3.6
	if not finisher:
		push = forward*.65
		reaction = "light"
	elif scale_hit < .8: reaction = "light"
	elif place in ["rise", "dive", "throw", "slam"]:
		push = AirCombat.impulse(place, forward, mirrored)
		reaction = "launch" if push.y > 0. else "down"
	var launcher: bool = finisher and reaction == "launch" and place != "throw" and body.grounded
	if launcher:
		push = forward*1.4 + Vector3.UP*(17. if dummy.heavy else 10.5)
	if finisher and place == "air_slam" and scale_hit >= .8:
		push = forward*.6+Vector3.DOWN*(20. if dummy.heavy else 10.)
		reaction = "down"
	if finisher and place in ["dive","slam","air_slam"] and scale_hit >= .8 and not dummy.is_on_floor():
		# Never commit the player to following a falling body off a roof.
		if air.partner != dummy or _ray(dummy.global_position+Vector3.UP*.1,dummy.global_position+Vector3.DOWN*16.):
			air.arm_bounce(dummy)
	if place == "air_switch" and dummy.downed() and not dummy.is_on_floor() and not body.grounded:
		air.partner = dummy
		air.hits = 0
	# Earned kicks keep the initiating Light's lift even when the fitted
	# animation belongs to Medium or Heavy in the standalone rotation.
	var quick := sequence.tier == 0 if sequence.automatic else (level == 0 and not strike_direction)
	var juggling := (quick and place != "intercept" and dummy != tether and air.chasing(dummy,body))
	if juggling:
		push = forward*(3. if dummy.heavy else 1.65) + Vector3.UP*3.
		reaction = "launch"
	if exchange.throwing:
		push = exchange.impulse
		reaction = "down"
	elif exchange.kind == exchange.PASS:
		push = forward*1.35
		reaction = "light"
	dummy.hit(damage, push*scale_hit, reaction, zone, move, beat, mirrored, at)
	if move == "P20" and finisher: throwables.zip_kick(dummy)
	if review_trial and move in review_trial.ids: review_trial.hits[move] = true
	if move == "H18": ReviewCombat.H.swap(self,dummy)
	if dummy.dead and not finisher and sequence.crowd:
		# Keep the rest of this performance, but don't redirect its remaining
		# contacts or their damage. Only the next whole strike may switch.
		sequence.hit_at = combat_time
		sequence.confirm(dummy,scale_hit >= .8,sequence.timed,sequence.changed)
	if exchange.active: exchange.contact(dummy)
	if not body.grounded and body.has_method("combat_air_hit"): body.combat_air_hit()
	if finisher and scale_hit >= .8 and not dummy.dead and dummy.bound <= 0.:
		if launcher and dummy.velocity.y > 0.:
			if dummy == tether: _let_go()
			_follow_hit(dummy)
		elif place == "air_slam":
			dummy.velocity.y = -10.
			body.velocity.y = 0.
		elif place == "intercept": air.catch_body(self,dummy)
		if place == "throw": environment.throw_body(dummy)
	var accent := ""
	if finisher:
		var broken_before: bool = dummy.broken > 0.
		if scale_hit >= .8 and not sequence.automatic and not sequence.confirmed:
			finish.strike(dummy,strike_direction,level,precise_link,closing)
		if scale_hit >= .8 and not air.grip:
			finish.reserve(dummy)
			if finish.pending == dummy and not exchange.throwing and reaction != "launch" and place not in ["throw","slam","dive","air_slam"]:
				# Keep the broken opponent within reach through the recovery.
				dummy.velocity = dummy.velocity.limit_length(1.5)
			# Save the slam accent for actual roof contact. An automatic
			# continuation can borrow a Heavy take from a different tier.
			if not dummy.ground_bounce:
				if place == "throw": accent = "throw"
				elif reaction == "launch" and not juggling and dummy.velocity.y > 0.: accent = "launch"
				elif sequence.tier == 3 and sequence.remaining.is_empty(): accent = "impact"
				elif sequence.tier == 2 and not sequence.automatic: accent = "impact"
				elif not broken_before and dummy.broken > 0. and not finish.pending: accent = "break"
		sequence.hit_at = combat_time
		sequence.confirm(dummy, scale_hit >= .8, sequence.timed, sequence.changed)
		if gwen_trial or move in Moves.reviewed or air.falling or exchange.active: sequence.remaining.clear()
		elif juggling and sequence.tier == 0 and sequence.remaining:
			# Keep the bonus kick. A downward finish still needs a player input.
			if sequence.remaining[0][0] in Catalog.AIRBORNE: sequence.remaining.resize(1)
			else: sequence.remaining.clear()
	if dummy == tether: _let_go()
	chain += 1
	total += damage
	combo_left = LINK_TIME
	if melee_web.attached and melee_web.target == dummy:
		web_assist = melee_web.kind.to_upper().trim_prefix("WEB ")
	caption = Rhythm.LABEL[level] + "  " + move.to_upper()
	if web_assist and dummy == victim: caption += "   + WEB  " + web_assist
	if zone == Hitbox.HEAD: caption += "   HEADSHOT"
	if scale_hit < 1.: caption += "   REPEAT %d%%" % roundi(scale_hit*100.)
	var stop: float = take[8] + minf(.05, speed*.0015) + (.02 if zone == Hitbox.HEAD else 0.)
	if exchange.throwing:
		accent = "throw"
		environment.throw_body(dummy,dummy.dead)
	melee_web.contact(dummy)
	_impact(dummy, at, stop if finisher else .03, damage/30., accent)
	# A single lift permits a follow-up without discarding horizontal travel.
	if finisher and scale_hit >= .8 and dummy.bound <= 0. and place in ["rise", "dive", "airzip"]:
		body.combat_rebound(AirCombat.rebound(place, body.velocity, forward))
	elif juggling and scale_hit >= .8 and not dummy.dead:
		air.lift(dummy,body,duration-age)
	elif place == "juggle" and scale_hit >= .8:
		body.velocity.y = maxf(body.velocity.y, 3.4)

func _step_target(who: Target, dt: float) -> void:
	var slamming := who.ground_bounce and not who.is_on_floor()
	who.step(dt,body.global_position)
	if slamming and not who.ground_bounce and who.is_on_floor():
		air.landed(who,body)
		_accent(who,"slam")

func _release_frame() -> void:
	cinematic.target = null
	if body.has_method("frame_impact"): body.frame_impact(Vector3.ZERO,0.)

func _cancel_impact() -> void:
	cinematic.interrupt()
	_release_frame()
	body.combat_scale = 1.
	shake = 0.
	body.camera.h_offset = shoulder
	body.camera.v_offset = 0.

func _accent(who: Target, kind: String) -> void:
	impact_audio.hit(kind)
	if not kind: return
	shake = maxf(shake,1.55 if kind in ["finish","slam"] else 1.28)
	if not cinematic.trigger(kind) or holding or pending == KEY_T: return
	# A Light/Medium can borrow a launcher or break guard. Keep the normal
	# angle unless the player chose a directed launch or a powered strike.
	if kind == "break" or (kind == "launch" and sequence.tier < 2 and strike_direction != KEY_W): return
	cinematic.target = who

func _impact(dummy: Target, at: Vector3, stop: float, strength: float, kind := "") -> void:
	_opening_hit(dummy)
	# Keep contact feedback brief when the local clock already stretches it.
	_hitstop(dummy,at,minf(stop,.033) if kind else stop,strength)
	if kind or strength > .15: _accent(dummy,kind)

func _hitstop(dummy: Target, at: Vector3, stop: float, strength: float, brake := true) -> void:
	if struck and struck != dummy: struck.resume()
	freeze = 0. if air.grip == dummy else stop
	freeze_brake = brake
	struck = dummy if freeze > 0. else null
	shake = minf(1.3, maxf(shake, .35 + strength*.6))
	burst.global_position = at
	burst_age = 0.
	burst_size = .34 + strength*.36
	burst_roll = randf()*TAU

func _let_go() -> void:
	web_delta = Vector3.ZERO
	if web != Web.NONE and web != Web.LOOSE:
		if tether: shot_end = tether.web_point()
		cast_target = null
		launch_point = body.hero.wrist_position(cast_left)
		web = Web.LOOSE
		web_age = 0.
	tether = null
	pull_wanted = false

func _clear_to(dummy: Target) -> bool:
	return _ray(body.global_position+Vector3.UP*1.2, dummy.global_position+Vector3.UP).is_empty()

func try_quick_throw() -> bool:
	if not active or blocked(): return false
	var started := throwables.quick_throw()
	return started or gwen_trial != null

func object_pose(action: String) -> void:
	if action:
		stance = false
	elif object_action:
		body.hero.training_heading = Vector3.ZERO
	object_action = action

func interrupt_pair(who: Target) -> void:
	if victim == who and exchange.attached:
		interrupt_sequence("outside hit")
		return
	if air.partner == who or air.grip == who or finish.target == who or (victim == who and _committed_line()):
		interrupt_sequence("outside hit")

func object_impact(who: Target, at: Vector3, impulse: Vector3, damage: int, zone: int) -> void:
	if not is_instance_valid(who) or who.dead or damage <= 0: return
	interrupt_pair(who)
	who.level = 0
	who.hit(damage,impulse,"down" if damage >= 22 else "heavy",zone,"Object throw",0,false,at)
	chain += 1
	total += damage
	combo_left = LINK_TIME
	caption = "WEB THROW"
	_impact(who,at,.055,damage/30.,"impact" if damage >= 22 else "")

func _release_web(now: int) -> void:
	if not holding: return
	web_released_at = now
	# The release may precede the wrist cast or the shot arriving.
	release_reel = now-web_pressed_at >= HOLD_MS and web != Web.PULLING and not reel_queued

func _web_ms() -> int:
	return (Time.get_ticks_msec() if holding else web_released_at) - web_pressed_at

# A close shot can hit before key-up. Resolve the provisional line even
# during hitstop, without repeating the hit or resetting any lost speed.
func _resolve_web_tap() -> void:
	if tether.dead or tether.bound > 0. or tether != cast_target:
		_break_line()
	elif pull_wanted or _web_ms() >= HOLD_MS:
		web_delta = Vector3.ZERO
	elif not holding:
		tether.velocity += web_delta
		var who := tether
		_let_go()
		_remember_tap(who)

func _remember_tap(who: Target) -> void:
	tap_target = who
	tap_left = LINE_TIME
	if inputs.web_branch() == "sweep":
		sweep_target = who
		pending = 0
		inputs.clear()
	elif reel_queued or pending == KEY_R:
		if not try_reconnect(reel_queued): pending = 0
	reel_queued = false

func _start_sweep() -> void:
	var who := sweep_target
	sweep_target = null
	if not can_reconnect() or tap_target != who or not _clear_to(who): return
	var delta: Vector3 = who.global_position-body.global_position
	if delta.length() > 3.4: return
	_finish_move()
	tap_target = null
	sequence.clear()
	sequence.automatic = true
	move = "Sweep" if body.grounded else "Intercept"
	manual_branch = "sweep"
	victim = who
	level = 0
	held_ms = 0
	intent = "sweep"
	age = 0.
	spent_hit = false
	mirrored = false
	queued_aim = delta.slide(Vector3.UP).normalized()
	rotation_bank.record_external(move)
	_play_strike(delta,true,false)

func _failed_shot() -> void:
	review.follow = ""
	review.air_shot = null
	inputs.clear()
	reel_queued = false
	strike_after_cast = false
	if pending == KEY_R: pending = 0
	if rhythm.charging and charging_on_line:
		rhythm.charging = false
		branch_target = null

## The shot has arrived. Test the path it flew against every hitbox.
func _strike_web() -> void:
	var from := launch_point
	var shot := (cast_point-from).normalized()
	shot_end = _ray(from, cast_point).get("position",cast_point)
	web = Web.LOOSE
	web_age = 0.
	var nearest := INF
	var found: Target = null
	var part := -1
	for dummy in targets:
		if dummy.dead: continue
		var met := Hitbox.sweep(dummy.rig, from, cast_point + shot*.18, .12 if easy else .06)
		if met < 0 or from.distance_to(Hitbox.point) >= nearest or not _ray(from, Hitbox.point).is_empty(): continue
		nearest = from.distance_to(Hitbox.point)
		found = dummy
		part = met
		shot_end = Hitbox.point
	cast_target = found
	if rhythm.charging and charging_on_line: branch_target = found
	if not found:
		_failed_shot()
		return
	var zone: int = Hitbox.PARTS[part][3]
	var damage := roundi(5.*Hitbox.SCALE[zone])
	found.level = 0
	found.web(part, shot_end, shot)
	var offset := found.global_position - web_origin
	var short_press := _web_ms() < HOLD_MS
	var tap := short_press and not holding
	var impulse := Rhythm.web_push(shot, offset, tap) if found.bound <= 0. else Vector3.ZERO
	found.hit(damage, impulse, "web", zone, "Twip", 0, not cast_left, shot_end)
	if reviewed_cast and review_trial: review_trial.hits["GS01"] = true
	if not body.grounded: review.air_shot = found
	total += damage
	combo_left = maxf(combo_left, LINK_TIME)
	caption = "TWIP" + ("   HEADSHOT" if zone == Hitbox.HEAD else "")
	_impact(found, shot_end, .05, .15)
	if found.dead or found.bound > 0.:
		_failed_shot()
	elif tap:
		_remember_tap(found)
	else:
		tether = found
		web = Web.LINE
		line_left = LINE_TIME
		if reel_queued:
			pull_wanted = true
			inputs.push(KEY_T,0,combat_time)
			reel_queued = false
		if short_press:
			web_delta = (Rhythm.web_push(shot, offset, true) - impulse) * (.5 if found.heavy else 1.)

func _start_pull() -> void:
	web_delta = Vector3.ZERO
	_finish_move()
	move = "Yank"
	web = Web.PULLING
	reel_heavy = tether.heavy
	reel_speed = 0.
	web_age = 0.
	pull_wanted = false
	_face(tether)
	Moves.play(body.hero, move, false, forward, false, Rhythm.COMBAT_RATE)
	age = 0.
	duration = body.hero.player.current_animation_length/Rhythm.COMBAT_RATE
	shake = maxf(shake, .3)
	caption = "ZIP IN" if tether.heavy else "PULL"
	if not tether.heavy: tether.begin_pull()

func _in_reel_reach() -> bool:
	return tether.global_position.distance_to(body.global_position) < Target.REEL_REACH

func _reel_eta() -> float:
	if reel_speed < .5: return INF
	var gap: float = tether.global_position.distance_to(body.global_position)
	return maxf(0.,gap-(1.25 if reel_heavy else Target.HOLD))/reel_speed

func _valid_tether() -> bool:
	if not tether or tether != cast_target or tether.dead or tether.bound > 0. or tether.mark <= 0.: return false
	if (move == "Yank" or _committed_line()) and tether.heavy != reel_heavy: return false
	if _committed_line() and victim != tether: return false
	if reel_attack and not reel_heavy and not tether.pulled and tether.state != "stun": return false
	if place in AirCombat.TETHERED:
		if web != Web.PULLING or tether != victim or tether.heavy != (place == "airzip"): return false
		# On arrival Target.step replaces the pull with a short stun.
		if not tether.heavy and not tether.pulled and tether.state != "stun": return false
	return tether.global_position.distance_to(body.global_position) <= LINE_RANGE and _clear_to(tether)

func _reel_strike_due() -> bool:
	return pending == KEY_R or (rhythm.charging and charging_on_line and branch_target == tether)

func _review_follow() -> bool:
	if not review.follow or freeze > 0. or (pending and not auto_reel_pending) or rhythm.charging: return false
	var id := review.follow
	var who := tether
	if not who: return false
	review.follow = ""
	if not _valid_tether() or (web == Web.PULLING and move != "Yank"): return false
	if not body.anchor.is_empty() or not _clear_to(who) or who.dead or who.bound > 0.: return false
	if who.downed() and who.is_on_floor(): return false
	# Hand ownership passes directly to this clip. The projectile already
	# paid its cooldown. There is no second automatic R or pull controller.
	if auto_reel_pending: pending = 0
	_drop_web()
	_finish_move()
	tap_target = null
	tap_left = 0.
	reel_queued = false
	release_reel = false
	inputs.clear()
	manual_branch = ""
	victim = who
	move = id
	place = "review"
	held_ms = 0
	level = 0
	age = 0.
	mirrored = false
	spent_hit = false
	strike_direction = 0
	precise_link = false
	intent = id
	sequence.begin(level,"web",who,combat_time)
	sequence.current = id
	last_strike = id
	rotation_bank.record_external(id)
	var delta: Vector3 = who.global_position-body.global_position
	queued_aim = delta.slide(Vector3.UP).normalized()
	_play_strike(delta,true,false)
	return true

func _step_web(dt: float) -> void:
	if review.follow and _review_follow(): return
	if web == Web.NONE: return
	web_age += dt
	if web in [Web.LINE, Web.PULLING] and not _valid_tether():
		_break_line()
		return
	match web:
		Web.FLYING:
			_track_web()
			if web_age >= web_flight: _strike_web()
		Web.LINE:
			_resolve_web_tap()
			if web != Web.LINE: return
			combo_left = maxf(combo_left, .3)
			if release_reel:
				pull_wanted = true
				release_reel = false
				# A user-charged R always takes precedence over the default strike.
				if not pending and not rhythm.charging and rhythm.stamina >= Rhythm.COST[0]:
					queued_ms = 0
					queued_direction = 0
					queued_airborne = not body.grounded
					queued_target = tether
					queued_aim = (tether.global_position-body.global_position).slide(Vector3.UP).normalized()
					_queue(KEY_R,Time.get_ticks_msec())
					auto_reel_pending = true
			if holding: line_left = LINE_TIME
			else: line_left -= dt
			if pull_wanted and move in ["", "Twip"]: _start_pull()
			elif line_left <= 0.: _break_line()
			elif holding: tether.mark = maxf(tether.mark, 1.)
		Web.PULLING:
			combo_left = LINK_TIME
			if tether.heavy:
				_reel_self(dt)
				return
			reel_speed = (tether.previous-tether.global_position).dot((tether.global_position-body.global_position).normalized())/dt
			if not tether.pulled and not _committed_line():
				# A close pull can arrive stunned before the queued R is read.
				if move == "Yank" and (tether.state != "stun" or not _in_reel_reach()):
					_break_line()
				elif move != "Yank" or not _reel_strike_due():
					_let_go()
		Web.LOOSE:
			if web_age > .14: _drop_web()

## Too heavy to move, so the line brings the player in instead.
func _reel_self(dt: float) -> void:
	if move != "Yank" and not reel_attack:
		if move == "": _let_go()
		return
	var delta: Vector3 = tether.global_position - body.global_position
	var gap := delta.length() - 1.25
	if gap < .1:
		if reel_attack or _reel_strike_due():
			body.velocity = Vector3.ZERO
			return
		tether.stun(.7)
		body.velocity = Vector3.ZERO
		_let_go()
		return
	body.velocity = Vector3.ZERO
	if web_age > 2.4:
		_break_line()
		return
	var motion := delta.normalized() * minf(gap, minf(REEL_SPEED, 9.+web_age*100.)*dt)
	var start: Vector3 = body.global_position
	_carry(motion)
	reel_speed = (body.global_position-start).dot(delta.normalized())/dt

func _process(dt: float) -> void:
	if hud.visible: hud.queue_redraw()
	if outline: outline.visible = active and outlines and not targets.is_empty()
	if not active: return
	if outlines and not targets.is_empty(): _draw_outlines()
	var camera: Camera3D = body.camera
	shake = maxf(0., shake - dt*4.2)
	burst_age += dt
	dt *= cinematic.scale
	var throw := shake*shake*.10
	var clock := Time.get_ticks_msec()*.001
	# Step the view over his shoulder in a fight, or his back hides every hit.
	var close: bool = body.global_position.distance_squared_to(SITE) < 34.*34. or move != ""
	shoulder = move_toward(shoulder, .81 if close else 0., dt*4.2)
	camera.h_offset = shoulder + throw*sin(clock*83.)
	camera.v_offset = throw*sin(clock*71.+1.3)
	burst.visible = burst_age < .13
	if burst.visible:
		var size := burst_size*(.55+.75*sqrt(burst_age/.13))
		burst.global_basis = camera.global_basis.rotated(camera.global_basis.z, burst_roll).scaled(Vector3.ONE*size)
		burst.transparency = smoothstep(.06, .13, burst_age)
	strike_silk.draw(self)
	review.draw()
	melee_web.draw()
	exchange.draw()
	throwables.draw()
	if web == Web.NONE: return
	var wrist: Vector3 = body.hero.wrist_position(cast_left)
	var end := tether.web_point() if tether else shot_end
	match web:
		# A short bolt of web, not a rope growing out of the wrist.
		Web.FLYING:
			var reach := clampf(web_age/web_flight, .04, 1.)
			end = launch_point.lerp(cast_point, reach)
			if not holding: wrist = launch_point.lerp(cast_point, maxf(0., reach-.4))
		Web.LOOSE:
			if cast_target: end = cast_target.web_point()
			wrist = launch_point.lerp(end, clampf(.6+web_age/.35, 0., .98))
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

func _in_volley(dummy: Target) -> bool:
	return body.global_position.distance_squared_to(dummy.global_position) <= VOLLEY_RADIUS*VOLLEY_RADIUS and _clear_to(dummy)

func _step_volley(dt: float) -> void:
	review.volley.step(self,dt)
	if age >= duration:
		for dummy in caught:
			if is_instance_valid(dummy) and dummy in targets and not dummy.dead and _in_volley(dummy): dummy.restrain()
		_finish_move()

func _aim_strike(delta: Vector3, on_line: bool) -> void:
	attack_origin = body.global_position
	approach = body.combat_opening.attack_velocity(body.velocity)
	forward = queued_aim
	var flat := delta.slide(Vector3.UP).normalized()
	if victim and not flat.is_zero_approx() and (on_line or flat.dot(forward) > (.3 if easy else .6)):
		forward = flat
	if forward.is_zero_approx(): forward = body.facing
	lunge_left = (2.25 if easy or on_line else 1.45) if victim else 0.
	rate = Rhythm.PLAYBACK[level]*Rhythm.COMBAT_RATE
