extends CharacterBody3D

const Hero = preload("res://hero_pose.gd")
const Web = preload("res://web_rig.tscn")
const Street = preload("res://street.gd")
const Arc = preload("res://swing_profile.gd")
const Access = preload("res://surface_traversal.gd")
const WebMoves = preload("res://web_traversal.gd")
const WallRun = preload("res://wall_run.gd")
const ThreadZip = preload("res://thread_zip.gd")
const SILK_NORMAL = WebRig3D.SILK_NORMAL
const G := Arc.AIR_GRAVITY
const GROUNDED_CLEARANCE := 0.075
const CHEST := Vector3(0, 1.21, 0)
const CAM_RADIUS := 0.40
const MIN_CAMERA_PITCH := -.70
const MAX_CAMERA_PITCH := 1.24
const SWEEP_MARGIN := 0.015
const FALL_RESET := -17.0
const MAX_ROPE := 68.0
const WALK_SPEED := 2.15
const SPRINT_SPEED := 8.65
const SKIN_CLEARANCE := .12
const TRICK_MIN_TIME := .48
const ChargeJump = preload("res://charge_jump.gd")
const MAX_CHARGE_TIME := ChargeJump.FULL_TIME
const RISE_POSES := ["rise_reach", "rise_tuck", "rise_open", "rise_bound"]
enum Descent { FREE, GLIDE, DIVE, RECOVER }

var street: Street
var nyc_active=false
var pole=preload("res://pole_swing.gd").new()
var actions=preload("res://city_actions.gd").new()
var facade=preload("res://facade_actions.gd").new()
var step_lock=0.
var assisted_steps=0
var _pole_drawn=false
var _before_pole=Basis.IDENTITY
signal cue(kind:String,strength:float)
signal combat_departed(reason: String)
signal dash_started
signal dash_discarded
signal dash_segment(id: int, start: Vector3, end: Vector3, from_age: float, to_age: float)

func enter_nyc():
	if nyc_active:return
	facade.actor=self
	actions.setup(self,web.display_material)
	grind.reset()
	access.load_contacts38()
	grind.rails.enter_nyc()
	grind.enabled=true
	thread_gap.enter_nyc()
	flow.last=Vector3.INF
	flow.nearby.clear()
	flow.vents.clear()
	flow.draft_time=0.
	nyc_active=true

func _begin_step(impulse:float)->void:
	velocity.y=impulse
	grounded=false
	_coyote=0.
	_takeoff_clip="run_jump"
	_takeoff_time=.21
	_rise_clip="rise_tuck"
	step_lock=.48
	assisted_steps+=1


var grind := preload("res://rail_grind.gd").new()
var wall_run := WallRun.new(self)
var thread_gap := ThreadZip.new()
var sling := preload("res://slingshot.gd").new()
var hero: Hero
const ArmKit = preload("res://arm_harness.gd")
var harness: ArmKit
var dash_age := INF
var dash_ready := true
var vault := "forward"
var flow = preload("res://air_flow.gd").new()
var _release_side := 0.
var _in_air_blend := 0.
var _dash_thrust := 0.
var _dash_lift := 0.
var _dash_clock := 0.
var _dash_id := 0
var _dash_contact := false
var _dash_segments: Array[Dictionary] = []
var dash_tick := Vector2.ZERO
const DashContact = preload("res://combat/dash_contact.gd")
const DASH_START := DashContact.DASH_START
const DASH_END := DashContact.DASH_END
var dash_bank := 0.
var _dash_suit := -1

var access: Access
var web_moves: WebMoves
var _zip_visual := false
var _point_pose_offset := Vector3.ZERO
var _floor_pose_offset := 0.0
var _surface_rebound := false
var _contact_wish := Vector3.ZERO
var web: WebRig3D
var retiring_web: WebRig3D
var _retiring_left := false
var _cast_pending := false
var _first_cast := true
var camera: Camera3D
var lens_offset := 0.
var yaw := 0.0
var pitch := -0.021
var facing := Vector3.FORWARD
var look := Vector3.FORWARD
var aim_pick: Dictionary = {}
var scheme := preload("res://streamlined.gd").new()
var flair := preload("res://swing_flair.gd").new()
var anchor: Dictionary = {}
var rope_length := 0.0
var rope_time := 0.0
var swing_angle := 0.0
var troughs := 0
var skim_count := 0
var swing_count := 0
var pole_count := 0
var phase := "Ready"
var grounded := false
var preview_mode := false
var simulated := false
var ui_pointer := false
var peak := 0.0
var air_float := 0.0
var burst := 0.0
var impact := 0.0
var _camera_collision := SphereShape3D.new()
var _camera_query := PhysicsShapeQueryParameters3D.new()
var _pose_clearance := PhysicsShapeQueryParameters3D.new()
var _pose_wall_offset := Vector3.ZERO

var _target_timer := 0.0
var _reattach := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _airtime := 0.0
var _landing := 0.0
var _landing_clip := "land"
var _landing_rate := 1.12
var _air_from_swing := false
var _air_from_rail := false
var _resume_after_physics_frame := -1
var _stop_timer := 0.0
var _brake_clip := "stop"
var jump_style = preload("res://jump_style.gd").new()
var _takeoff_time := 0.0
var _takeoff_clip := "jump"
var _crane_freefall := false
var _air_jump_available := true
var _air_flip := ""
var _sling_trick := false
var pending_flair:=0.
var _air_flip_time := 0.0
var _air_flip_duration := .62
var charge_jump := ChargeJump.new()
var _jump_charge := -1.0
var _last_jump_charge := 0.0
var _turn_timer := 0.0
var _turn_state := "turn_right"
var _release_age := 0.0
var _release_clip := "release"
var _release_pose_time := .15
var _paired_release := false
var _met_floor := false
var _blocked_loop_steps := 0
var _floor_distance := 10.0
var _course := Vector3.FORWARD
var _requested_course := Vector3.FORWARD
var _previous_look := Vector3.FORWARD
var _aim_turn_time := 0.0
var _aim_rotation := 0.0
var _incoming_turn := Vector3.ZERO
var _clearance_contact := KinematicCollision3D.new()
var _move_intent := Vector3.ZERO
var _turn_lean := 0.0
var _steer_signal := 0.0
var _weave := 0.0
var _weave_side := 0
var _animated_weave_side := 0
var _weave_until := 0.0
var _weave_rate := 1.0
var _weave_clip := ""
var _swing_style_side := 0
var _weave_command := false
var _air_steer := 0.0
var _pump:=0.
var _pump_spent:=false
var _line_load := 0.0
var follow_camera := preload("res://momentum_camera.gd").new()
var _camera_velocity := Vector3.ZERO
var _arc_heading := Vector3.FORWARD
var _previous_angle := 0.0
var _pose_angle := 0.0
var _loop_axis := Vector3.ZERO
var _loop_blend := 0.0
var _loop_offset := 0.0
var _loop_radius := 0.0
var _loop_check_at := 0.0
var _loop_sweep := 0.0
var _loop_radial := Vector3.ZERO
var _loop_completed := false
var _trough_ready := false
var _skim_time := 0.0
var _last_pivot := Vector3.ZERO
var _has_last_pivot := false
var _swing_consumed := false
var combat_dodging := false
var combat_pursuit: Callable
var combat_float := 0.
var combat_push := 0.
var _impact_camera := preload("res://combat/impact_camera.gd").new()
var combat_scale := 1.
const TrainingRoof = preload("res://combat/training_roof.gd")
var _combat_floor := -INF
var _combat_edge := 1.
var _combat_out := Vector3.ZERO
var combat_opening := preload("res://combat/opening.gd").new()
var dazed := 0.
# Shot and falling. Until the player presses something, he will not grab walls or
# ledges by himself. player_health.gd sets `reeling`.
var reeling := false
var limp := false
var _web_input_held := false
var _swing_high_y := 0.0
var _swing_drop := 0.0
var _swing_work := 0.0
var _wire_arc := true
var _entry_source := 0
var _entry_clip := "swing_start"
var _swing_style := "swing"
var _swing_region := ""
var _swing_style_at := 0.0
var _motion_rng := RandomNumberGenerator.new()
var _swing_expression := Vector3.ZERO
var _swing_kick := "kick_drive"
var _swing_kick_rate := 1.0
var _kick_start := -INF
var _push := Vector3.ZERO
var _release_rise_time := 0.0
var _low_release := 0.0
var _rise_clip := "rise_reach"
var _release_tricks: Array[Dictionary] = []
var _release_trick_step := -1
var _release_trick_rate := 1.0
var _fall_tricks_pending := false
var _release_steering := 0.0
var descent := Descent.FREE
var _descent_active := false
var _manual_descent := false
var _descent_height := INF
var _descent_time := INF
var _survey_time := 0.0
var _dive_age := 0.0
var _tuck := 0.0
var _spread := 0.0
var _ground_acceleration := 0.0
var _ride: AnimatableBody3D
var _ride_foot := Vector3.ZERO
var _ride_speed := Vector3.ZERO
var _pivot_velocity := Vector3.ZERO

func configure(world: Street, initial_suit := 1) -> void:
	street = world
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.63
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.83
	add_child(collider)

	hero = Hero.new()
	hero.top_level = true
	hero.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(hero)
	hero.choose(initial_suit)
	access = Access.new(self, world, hero, collider)
	var silk := WebRig3D.silk_material()
	web = make_strand(silk)
	retiring_web = make_strand(silk)

	camera = Camera3D.new()
	camera.fov = 70
	camera.near = 0.16 if street.full_city else 0.075
	camera.far = 730.0 if street.browser_city else (1450.0 if street.full_city else 650.0)
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	add_child(grind)
	grind.setup(self)
	add_child(thread_gap)
	thread_gap.setup(self, silk)
	sling.setup(self, silk)
	add_child(flow)
	flow.setup(self)
	_camera_collision.radius = CAM_RADIUS
	var pose_range := SphereShape3D.new()
	pose_range.radius = 1.55
	_pose_clearance.shape = pose_range
	_pose_clearance.collision_mask = Street.WALL_LAYER
	web_moves = WebMoves.new(self, street, access, hero, camera)
	get_global_transform_interpolated()
	# Use the actual first viewing cell for collision and streaming. An
	# intermediate roof spawn queues an unrelated neighbourhood of detail.
	if street.browser_start.is_finite() and not "--skip-locker" in OS.get_cmdline_user_args():
		respawn(false, street.browser_start, 0.)
	else:
		respawn(false)

func prepare_dash() -> void:
	if _dash_suit == hero.index: return
	_dash_suit = hero.index
	if not harness:
		harness = ArmKit.new()
		harness.hero = hero
		add_child(harness)
	dash_age = INF
	harness.select_style(ArmKit.for_suit(Hero.CHARACTERS[hero.index]))

func _step_dash(dt: float, controls: Dictionary, held: bool) -> void:
	if grounded or (not anchor.is_empty() and rope_time >= .12):
		dash_ready = true
	var blocked := (grounded or ui_pointer or preview_mode or access.active() or wall_run.active
		or grind.active or thread_gap.active or sling.active or web_moves.zipping() or web_moves.pulling())
	if blocked:
		dash_age = INF
		return
	var interrupt: bool = ((held and not _web_input_held) or controls.get("zip",false)
		or controls.get("point_launch",false) or controls.get("jump",false)
		or controls.get("trick",false)
		or controls.get("grind",false) or controls.get("thread_gap",false))
	if interrupt:
		dash_age = INF
	if dash_age < INF:
		dash_age += dt
		if dash_age >= ArmKit.END: dash_age = INF
	if not controls.get("arm_dash",false) or not dash_ready:return
	_prepare_dash_launch(held)
	if combat_opening.charge.available():
		_begin_roof_charge("arm", combat_opening.charge.acquire.call(), 1.)
		return
	# Add impulse to the current trajectory. A descent trades some of its
	# vertical speed for range, while a rising release keeps its climb.
	var pace := horizontal(velocity).length()
	var dive_speed := minf(54., maxf(0.,-velocity.y))
	_dash_thrust = lerpf(32.,18.,smoothstep(10.,82.,pace)) + .29*dive_speed
	_dash_lift = 8. + .74*dive_speed - minf(6.,maxf(0.,velocity.y)*.26)
	vault = "forward"
	var chest := global_position + CHEST
	if pitch > .54 and _measure_floor() > 6. and street.hit(chest,chest-Vector3.UP*12.).is_empty():
		vault = "dive"
		_dash_thrust *= .52
		_dash_lift = -46. - maxf(0.,velocity.y)
	else:
		var wall := street.hit(chest,chest+look*clampf(4.+pace*.19,5.,14.),Street.WALL_LAYER)
		if not wall.is_empty() and absf(wall.normal.y)<.32 and street.hit(chest,chest+Vector3.UP*8.).is_empty():
			vault = "wall"
			var normal: Vector3 = wall.normal
			velocity = velocity.slide(normal)+normal*2.5
			_dash_lift = 43. + dive_speed*.95
			_dash_thrust = 0.
		elif pitch < -.50 and street.hit(chest,chest+Vector3.UP*8.).is_empty():
			vault = "rise"
			_dash_lift += 16.
			_dash_thrust *= .72
	_dash_clock = 0.
	dash_bank = 0.
	dash_age = 0.
	dash_ready = false
	burst = .46
	_dash_id += 1
	_dash_contact = vault != "wall"
	dash_started.emit()

func _prepare_dash_launch(held: bool) -> void:
	# The visual kit can finish streaming during the move. Never hold input for IO.
	prepare_dash()
	if not harness.loaded() and not harness.request:
		harness.select_style(ArmKit.for_suit(Hero.CHARACTERS[hero.index]))
	if not anchor.is_empty(): detach(false)
	clear_flight()
	_air_from_swing = false
	_air_flip_time = 0.
	_takeoff_time = 0.
	_jump_buffer = 0.
	_crane_freefall = false
	_swing_consumed = held

func _begin_roof_charge(kind: String, target: Node3D, power: float) -> void:
	_coyote = 0.
	_dash_thrust = 0.
	_dash_lift = 0.
	_dash_contact = false
	_dash_id += 1
	dash_started.emit()
	combat_opening.charge.begin(self, kind, target, power)
	vault = "forward"
	dash_bank = 0.
	dash_age = 0.
	if kind == "arm": dash_ready = false
	burst = .46

func _advance_roof_charge(dt: float) -> void:
	var charge := combat_opening.charge
	dash_tick = Vector2(charge.age, charge.age+dt)
	var segment := charge.advance(self, dt)
	if not segment.is_empty(): _dash_segments.append(segment)
	if charge.kind.is_empty(): return
	# Drive the existing forward arm kit and fitted dash pose on both casts.
	dash_age = .82*charge.age/charge.duration
	_airtime += dt
	_floor_distance = _measure_floor()
	_update_pose(charge.heading, false)

func _discard_dash() -> void:
	combat_opening.charge.stop(self)
	_dash_segments.clear()
	_dash_contact = false
	dash_discarded.emit()

func respawn(at_street: bool, spawn := Vector3.INF, heading := INF) -> void:
	_discard_dash()
	frame_impact(Vector3.ZERO,0.)
	combat_scale = 1.
	combat_opening.reset()
	combat_dodging = false
	dazed = 0.
	reeling = false
	limp = false
	if hero: hero.training_heading = Vector3.ZERO
	if nyc_active:
		pending_flair=0.
		step_lock=0.
		actions.reset()
		facade.reset()
		pole.reset()
		thread_gap.lift_lock=0.
	jump_style.age=1.
	clear_touch()
	dash_age = INF
	dash_ready = true
	if harness: harness.reset_visual()
	scheme.reset()
	flair.stop()
	grind.reset()
	wall_run.reset()
	thread_gap.reset()
	sling.reset()
	flow.reset()
	sling.camera_mix = 0.
	charge_jump.camera_load = 0.
	charge_jump.camera_rise = 0.
	access.reset()
	web_moves.reset()
	_zip_visual = false
	_point_pose_offset = Vector3.ZERO
	_floor_pose_offset = 0.0
	_surface_rebound = false
	web.clear_visual()
	retiring_web.clear_visual()
	_cast_pending = false
	_first_cast = true
	anchor = {}
	_ride = null
	_ride_speed = Vector3.ZERO
	_pivot_velocity = Vector3.ZERO
	aim_pick = {}
	position = spawn if spawn.is_finite() else (street.street_floor if at_street else street.roof_floor)
	if street.browser_city:
		# Let physics update the teleported body before testing motion.
		_resume_after_physics_frame = Engine.get_physics_frames() + 1
	if street.stream and not street.load_all_cells:
		if street.stream.packs:
			street.stream.refresh(position)
		else:
			street.stream.prime(position)
	reset_physics_interpolation()
	hero.global_position = global_position
	yaw = heading if is_finite(heading) else (0.0 if at_street else Street.ROOF_YAW)
	pitch = -.08
	look = Vector3(-sin(yaw), 0.0, -cos(yaw))
	_previous_look = look
	_aim_turn_time = 0.0
	_aim_rotation = 0.0
	_incoming_turn = Vector3.ZERO
	facing = look
	_course = look
	velocity = Vector3.ZERO
	_move_intent = Vector3.ZERO
	_turn_lean = 0.0
	_ground_acceleration = 0.0
	_steer_signal = 0.0
	_weave = 0.0
	_weave_side = 0
	_air_steer = 0.0
	_line_load = 0.0
	grounded = false
	_airtime = 0.0
	_coyote = 0.0
	_jump_buffer = 0.0
	_jump_charge = -1.0
	_last_jump_charge = 0.0
	_target_timer = 0.0
	_reattach = 0.0
	_landing = 0.0
	_air_from_swing = false
	_release_age = 0.0
	_takeoff_time = 0.0
	_crane_freefall = false
	_air_jump_available = true
	_air_flip_time = 0.0
	_pose_wall_offset = Vector3.ZERO
	_stop_timer = 0.0
	_turn_timer = 0.0
	clear_flight()
	_met_floor = false
	_skim_time = 0.0
	swing_angle = 0.0
	_pose_angle = 0.0
	_loop_axis = Vector3.ZERO
	_loop_blend = 0.0
	_loop_offset = 0.0
	_loop_radius = 0.0
	_loop_check_at = 0.0
	_loop_sweep = 0.0
	_loop_completed = false
	_has_last_pivot = false
	_swing_consumed = false
	burst = 0.0
	impact = 0.0
	phase = "Ready"
	follow_camera.reset()
	_camera_velocity = Vector3.ZERO
	camera.global_position = global_position - look * 4.6 + Vector3.UP * 2.0 + look.cross(Vector3.UP) * .62
	camera.look_at(global_position + look * 1.4 + Vector3.UP * 1.5)
	hero.rotation = Vector3(0.0, atan2(facing.x, facing.z), 0.0)
	hero.play_motion("idle", 1.0, true)
	hero.reset_web_pose()

func cross_portal(at: Vector3, forward: Vector3) -> void:
	_discard_dash()
	# Keep the current clip, cooldowns and input. Detach all old world-space anchors.
	var speed := clampf(velocity.length(),22.,70.)
	_release_for_contact()
	_leave_vehicle(false)
	web.clear_visual()
	retiring_web.clear_visual()
	wall_run.finish_flight()
	aim_pick = {}
	_target_timer = 0.
	_reattach = .18
	grounded = false
	_airtime = 0.
	_crane_freefall = true
	_air_from_rail = false
	_push = Vector3.ZERO
	global_position = at
	facing = forward
	_course = forward
	look = forward
	_previous_look = forward
	yaw = atan2(-forward.x,-forward.z)
	pitch = .09
	velocity = forward * speed + Vector3.UP * clampf(velocity.y,-2.,6.)
	_camera_velocity = velocity
	flow.reset()
	web_moves.cross_portal(forward)
	scheme.reset()
	hero.global_position = at
	hero.rotation = Vector3(0.,atan2(forward.x,forward.z),0.)
	camera.global_position = at + Vector3.UP*2.1 - forward*8.5
	camera.look_at(at+Vector3.UP*1.25+forward*2.)
	follow_camera.reset()
	reset_physics_interpolation()
	hero.reset_physics_interpolation()
	camera.reset_physics_interpolation()
	burst = .48

func leave_hanging_start(feet: Vector3, direction: Vector3, fall_phase := -1.) -> void:
	respawn(false, feet, atan2(-direction.x, -direction.z))
	velocity = direction * 12.0 + Vector3.DOWN * 3.8
	_camera_velocity = velocity
	pitch = .05
	_crane_freefall = true
	if fall_phase >= 0.:
		# The title has already played the takeoff. Do not crossfade through
		# the standing animation installed by respawn.
		hero.player.stop(true)
		hero.play_motion("fall", 1., true, 0)
		hero.reset_web_pose()
		hero.player.seek(fall_phase, true)
	else:
		_takeoff_clip = "run_jump"
		_takeoff_time = .17
		hero.play_motion(_takeoff_clip, 1.1, true)
		hero.player.advance(0.0)

func is_recovering_from_crane() -> bool:
	# A held cast can precede a valid anchor. Preserve the somersault
	# until a new action actually takes ownership of the pose.
	return not preview_mode and not grounded and hero.current in ["run_jump", "fall"] and anchor.is_empty()

func is_in_opening_fall() -> bool:
	return _crane_freefall and not grounded and not preview_mode and not wall_run.active

func _uses_symbiote() -> bool:
	return Hero.CHARACTERS[hero.index] in ["black_suited", "symbiote_blend", "symbiote_ps5", "ultimate_black"]

func make_strand(silk: StandardMaterial3D, width_scale := 1.) -> WebRig3D:
	var strand := Web.instantiate() as WebRig3D
	strand.display_material = silk
	strand.symbiote_active = _uses_symbiote
	strand.strand_scale = width_scale
	strand.solver_iterations = 14
	strand.attached_slack_limit = 1.027
	strand.interpolate_visuals = true
	strand.render_thin_strand = true
	strand.top_level = true
	strand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(strand)
	return strand

# Touch events can begin and end between physics ticks. Preserve those edges
# while sampling the stick and sustained holds at the normal physics rate.
var touch_axis := Vector2.ZERO
var _held_touch := 0
var _pending_touch := 0
const TARGET_HOLD := .21
var _target_press := -1.
var target_charging := false

# A ground tap commits on release. Airborne targeting stays immediate.
func _resolve_target(commands: Dictionary, pressed: bool, down: bool, dt: float) -> void:
	if ui_pointer:
		_target_press = -1.
		target_charging = false
		return
	# A displayed pole or rift takes the press, before a ground hold can retarget.
	if pressed and nyc_active and scheme.action in ["pole","portal"] and not target_charging and not sling.active:
		_target_press = -1.
		commands.context = true
		return
	# Commit on press while the gate is visible, even on the ground.
	if pressed and is_instance_valid(web_moves.portal) and not target_charging and not sling.active:
		web_moves.refresh_targets(true)
		if web_moves.zip_candidate.has("portal") and web_moves.can_zip():
			_target_press = -1.
			commands.zip = true
			commands.guided = true
			return
	var tap := false
	if pressed:
		if grounded and not _ride and not sling.active and not grind.active and not access.active() and not web_moves.pulling():
			_target_press = 0.
		else:
			tap = true
	if _target_press >= 0.:
		if not grounded or commands.jump or commands.swing:
			_target_press = -1.
		elif not down:
			tap = true
			_target_press = -1.
		else:
			_target_press += dt
			if _target_press >= TARGET_HOLD:
				_target_press = -1.
				target_charging = true
				commands.sling_start = true
	if target_charging:
		commands.sling_hold = down
		target_charging = down and grounded
	if tap:commands.context=true


func touch_keys(mask: int) -> void:
	_pending_touch |= mask & ~_held_touch
	_held_touch = mask

func clear_touch() -> void:
	_target_press = -1.
	target_charging = false
	touch_axis = Vector2.ZERO
	_held_touch = 0
	_pending_touch = 0

func _merge_touch(commands: Dictionary) -> void:
	var taps := _pending_touch
	_pending_touch = 0
	if not touch_axis.is_zero_approx():
		commands.move = touch_axis
		commands.sprint = commands.sprint or touch_axis.length_squared()>.72
	if (_held_touch | taps) & 1: commands.swing = true
	if taps & 1: commands.cast_down = true
	if taps & 2: commands.jump = true
	if (_held_touch | taps) & 2: commands.jump_held = true
	if taps & 4: commands.target_tap = true
	if taps & 8: commands.trick = true
	if _held_touch & 16: commands.dive = true
	if taps & 32: commands.sling_start = true
	if _held_touch & 32: commands.sling_hold = true

func swing_cast_down() -> bool:
	return Input.is_action_just_pressed("swing") and swing_held()

func swing_held() -> bool:
	# Portrait clicks share the mouse with swing. A held keyboard swing must
	# survive a trip to the locker, even if the pointer is still over the grid.
	if not ui_pointer and not combat_opening.mouse_web: return Input.is_action_pressed("swing")
	return Input.is_key_pressed(KEY_Q)

func _physics_process(dt: float) -> void:
	if simulated or preview_mode:
		return
	var rotate := Input.get_axis("camera_left", "camera_right")
	yaw = wrapf(yaw - rotate * dt * 1.8, -PI, PI)
	pitch = clampf(pitch + Input.get_axis("camera_up", "camera_down") * dt, MIN_CAMERA_PITCH, MAX_CAMERA_PITCH)
	var right_click := Input.is_action_just_pressed("context_web") and not ui_pointer
	var commands := {
		"move": Input.get_vector("left", "right", "forward", "back"),
		"sprint": Input.is_action_pressed("sprint"),
		"swing": swing_held(),
		"trick": Input.is_action_just_pressed("swing_trick"),
		"arm_dash": false,
		"jump": Input.is_action_just_pressed("jump"),
		"jump_held": Input.is_action_pressed("jump"),
		"dive": Input.is_action_pressed("dive"),
		"zip": Input.is_action_just_pressed("zip"),
		"context": false,
		"cast_down": scheme.enabled and swing_cast_down(),
		"shift_down": scheme.enabled and Input.is_action_just_pressed("sprint"),
		"point_launch": Input.is_action_just_pressed("point_launch"),
		"grind": Input.is_action_just_pressed("grind"),
		"sling_start": Input.is_action_just_pressed("slingshot"),
		"sling_hold": Input.is_action_pressed("slingshot"),
		"thread_gap": Input.is_action_just_pressed("thread_gap"),
		"corner_tether": Input.is_action_just_pressed("corner_tether"),
	}
	if _held_touch or _pending_touch or not touch_axis.is_zero_approx():
		_merge_touch(commands)
	_resolve_target(commands,right_click or commands.get("target_tap",false),
		Input.is_action_pressed("context_web") or (_held_touch & 4) != 0,dt)
	# The dodge already carries the body. A held second tap must not add a run.
	if combat_dodging: commands.move = Vector2.ZERO
	# Aim and input sampling use wall time. Integrate only the combat body
	# on the local impact clock and hand control straight back on departure.
	if hero and (hero.training_heading != Vector3.ZERO or combat_float > 0.) and not commands.get("swing",false) and not commands.get("jump",false):
		dt *= combat_scale
	if dazed > 0.:
		dazed = maxf(0., dazed-dt)
		commands = {"move": Vector2.ZERO}
	limp = reeling and (commands.move as Vector2).is_zero_approx() and not commands.get("swing",false) and not commands.get("jump",false)
	step(dt,commands)

func _guard_wall(previous:Vector3):
	var chest=global_position+CHEST
	var motion=chest-previous
	var d=motion.length_squared()
	if d<.000001 or d>96.*96.:return
	var skip:Array[RID]=[]
	for i in 4:
		var hit=street.hit(previous,chest,4,skip)
		if hit.is_empty():return
		if hit.collider.get_meta("semantic_kind","")!="building":
			skip.append(hit.rid)
			continue
		if hit.normal.dot(motion)>=-.0001:return
		global_position=previous-CHEST
		_discard_dash()
		velocity=velocity.slide(hit.normal)
		if actions.goal:actions.leave()
		return

func horizontal(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

func _step_slingshot(dt: float, controls: Dictionary) -> bool:
	if not sling.active:
		if not controls.get("sling_start", false) or ui_pointer or not grounded or _ride or not anchor.is_empty():
			return false
		var combat := combat_opening.charge.available()
		var enemy: Node3D = combat_opening.charge.acquire.call() if combat else null
		if not sling.acquire(self):
			if not enemy or not sling.acquire_roof(self, enemy): return false
		if combat:
			sling.combat_only = true
			if enemy:
				var line := horizontal(enemy.global_position-global_position)
				if not line.is_zero_approx(): sling.heading = line.normalized()
		web_moves.reset()
		_move_intent = Vector3.ZERO
		_jump_charge = -1.
		_jump_buffer = 0.
		_landing = 0.
		_stop_timer = 0.
		_turn_timer = 0.
		velocity = Vector3.ZERO
		if sling.pins.size() == 1:
			hero.play_motion("sling_pull" if sling.single_left else "sling_pull_mirror",1.,true,1)
		else:
			hero.play_motion("jump_charge", 1., true, 0)
	if ui_pointer or _floor_distance > GROUNDED_CLEARANCE:
		sling.reset()
		return false
	# Align with the selected gap while the player braces.
	var heading := sling.heading
	yaw = lerp_angle(yaw, atan2(-heading.x, -heading.z), 1. - exp(-16. * dt))
	look = Vector3(-sin(yaw), 0., -cos(yaw))
	if controls.get("sling_hold", false):
		sling.age += dt
		phase = "Web slingshot"
		return true
	var fighting := combat_opening.charge.available()
	if sling.combat_only or fighting:
		var target: Node3D = combat_opening.charge.acquire.call() if fighting else null
		if sling.age < sling.CONTACT or not target or not sling.pins_visible(self):
			sling.reset()
			return false
		sling.release = 0.
		_prepare_dash_launch(false)
		_begin_roof_charge("sling", target, sling.power)
		_advance_roof_charge(dt)
		return true
	var launch := sling.launch_velocity(heading, sling.power)
	if sling.age < sling.CONTACT or not _air_path_clear(launch, .24):
		var blocked := sling.age >= sling.CONTACT
		sling.reset()
		if blocked:
			sling.notice = 1.35
		return false
	sling.release = 0.
	clear_flight()
	_air_from_swing = false
	grounded = false
	_airtime = 0.
	_coyote = 0.
	_air_jump_available = true
	_swing_consumed = false
	_reattach = .08
	_target_timer = 0.
	_takeoff_clip = "run_jump"
	_takeoff_time = .52
	_rise_clip = "rise_bound"
	# Accelerate through the extension rather than snapping to cruise speed.
	_release_age = 0.
	velocity = launch * .14
	_push = launch - velocity
	burst = 1.
	_update_pose(Vector3.ZERO, false)
	return true

## Contact can come after landing. Let flight integration carry the rebound
## without triggering an assisted step or replacing the strike pose.
func combat_follow(point: Vector3) -> bool:
	if not grounded or not anchor.is_empty() or dazed > 0. or ui_pointer: return false
	var delta := point-global_position
	var flat := horizontal(delta)
	var travel := flat.normalized()*clampf(flat.length()-1.1,0.,1.6)
	var lift := clampf(delta.y+1.4,1.6,2.5)
	if test_move(global_transform,Vector3.UP*lift + travel): return false
	cancel_charge()
	_jump_buffer = 0.
	_air_jump_available = true
	_takeoff_time = .18
	_takeoff_clip = "rise_tuck"
	_rise_clip = "rise_reach"
	combat_rebound(horizontal(velocity).limit_length(5.)*.35 + travel*3. + Vector3.UP*sqrt(2.*G*lift))
	_leave_vehicle(true)
	return true

func combat_air_hit() -> void:
	if not grounded: combat_float = .18

func combat_rebound(launch: Vector3) -> void:
	velocity = launch
	grounded = false
	_coyote = 0.

## Knocked off balance by a hit. He keeps falling and sliding, but the controls are
## dead for `time` seconds. Holding the web button through it catches at the end.
func knock(push: Vector3, time: float) -> void:
	_discard_dash()
	if not anchor.is_empty(): detach(false)
	if wall_run.active: wall_run.reset()
	if grind.active: grind.reset()
	if thread_gap.active: thread_gap.reset()
	if sling.active: sling.reset()
	if access.active(): access.reset()
	if web_moves.pulling() or web_moves.zipping(): web_moves.reset()
	if flow.wings.active: flow.reset()
	flair.stop()
	clear_flight()
	_push = Vector3.ZERO
	_air_from_swing = false
	velocity = push
	if push.y > 1.: _begin_step(push.y)
	dazed = time

func step(dt: float, controls: Dictionary) -> void:
	var previous=global_position+CHEST
	_step_motion(dt,controls)
	if nyc_active:_guard_wall(previous)
	# Wait for the building guard to accept the move, even on a landing tick.
	if not _dash_segments.is_empty():
		for segment in _dash_segments:
			dash_segment.emit(_dash_id, segment.start, segment.end, segment.from_age, segment.to_age)
		_dash_segments.clear()
	var charge := combat_opening.charge
	if charge.kind != "" and charge.age >= charge.duration: charge.stop(self)

func _step_motion(dt: float, controls: Dictionary) -> void:
	if Engine.get_physics_frames() <= _resume_after_physics_frame:
		return
	if nyc_active:
		street.skyline.update_at(global_position)
		if not street.skyline.ready_cell(global_position) or not street.skyline.ready_cell(global_position+velocity*dt):return
		step_lock=maxf(0.,step_lock-dt)
		if actions.skim and controls.get("jump",false):
			actions.skim=false
			_begin_step(14.)
			cue.emit("jump",.8)
			return
	if scheme.enabled and controls.has("context"):
		scheme.resolve(self,controls,dt)
	_decrement(dt)
	_follow_vehicle(dt)
	_update_moving_anchor(dt)
	wall_run.tick(dt)
	access.tick(dt)
	web_moves.tick(dt)
	sling.tick(dt)
	if combat_opening.charge.kind != "":
		var cast: bool = controls.get("swing", false) and not _web_input_held
		if cast or controls.get("zip", false) or controls.get("point_launch", false) or controls.get("trick", false):
			_discard_dash()
		else:
			_web_input_held = controls.get("swing", false)
			_advance_roof_charge(dt)
			return
	if street.carrying(): street.step_carry(dt)
	if charge_jump.strength > 0.:
		charge_jump.age += dt
		if charge_jump.age >= 1.9 or velocity.y <= (-3.1 if charge_jump.vertical else 0.) or grounded:
			charge_jump.stop()
	_surface_rebound = false
	look = Vector3(-sin(yaw), 0.0, -cos(yaw))
	var mouse_turn := _previous_look.signed_angle_to(look, Vector3.UP)
	_aim_rotation = lerpf(_aim_rotation, clampf(mouse_turn / dt, -4.2, 4.2), 1.0 - exp(-22.0 * dt))
	var move: Vector2 = controls.get("move", Vector2.ZERO)
	hero.motion_velocity = velocity
	hero.motion_steer = maxf(absf(move.x), absf(_steer_signal))
	if absf(mouse_turn) > .0015 or absf(move.x) > .08:
		if _aim_turn_time <= 0.0:
			_incoming_turn = horizontal(velocity).normalized()
		_aim_turn_time = 1.45
	else:
		_aim_turn_time = maxf(0.0, _aim_turn_time - dt)
	_previous_look = look
	var speed := horizontal(velocity).length()
	var high_speed := smoothstep(27.0, 68.0, speed)
	_air_steer = move_toward(_air_steer, move.x, dt * (12.0 if is_zero_approx(move.x) else lerpf(7.5, 5.0, high_speed)))
	var lateral := move.x if grounded else _air_steer
	var wish := (look.cross(Vector3.UP) * lateral - look * move.y).limit_length()
	var has_move := wish.length_squared() > .02
	var sprint: bool = controls.get("sprint", false)
	wall_run.sprinting = sprint
	var held: bool = controls.get("swing", false)
	var jump: bool = controls.get("jump", false)
	# The combat tether moves the capsule until recovery or interruption.
	if combat_opening.kicking:
		if not held: _swing_consumed = false
		_web_input_held = held
		return
	if nyc_active and not preview_mode:
		var travel=wish.normalized() if has_move else look
		if pole.active:
			pole.advance(self,dt,held,travel)
			peak=maxf(peak,velocity.length())
			return
		pole.exit_age+=dt
		if not (flow.hanging or sling.active or wall_run.active or access.active() or web_moves.pulling() or web_moves.zipping() or thread_gap.active or grind.active):
			# Keep Flow64's own zip, hang, portal and point-launch arbitration.
			# Only mapped Citywide contacts or a clear surface fallback take over.
			var local=controls.duplicate()
			local.zip=false
			local.point_launch=false
			if controls.get("context",false) and not controls.get("hang",false) and not controls.get("sling_start",false) and not (web_moves.can_zip() and web_moves.zip_candidate.has("portal")):
				var request={}
				if scheme.action in ["pole","portal"] and (not scheme.enabled or controls.get("guided",false)):
					var chosen_id=scheme.offered_id
					var offer=actions.assisted("",Vector3.INF,true,chosen_id)
					if offer and offer.semantic_id==chosen_id:request.selection=offer
					else:
						controls=controls.duplicate()
						controls.zip=false
				elif not controls.get("guided",false):
					if not web_moves.select_point().is_empty() and scheme.action=="point_launch":
						controls=controls.duplicate()
						controls.point_launch=true
						controls.zip=false
						controls.guided=true
					else:actions.resolve(request)
				var chosen=request.get("selection",{})
				if chosen.has("portal"):
					if actions.hold:actions.leave()
					if web_moves.try_gate(actions.portal,velocity,grounded or _floor_distance<.26):
						if flow.wings.active:flow.wings.reset()
						dash_age=INF
						_start_web_zip()
						return
					controls=controls.duplicate()
					controls.zip=false
				elif chosen and (chosen.has("bar") or chosen.has("car") or (not controls.get("guided",false) and not controls.get("grind",false) and not controls.get("thread_gap",false))):
					local.selection=chosen
					controls=controls.duplicate()
					controls.zip=false
					local.grind=false
					local.thread_gap=false
				elif request.get("thread_gap",false) or request.get("grind",false):
					controls=controls.duplicate()
					controls.thread_gap=request.get("thread_gap",false)
					controls.grind=request.get("grind",false)
					controls.zip=false
					controls.point_launch=false
					controls.guided=false
			if controls.get("point_launch",false) and not controls.get("context",false) and web_moves.select_point().is_empty():
				var roof=actions.find(true)
				if roof.has("car"):
					local.selection=roof
					local.direct_point=true
			if actions.hold and not local.has("selection") and (controls.get("point_launch",false) or controls.get("zip",false)):
				actions.leave()
			if actions.step(dt,local) or facade.step(dt,controls):
				if flow.wings.active:flow.wings.reset()
				dash_age=INF
				return
			if not grounded and _reattach<=0. and anchor.is_empty() and held and not jump and not controls.get("dive",false) and not street.swing_bars.is_empty() and pole.try_catch(self,dt):
				if flow.wings.active:flow.wings.reset()
				dash_age=INF
				pole.advance(self,dt,held,travel)
				return
	if flow.hang_step(dt,controls): return
	if flow.wings.input_step(self,dt,controls,held,-mouse_turn):
		controls=controls.duplicate()
		controls.jump=false
		jump=false
	flow.track_exit(dt,held)
	var dive: bool = controls.get("dive", false)
	# Ground and contact moves own their jump. Only free flight spends a dash.
	if jump and not grounded and _coyote <= 0. and anchor.is_empty() and not (
		wall_run.active or grind.active or thread_gap.active or access.active() or
		web_moves.pulling() or web_moves.zipping() or preview_mode or ui_pointer):
		if not (dash_ready and combat_opening.charge.available()) and wall_run.try_near(wish, true, _air_from_swing):
			_web_input_held = held
			return
		controls = controls.duplicate()
		controls.arm_dash = dash_ready
		controls.jump = false
		jump = false
	_step_dash(dt,controls,held)
	if combat_opening.charge.kind != "":
		_web_input_held = held
		_advance_roof_charge(dt)
		return
	if wall_run.active:
		if held and not _web_input_held and not jump:
			wall_run.swing_off()
		else:
			wall_run.step(dt, move, sprint, jump)
			_web_input_held = held
			return
	var intent := wish.normalized() if has_move else look
	if not grounded and absf(lateral) > .01 and move.y <= 0.0:
		var full_deflection := lerpf(1.22, .66, high_speed)
		var diagonal := lerpf(1.0, .76, -move.y)
		intent = look.rotated(Vector3.UP, -lateral * full_deflection * diagonal)
	_floor_distance = _measure_floor()
	if grounded:
		_combat_floor = global_position.y
		combat_opening.guarding_landing = false
	_contact_wish = wish
	var zip_frame := web_moves.zipping()
	if zip_frame:
		var latched := web_moves.zip_latched()
		var outcome := web_moves.advance_zip(dt)
		if not latched and web_moves.zip_latched():
			burst = .28 + web_moves.move_power * .30
		if outcome == WebMoves.Result.PULLING:
			jump = false
			dive = false
		else:
			_reattach = .045
	if web_moves.pulling():
		var cancel_press: bool = controls.get("point_launch",false) or controls.get("context",false)
		if jump or cancel_press or (held and not _web_input_held):
			web_moves.cancel_point()
			_web_input_held = false
			_air_jump_available = true
			_update_pose(wish,sprint)
			return
		_web_input_held = held
		var result := web_moves.follow_point(dt, wish if has_move else Vector3.ZERO)
		if result != WebMoves.Result.PULLING:
			_reattach = .14
			_air_jump_available = true
			_web_input_held = held
			if result == WebMoves.Result.LAUNCHED:
				burst = .62
		_update_pose(wish, sprint)
		return
	if access.active():
		web_moves.cancel_zip()
		access.step(dt, -move.y, jump, held)
		if access.active():
			_pose_access()
		else:
			grounded = access.landed
			_airtime = 0.0
			_coyote = .11 if grounded else 0.0
			_reattach = maxf(_reattach, .10)
			_update_pose(wish, sprint)
		return
	var want_point: bool = controls.get("point_launch", false)
	var want_zip: bool = controls.get("zip", false)
	var want_grind: bool = controls.get("grind", false)
	var guided: bool = controls.get("guided",false)
	var thread_pressed: bool = controls.get("thread_gap", false)
	if _crane_freefall and (grounded or held or jump or dive or want_point or want_zip or want_grind or thread_pressed):
		_crane_freefall = false
	if not (zip_frame or grind.active or thread_gap.active) and _step_slingshot(dt, controls):
		_web_input_held = held
		return
	if thread_gap.step(dt, thread_pressed, not (zip_frame or want_point or want_zip or want_grind or grind.active), guided):
		_web_input_held = held
		return
	if grind.active:
		grind.step(dt, controls)
		_web_input_held = held
		return
	if not guided: web_moves.refresh_targets(want_point or want_zip)
	var web_input := Vector3.ZERO
	if (want_point or (want_zip and not guided)) and move.length_squared() > .04:
		web_input = (look.cross(Vector3.UP)*move.x - look*move.y).normalized()
	if want_zip and not want_point and not want_grind and not zip_frame and web_moves.try_zip(velocity, grounded or _floor_distance < .26, web_input):
		_start_web_zip()
		return
	if want_point and not want_grind and not zip_frame:
		var bearing := -camera.global_basis.z if web_input.is_zero_approx() else web_input
		if web_moves.begin_point(web_moves.select_point(), bearing, velocity):
			_web_input_held = held
			_release_for_contact()
			_leave_vehicle(false)
			grounded = false
			_swing_consumed = false
			_airtime = 0.0
			hero.web_left = web_moves.cast_left
			hero.play_motion(web_moves.clip, web_moves.rate, true)
			phase = web_moves.caption
			return
	if not zip_frame and grind.step(dt, controls):
		_web_input_held = held
		return
	if controls.get("corner_tether", false) and held and not anchor.is_empty():
		_try_corner_tether(move.x, speed)
	if grounded and not jump and _jump_charge < 0.0:
		wall_run.mark_ground_approach(wish)
		var depart := held and not _web_input_held
		if (depart or has_move) and access.ground_approach(intent, speed, depart, has_move):
			_web_input_held = held
			_begin_access()
			return
	if not zip_frame and wall_run.try_near(wish, jump and anchor.is_empty(), not anchor.is_empty() or _air_from_swing):
		_web_input_held = held
		return

	if not held:
		# A boost also consumes the current press.
		_swing_consumed = false
		if not anchor.is_empty():
			detach(jump)
			jump = false
	_requested_course = intent
	_course = intent
	if web_moves.springing() and (not has_move or web_moves.pose_time > .17):
		# Let the exit clear the overhang before aim can steer back into it.
		_course = web_moves.steering()
	elif web_moves.corner_time > 0.0 and not anchor.is_empty():
		_course = web_moves.corner_course()
	elif (not grounded or held) and _aim_turn_time > 0.0:
		_course = _collision_limited_heading(intent)
	var zip_pose := web_moves.zip_phase()
	if zip_pose >= 0.0:
		var carry := horizontal(velocity).normalized()
		if not carry.is_zero_approx():
			var follow := 1.0 if zip_frame else 1.0 - smoothstep(.74, 1.0, zip_pose)
			var steer_input := maxf(absf(move.x), smoothstep(.06, .40, absf(mouse_turn) / dt))
			var turn := _course.signed_angle_to(carry, Vector3.UP)
			_course = _course.rotated(Vector3.UP, turn * follow * (1.0 - steer_input * .82))
	_weave_command = absf(move.x) > .10 or absf(_aim_rotation) > .18 or _course.dot(intent) < .985
	if jump and grounded and anchor.is_empty() and combat_pursuit.is_valid() and combat_pursuit.call():
		jump = false
	_update_jump(dt, jump, controls.get("jump_held", false), speed)

	# A held line keeps its arc. A new heading can steer it out of the loop plane.
	if not _loop_axis.is_zero_approx() and absf(intent.dot(_loop_axis)) > .30:
		_exit_loop()

	_target_timer -= dt
	# A held city swing can transfer once when it reaches the training deck.
	if held and not zip_frame and not jump and (not _swing_consumed or not anchor.is_empty()) \
			and combat_opening.swing.is_valid() and combat_opening.swing.call():
		clear_flight()
		cancel_charge()
		_air_from_swing = false
		_swing_consumed = true
		_web_input_held = true
		grounded = false
		_coyote = 0.
		phase = "Swing kick"
		return
	var ready_to_catch := held and not zip_frame and not _swing_consumed and anchor.is_empty() and _reattach <= 0.0
	var fresh_cast:bool = ready_to_catch and (not street.browser_city or not _web_input_held or flow.refresh)
	if fresh_cast:flow.refresh=false
	_web_input_held = held
	if anchor.is_empty() and not zip_frame and (_target_timer <= 0.0 or fresh_cast):
		aim_pick = find_anchor(_course, _air_steer)
		_target_timer = .05 if ready_to_catch or not street.browser_city else .10
	if ready_to_catch and not aim_pick.is_empty():
		catch_web(aim_pick, _course)
	if dash_age == INF and not flow.wings.active:
		# Hysteresis keeps the pose stable near the camera threshold.
		var look_dive := pitch > (.25 if descent == Descent.DIVE else .40)
		_plan_descent(dt, (dive or look_dive) and not controls.get("trick", false))
	flow.air_step(dt)
	web_moves.update_duck(dt, not anchor.is_empty(), _floor_distance, velocity)

	if grounded and has_move and not sprint and speed < 1.1 and _move_intent.length_squared() < .02 and facing.dot(intent) < .35:
		_turn_timer = .20
		_turn_state = "turn_left" if facing.cross(intent).y > 0.0 else "turn_right"
	if grounded and not has_move and _move_intent.length_squared() > .02 and speed > 4.6:
		_stop_timer = .24
		_brake_clip = "stop" if hero.left_foot_leads() else "stop_mirror"
	elif has_move:
		_stop_timer = 0.0
	_move_intent = wish

	if nyc_active:actions.previous=position
	if dash_age < .96 or flow.wings.active or web_moves.zipping() or web_moves.pulling() or dazed > 0.:
		combat_opening.guarding_landing = false
	if combat_opening.assisted() and (combat_opening.guarding_landing or combat_opening.line_scale() == .40):
		_combat_steer(dt, wish)
	else:
		_combat_edge = 1.
	var before_impact=velocity
	var was_grounded := grounded
	var vertical_before := velocity.y
	var incoming_heading := horizontal(velocity)
	_met_floor = false
	var slice := dt * .5
	if _dash_contact:
		_dash_contact = (dash_age < .96 and _dash_clock < DASH_END and not flow.wings.active
			and anchor.is_empty() and _air_flip_time <= 0. and not grounded and not web_moves.zipping())
		dash_tick = Vector2(_dash_clock, _dash_clock+dt)
	for i in 2:
		if i and flow.draft_time > 0. and TrainingRoof.over_deck(global_position): flow.clear_draft()
		var from_age := _dash_clock
		_integrate(slice, wish, sprint)
		if not grounded and _loop_axis.is_zero_approx():
			_brake_for_wall(slice)
			if access.active() or wall_run.active:
				return
			if _surface_rebound:
				break
		if _combat_edge < 1.:
			# Keep tangential speed along a supported lip. Ground control and
			# subsequent casts release this bias immediately.
			var outward := maxf(0.,horizontal(velocity).dot(_combat_out))
			velocity -= _combat_out*outward*(1.-_combat_edge)*(1.-exp(-32.*slice))
		_slide(velocity * slice, from_age if _dash_contact and _dash_clock > from_age else INF)
		if access.active() or wall_run.active:
			return
		if _surface_rebound:
			break
		if not anchor.is_empty():
			_solve_rope(slice)
			if access.active() or wall_run.active:
				return
	if flow.draft_time > 0. and TrainingRoof.over_deck(global_position): flow.clear_draft()
	if not anchor.is_empty():
		if _loop_axis.is_zero_approx() and _aim_turn_time > 0.0:
			_arc_heading = Arc.steer(_arc_heading, _course, Vector3.UP, dt * 3.8)
		_update_swing_arc()
		var radial := global_position + CHEST - Vector3(anchor.point)
		var normal := radial.normalized()
		var taut := Arc.engagement(rope_time) * smoothstep(rope_length - .45, rope_length, radial.length())
		var pull := velocity.slide(normal).length_squared() / maxf(rope_length, 3.0)
		pull = maxf(0.0, pull - Arc.SWING_GRAVITY * normal.y)
		_line_load = lerpf(_line_load, taut * smoothstep(13.0, 77.0, pull), 1.0 - exp(-14.0 * dt))
	else:
		_line_load = move_toward(_line_load, 0.0, dt * 9.0)
		_steer_signal = move_toward(_steer_signal, 0.0, dt * 6.0)

	var attached := not anchor.is_empty()
	if attached or _met_floor or _surface_rebound: dash_age = INF
	grounded = not attached and not web_moves.zipping() and (_met_floor or (velocity.y <= 0.0 and _measure_floor() < GROUNDED_CLEARANCE))
	if nyc_active:
		if actions.touchdown(before_impact,dt,controls):
			if flow.wings.active:flow.wings.reset()
			return
		actions.floor_events(before_impact,dt,was_grounded)
		if actions.skim and flow.wings.active:flow.wings.reset()
	if grounded:
		dash_age = INF
		_set_vehicle_support()
	elif is_instance_valid(_ride):
		_leave_vehicle(true)
	if _met_floor and attached and vertical_before > -7.0 and horizontal(velocity).length() > 7.5:
		if _skim_time <= 0.0:
			skim_count += 1
		_skim_time = .15
		velocity.y = maxf(velocity.y, 1.25)
	if grounded:
		_coyote = .11
		wall_run.finish_flight()
		_air_jump_available = true
		_air_flip_time = 0.0
		web_moves.settled()
		var landed_from_descent := descent != Descent.FREE
		clear_flight()
		if not was_grounded and _airtime > .13:
			land(maxf(0.0, -vertical_before), landed_from_descent)
		_air_from_swing = false
		_airtime = 0.0
	else:
		_airtime += dt
		_landing = 0.0
	_update_weave(incoming_heading, dt)

	_ground_acceleration = lerpf(_ground_acceleration, (horizontal(velocity).length() - speed) / dt,
		1.0 - exp(-12.0 * dt))
	_update_pose(wish, sprint)
	# Resolve the cast, release and landing first, including a K tap on the release tick.
	if controls.get("trick",false) and not grounded and (sling.releasing() or _takeoff_time>0.):
		pending_flair=.6
	if flair.move >= 0 and not _can_air_trick():
		flair.stop()
	elif (pending_flair>0. or controls.get("trick", false)) and _can_air_trick():
		pending_flair=0.
		flair.press(hero, velocity.length(), street.web_packs)
	peak = maxf(peak, velocity.length())
	if position.y < FALL_RESET or (not attached and not is_instance_valid(_ride)
			and not street.contains_play_position(position)):
		respawn(false)
		_swing_consumed = held

func _try_corner_tether(side: float, speed: float) -> void:
	var heading := horizontal(velocity).normalized()
	var across := heading.cross(Vector3.UP)
	if absf(side) < .1:
		side = look.dot(across)
	if absf(side) < .12:
		return
	var pick := web_moves.corner_pick(heading, side, speed)
	if pick.is_empty():
		return
	_release_for_contact()
	catch_web(pick, heading)
	web_moves.start_corner(speed)
	hero.play_motion(web_moves.clip, web_moves.rate, true)

func cancel_charge() -> void:
	_jump_charge = -1.
	_jump_buffer = 0.

func _update_jump(dt: float, pressed: bool, held: bool, speed: float) -> void:
	if not anchor.is_empty():
		_jump_charge = -1.0
		if pressed:
			detach(true)
		return
	var on_ground := grounded or _coyote > 0.0
	if pressed:
		if on_ground and held:
			_jump_charge = 0.0
		else:
			_jump_buffer = .12
	var charge := 0.0
	if _jump_charge >= 0.0:
		_jump_charge = minf(MAX_CHARGE_TIME, _jump_charge + dt)
		if not on_ground or ui_pointer:
			# Walking off the edge must not spend the separate midair jump.
			cancel_charge()
			return
		if held:
			return
		charge = ChargeJump.power(_jump_charge)
		_jump_charge = -1.0
		_jump_buffer = .12
	if _jump_buffer <= 0.0:
		return
	if on_ground:
		_jump_buffer = 0.0
		_coyote = 0.0
		_last_jump_charge = charge
		var running := smoothstep(3.0, 8.0, speed)
		_takeoff_clip = hero.pick_motion("takeoff", ["jump", "jump_tuck", "run_jump", "rise_tuck"], {
			"jump": .65 - running * 2.4,
			"jump_tuck": charge * .9 - running * 2.4,
			"run_jump": running * 1.1 - (1.0 - running) * 2.1,
			"rise_tuck": running * .85 + charge * .4 - (1.0 - running) * 2.1,
		})
		var jump_course := (_move_intent.normalized() if _move_intent.length_squared() > .03 else look)
		var ahead := global_position + jump_course * lerpf(.85, 1.8, running)
		var next_floor := street.hit(ahead + Vector3.UP * .16, ahead - Vector3.UP * 2.4)
		var ledge_jump:bool=next_floor.is_empty() or next_floor.normal.y < .56
		jump_style.start(velocity,_contact_wish,look,ledge_jump,charge)
		if ledge_jump:
			_takeoff_clip = hero.pick_motion("ledge_leap", ["run_jump", "vault_speed", "vault_knee"], {
				"run_jump": running * 1.6, "vault_speed": running * .80 + charge,
				"vault_knee": (1.0 - running) * 1.65,
			}, false)
		_takeoff_time = lerpf(.25, .39, charge)
		_rise_clip = hero.pick_motion("jump_rise", RISE_POSES, {
			"rise_open": charge * 1.3, "rise_reach": running * 1.1,
			"rise_tuck": .55, "rise_bound": charge * (1.0 - running) * 1.46,
		})
		grounded = false
		combat_departed.emit("jump")
		velocity = charge_jump.launch(charge, Hero.CHARACTERS[hero.index], horizontal(velocity), _contact_wish, look, combat_opening.assisted())
		if charge > .4:
			_takeoff_clip = "run_jump" if running > .45 else "jump_tuck"
			_takeoff_time = .32
			_rise_clip = "rise_tuck" if charge_jump.acrobatic else "rise_reach"
			burst = maxf(burst, charge * .54)
		_leave_vehicle(true)
	elif _air_jump_available:
		charge_jump.stop()
		_jump_buffer = 0.0
		_air_jump_available = false
		_release_tricks.clear()
		_fall_tricks_pending = false
		_weave_until = 0.0
		_animated_weave_side = _weave_side
		var turn := absf(_air_steer)
		if speed > 16.0 and _weave_side != 0:
			var directions := _directional_air_weights(_weave_side, speed)
			_air_flip = hero.pick_motion("double_jump", directions.keys(), directions)
		else:
			_air_flip = hero.pick_motion("double_jump", Hero.AIR_FLIPS, {
				"air_flip_tuck": (1.0 - smoothstep(4.0, 20.0, speed)) * .76,
				"standing_backflip": .59 + (1.0 - smoothstep(4.0, 20.0, speed)) * .88,
				"air_flip_open": smoothstep(4.0, 14.0, absf(velocity.y)) * .85 + _last_jump_charge * .55,
				"air_flip_twist": turn * 1.75 + smoothstep(16.0, 37.0, speed) * .48,
			})
		velocity.y = maxf(13.2 + smoothstep(8.0, 42.0, speed) * 3.0,
			velocity.y + lerpf(5.2, 7.3, _last_jump_charge))
		_air_flip_duration = trick_duration(_air_flip, velocity, _floor_distance)
		_air_flip_time = _air_flip_duration
		_sling_trick = false
		_push.y = maxf(0.0, _push.y)
		_release_rise_time = _release_age + velocity.y / G

func _decrement(dt: float) -> void:
	pending_flair=0. if grounded or not anchor.is_empty() or _air_flip_time>0. else maxf(0.,pending_flair-dt)
	jump_style.age+=dt
	_reattach = maxf(0.0, _reattach - dt)
	_jump_buffer = maxf(0.0, _jump_buffer - dt)
	_coyote = maxf(0.0, _coyote - dt)
	_takeoff_time = maxf(0.0, _takeoff_time - dt)
	_air_flip_time = maxf(0.0, _air_flip_time - dt)
	_landing = maxf(0.0, _landing - dt)
	_turn_timer = maxf(0.0, _turn_timer - dt)
	_stop_timer = maxf(0.0, _stop_timer - dt)
	_skim_time = maxf(0.0, _skim_time - dt)
	impact = move_toward(impact, 0.0, dt * 3.0)
	burst = move_toward(burst, 0.0, dt * 2.6)

func _integrate(dt: float, wish: Vector3, sprint: bool) -> void:
	if grounded or not anchor.is_empty() or dash_age < .96 or flow.wings.active: combat_float = 0.
	if nyc_active and actions.skim and anchor.is_empty() and velocity.y<=1.:
		actions.steer_water(dt,wish,sprint)
		return
	var plane := horizontal(velocity)
	if grounded and anchor.is_empty():
		var have_input := wish.length_squared() > .001
		var rolling := _landing > 0.0 and _landing_clip in Hero.ROLL_LANDINGS
		var braking := .55 if rolling else 1.0
		if have_input:
			var heading := wish.normalized()
			var along := plane.dot(heading)
			var lateral := plane - heading * along
			var pace := (SPRINT_SPEED if sprint else WALK_SPEED) * wish.length()
			var acceleration := (42.0 if sprint else 30.0) if along < pace else 39.0 * braking
			plane = heading * move_toward(along, pace, acceleration * dt)
			plane += lateral.move_toward(Vector3.ZERO, (43.0 if sprint else 45.0) * dt)
		else:
			plane = plane.move_toward(Vector3.ZERO, (40.0 if _stop_timer > 0.0 else 35.0) * braking * dt)
		velocity = plane + Vector3.DOWN * 1.9
		return

	if _air_from_swing or not _push.is_zero_approx():
		var before := Arc.ease_push(_release_age)
		_release_age += dt
		velocity += _push * (Arc.ease_push(_release_age) - before)
		if _release_age >= Arc.PUSH_TIME:
			_push = Vector3.ZERO
	if not anchor.is_empty():
		rope_time += dt
		_swing_forces(dt, wish, sprint)
	else:
		_integrate_flight(dt, wish)
	combat_float = maxf(0.,combat_float-dt)
	flow.apply_draft()
	velocity = velocity.limit_length(flow.wings.FLIGHT_LIMIT if flow.wings.active else Arc.MAX_SPEED)

# Cumulative thrust so the impulse stays the same at different tick rates.
static func _throttle(t: float) -> float:
	return .76*smoothstep(DASH_START,.36,t)+.24*smoothstep(.29,DASH_END,t)

func _drive_dash(dt: float) -> void:
	var impulse := _throttle(_dash_clock+dt)-_throttle(_dash_clock)
	_dash_clock += dt
	var plane := horizontal(velocity)
	var pace := plane.length()
	var heading := plane/pace if pace > .5 else look
	var turn := 0. if vault=="wall" else heading.signed_angle_to(_course,Vector3.UP)
	var steering := clampf(40./maxf(pace,16.),.54,1.5)
	var steer := clampf(turn,-1.35,1.35)
	dash_bank = lerpf(dash_bank,steer,1.-exp(-8.*dt))
	# Vector the exhaust into the turn, without erasing lateral momentum.
	var aim := heading.rotated(Vector3.UP,steer*.72)
	var thrust := _dash_thrust*impulse
	plane = plane.rotated(Vector3.UP,steer*steering*dt) + aim*thrust
	var elevation := clampf(-pitch+.12,-.47,.54) if vault == "forward" else 0.
	var gravity := G*(1.-.56*smoothstep(.10,.32,dash_age)*(1.-smoothstep(.55,.93,dash_age)))
	velocity = plane + Vector3.UP*(velocity.y + _dash_lift*impulse + thrust*elevation - gravity*dt)

func _integrate_flight(dt: float, wish: Vector3) -> void:
	if flow.wings.active:
		if dash_age<.32 and _dash_clock<.32:
			var thrust:=_throttle(minf(.32,_dash_clock+dt))-_throttle(_dash_clock)
			_dash_clock+=dt
			var along:=horizontal(velocity).normalized()
			velocity+=thrust*(along*_dash_thrust+Vector3.UP*_dash_lift)
		flow.wings.fly(self,dt)
		return
	if dash_age < .96:
		_drive_dash(dt)
		return
	var weight := 0.0
	if _air_from_swing:
		weight = Arc.hang_weight(velocity, _release_age, _release_rise_time, _low_release)
	air_float = lerpf(air_float, weight, 1.0 - exp(-10.0 * dt))
	if web_moves.zipping():
		velocity.y -= G * .18 * dt
	elif velocity.y < 0.0 and _tuck + _spread > .001:
		velocity = Arc.descent_velocity(velocity, look, _tuck, _spread, dt)
	else:
		var eased := minf(dt,combat_float)
		velocity.y -= G*(lerpf(1.0,.35,air_float)*(dt-eased) + .45*eased)
	var vertical_after_gravity := velocity.y
	# A blow carries him the way it was going, wherever the camera points.
	if dazed > 0. or limp: return
	if wall_run.flight > 0.0 and absf(_air_steer) < .55 and absf(_aim_rotation) < 1.6:
		return
	var plane := horizontal(velocity)
	var control := smoothstep(0.0, .12, _release_age) if _air_from_swing else 1.0
	if wish.length_squared() > .02 or _aim_turn_time > 0.0:
		control = maxf(control, .78)
	if wish.length_squared() > .02 and plane.length_squared() < 16.0:
		plane = plane.move_toward(_course * 5.0, 17.0 * dt)
	velocity = Arc.steer(plane, _course, Vector3.UP, _steering_rate(plane.length()) * control * dt)
	velocity.y = vertical_after_gravity

func _steering_rate(pace: float) -> float:
	var side_input := absf(_air_steer)
	var keyboard_weight := 1.0 - smoothstep(.15, 1.9, absf(_aim_rotation))
	var keyboard := side_input * keyboard_weight
	var taper := lerpf(.27, .46, smoothstep(12.0, 62.0, pace))
	var high_speed := smoothstep(30.0, 72.0, pace)
	var response := 1.0
	if side_input > .001:
		var buildup := lerpf(.41, 1.0, smoothstep(.10, .72, side_input))
		response = lerpf(1.0, buildup, lerpf(.88, 1.0, high_speed) * keyboard_weight)
	return Arc.turn_rate(pace) * lerpf(1.0, .78, high_speed) * (1.0 - taper * keyboard) * response

func _update_weave(incoming: Vector3, dt: float) -> void:
	var response := 0.0
	var travel := horizontal(velocity)
	var pace := travel.length()
	if not grounded and _loop_axis.is_zero_approx() and pace > 6.0 and incoming.length_squared() > 25.0:
		var bend := incoming.signed_angle_to(travel, Vector3.UP) / dt
		var aim := travel.signed_angle_to(_course, Vector3.UP)
		# Measure the motion the rider actually took, including an assisted turn around a wall.
		response = clampf(bend / 2.8 * .78 + clampf(aim / .66, -1.0, 1.0) * .22, -1.0, 1.0)
		response *= smoothstep(6.0, 18.0, pace)
	var recentering := anchor.is_empty() and not _weave_command
	if recentering:
		response *= .12
	_weave = lerpf(_weave, response, 1.0 - exp(-(16.0 if recentering else 10.0) * dt))
	if absf(_weave) > .36:
		_weave_side = 1 if _weave > 0.0 else -1
	elif absf(_weave) < .14:
		_weave_side = 0
		_animated_weave_side = 0

func _directional_air_weights(side: int, pace: float) -> Dictionary:
	var suffix := "_mirror" if side < 0 else ""
	var drive := smoothstep(23.0, 64.0, pace)
	var rise := smoothstep(1.0, 20.0, velocity.y)
	return {
		"aerial_evade" + suffix: 1.05 - drive * .55,
		"side_flip" + suffix: .50 + rise * .85 + drive * .31,
		"corkscrew" + suffix: .38 + drive * .80 + rise * .44,
		"hurricane_kick" + suffix: .30 + drive * (1.16 - rise * .31),
	}

func _air_weave_motion(pace: float) -> String:
	if _airtime < _weave_until:
		return _weave_clip
	if (not _weave_command or _weave_side == 0 or _weave_side == _animated_weave_side
			or _airtime < _weave_until + .28 or pace < 22.0 or _manual_descent or _floor_distance < 5.0):
		return ""
	var reserve := Arc.time_to_ground(_floor_distance, velocity.y) - .32
	var weights := _directional_air_weights(_weave_side, pace)
	var choices: Array[String] = []
	var rate := lerpf(1.0, 1.18, Arc.aerial_drive(velocity.length()))
	for key: String in weights:
		var duration: float = Hero.AIR_SEGMENTS[key].z / rate
		if duration <= reserve and _air_path_clear(velocity, duration + .14):
			choices.append(key)
	if choices.is_empty():
		return ""
	_animated_weave_side = _weave_side
	_weave_clip = hero.pick_motion("trick", choices, weights)
	_weave_rate = rate
	_weave_until = _airtime + Hero.AIR_SEGMENTS[_weave_clip].z / rate
	return _weave_clip

func _plan_descent(dt: float, tuck_requested: bool) -> void:
	# Dive is a free-flight request, never an interrupt or a queued action.
	if tuck_requested:
		tuck_requested = (_free_airborne() and flair.move < 0 and _airtime >= _weave_until)
	var falling := anchor.is_empty() and not grounded and wall_run.flight <= 0.0 and not web_moves.zipping() and velocity.y < -3.5 and (
		_air_flip_time <= 0.0 and not _release_combo_active())
	var automatic := (not _crane_freefall and not _air_from_swing and _airtime > .20
		and (horizontal(velocity).length_squared() > 34.0 or pitch > .15))
	var next := Descent.FREE
	if falling and (_descent_active or tuck_requested or automatic):
		_survey_time -= dt
		if _survey_time <= 0.0:
			_descent_height = _survey_drop_height()
			_survey_time = .085
		var clearance := minf(_floor_distance, _descent_height)
		_descent_time = Arc.time_to_ground(clearance, velocity.y)
		if _descent_active or _descent_time > .62:
			_descent_active = true
			if _descent_time < .31:
				next = Descent.RECOVER
			elif tuck_requested and _descent_time > (.42 if descent == Descent.DIVE else .58):
				next = Descent.DIVE
				_manual_descent = true
			elif horizontal(velocity).length_squared() > 16.0:
				next = Descent.GLIDE
	descent = next
	var blend := 1.0 - exp(-11.0 * dt)
	if next == Descent.DIVE:
		if _dive_age == 0. and hero != null:
			hero.begin_dive(velocity,facing)
		_dive_age += dt
	elif _tuck < .02:
		_dive_age = 0.
	_tuck = lerpf(_tuck, float(next == Descent.DIVE), blend)
	var spread := 0.0
	if next == Descent.GLIDE:
		spread = lerpf(.46, 1.0, smoothstep(.34, 1.25, _descent_time))
	elif next == Descent.RECOVER:
		spread = .42
	_spread = lerpf(_spread, spread, blend)

func _survey_drop_height() -> float:
	var origin := global_position + Vector3.UP * .28
	var ahead := origin + horizontal(velocity) * .24
	var hit := street.hit(origin, origin + Vector3.DOWN * 240.0)
	var approach := street.hit(ahead, ahead + Vector3.DOWN * 240.0)
	var no_ground := Vector3(0.0, -INF, 0.0)
	var floor_y := maxf(hit.get("position", no_ground).y, approach.get("position", no_ground).y)
	return maxf(0.0, global_position.y - floor_y)

func combat_support(course: Vector3) -> float:
	if not is_finite(_combat_floor): return INF
	var landing := Arc.time_to_ground(maxf(0.,global_position.y-_combat_floor),velocity.y)
	var start := global_position + horizontal(velocity)*clampf(landing,.10,.32)
	start.y = _combat_floor
	var supported := 0.
	for gap in [1.,2.,4.]:
		var point: Vector3 = start + course*gap
		var floor_hit := street.hit(point + Vector3.UP*.65,point - Vector3.UP*.85)
		if floor_hit.is_empty() or floor_hit.normal.y < .7: return supported
		supported = gap
	return INF

func _combat_steer(dt: float, wish: Vector3) -> void:
	_combat_edge = 1.
	var course := horizontal(velocity).normalized()
	if course.is_zero_approx(): course = horizontal(_course).normalized()
	if course.is_zero_approx(): return
	var support := combat_support(course)
	var projected := global_position + wish*4.
	var beyond := not TrainingRoof.over_deck(Vector3(projected.x,_combat_floor,projected.z))
	combat_opening.steer_exit(dt, support < 4. and beyond and wish.dot(course) > .45)
	if support >= 4. or not combat_opening.guarding_landing: return
	_combat_out = course
	# Estimate the lip normal from the two diagonal probes. When both
	# sides end together, the current heading already points straight out.
	for sign_value in [-1.,1.]:
		var diagonal := course.rotated(Vector3.UP,sign_value*PI*.25)
		if combat_support(diagonal) > support:
			_combat_out = course.rotated(Vector3.UP,-sign_value*PI*.25)
			break
	_combat_edge = combat_opening.edge_factor(support,true)

func _swing_forces(dt: float, wish: Vector3, sprint: bool) -> void:
	var radial := global_position + CHEST - Vector3(anchor.point)
	var normal := radial.normalized()
	var grip := Arc.engagement(rope_time)
	var taut := grip * smoothstep(rope_length - .45, rope_length, radial.length())
	var travel := velocity.slide(normal)
	if (not _loop_completed and _loop_axis.is_zero_approx() and taut > .85
			and rope_time >= maxf(.45, _loop_check_at)
			and normal.y > -.57 and normal.y < -.04 and travel.y > 8.5
			and horizontal(travel).normalized().dot(_requested_course) > .91):
		_try_vertical_loop(radial, travel)
	if _loop_axis.is_zero_approx():
		velocity.y -= lerpf(G, Arc.SWING_GRAVITY, taut) * dt
		var tangent := velocity.slide(normal)
		var course_change := smoothstep(.12, .87, 1.0 - _incoming_turn.dot(_course)) if _aim_turn_time > 0.0 else 0.0
		var carve := course_change * smoothstep(5.0, 24.0, tangent.length())
		var heading := Arc.line_heading(_course, normal, tangent, carve)
		var target := _course.lerp(heading, taut).normalized()
		var propulsion := combat_opening.line_scale()*_combat_edge
		if not _loop_completed:
			var drive := target * Arc.pump(tangent.length(), normal.y, target.dot(tangent.normalized()),
				sprint, wish.length()) * grip * dt
			# Carry is scaled at release. Accumulate its input only once at full strength.
			_swing_work += maxf(0.0, tangent.dot(drive)) * taut
			velocity += drive * propulsion
		# Compress once through the bottom of a loaded arc, converting
		# a small length of reeled silk into tangential speed.
		if not _pump_spent and sprint and taut>.45 and absf(swing_angle)<.31 and tangent.length()>18. and _floor_distance>3. and rope_length>8.:
			_pump_spent=true
			_pump=.33
		if _pump>0.:
			var reel:=minf(dt,_pump)*sin(PI*_pump/.33)*minf(5.,rope_length*.18)
			var gain:=minf(16.*dt,tangent.length()*reel/rope_length)
			velocity+=tangent.normalized()*gain*propulsion
			rope_length-=reel
			_pump=maxf(0.,_pump-dt)
		var plane := horizontal(velocity)
		var error := plane.normalized().signed_angle_to(_course, Vector3.UP) if plane.length_squared() > 1.0 else 0.0
		_steer_signal = lerpf(_steer_signal, clampf(error / .75, -1.0, 1.0), 1.0 - exp(-15.0 * dt))
		var carve_gain := lerpf(1.38, 1.12, smoothstep(28.0, 70.0, plane.length()))
		var turn := _steering_rate(plane.length()) * lerpf(1.0, carve_gain, carve * (1.0 - .70 * absf(_air_steer))) * dt
		if web_moves.corner_time > 0.0:
			turn *= 1.42
		var across := Arc.steer(plane, _course, Vector3.UP, turn) - plane
		tangent = velocity.slide(normal)
		var along := Arc.steer(tangent, heading, normal, turn) - tangent
		velocity += across.lerp(along, taut)
	else:
		_loop_blend = move_toward(_loop_blend, 1.0, dt * 5.0)
		var orbit_normal := radial.slide(_loop_axis).normalized()
		var tangent := _loop_axis.cross(orbit_normal)
		var speed := travel.dot(tangent)
		velocity += Arc.loop_acceleration(orbit_normal, tangent, _loop_radius, speed) * dt
		_steer_signal = move_toward(_steer_signal, 0.0, dt * 5.0)
	var max_descent := sqrt(2.0 * Arc.SWING_GRAVITY * maxf(0.0, _floor_distance - .25))
	var braking := maxf(0.0, -velocity.y - max_descent)
	velocity.y += braking * (1.0 - exp(-12.0 * dt))

func _try_vertical_loop(radial: Vector3, travel: Vector3) -> void:
	_loop_check_at = rope_time + .15
	var heading := horizontal(travel).normalized()
	var axis := heading.cross(Vector3.UP).normalized()
	var projected := radial.slide(axis)
	if axis.is_zero_approx() or projected.length_squared() < 4.0:
		return
	if axis.cross(projected).dot(travel) < 0.0:
		axis = -axis
	var side := radial.dot(axis)
	var radius := sqrt(maxf(0.0, rope_length * rope_length - side * side))
	if radius < 2.25:
		return
	# The plane runs through the rider. A side-mounted web stays fixed on the building.
	var center := Vector3(anchor.point) + axis * side - CHEST
	var start := projected.normalized() * radius
	var origin := global_transform
	for sample in range(1, 21):
		var target := center + start.rotated(axis, TAU * sample / 20.0)
		var delta := target - origin.origin
		if not delta.is_zero_approx() and _sweep_room(origin, delta) < .985:
			return
		origin.origin = target
	_loop_axis = axis
	_loop_sweep = 0.0
	_loop_radial = projected.normalized()
	_arc_heading = heading
	_loop_offset = side
	_loop_radius = radius

func _collision_limited_heading(intent: Vector3) -> Vector3:
	var plane := horizontal(velocity)
	var pace := plane.length()
	if pace < 5.0:
		return intent
	var incoming := plane / pace
	var turn := incoming.signed_angle_to(intent, Vector3.UP)
	var horizon := clampf(22.0 / pace, .42, .65)
	var limit := Arc.turn_rate(pace) * horizon
	var distance := pace * horizon
	var climb := clampf(velocity.y * horizon, -minf(3.5, maxf(0.0, _floor_distance - .28)), 4.5)
	var origin := global_transform.translated(Vector3.UP * .26)
	var forecast := intent.rotated(Vector3.UP, _aim_rotation * .34)
	var height := Vector3.UP * clampf(velocity.y * .15, -.4, 1.0)
	var eye := origin.origin + CHEST + height
	var path := forecast * clampf(distance * 1.35, 17.0, 31.0)
	var wall := street.hit(eye, eye + path)
	if wall.is_empty():
		eye -= Vector3.UP * 1.15
		wall = street.hit(eye, eye + path)
	if not wall.is_empty() and absf(wall.normal.y) < .43:
		var normal := horizontal(wall.normal).normalized()
		var remembered := _incoming_turn.slide(normal)
		var along := incoming.slide(normal)
		if forecast.dot(normal) < -.39 and absf(_incoming_turn.dot(normal)) < .64 and remembered.length_squared() > .35:
			if along.dot(remembered) >= -.14:
				var gap := eye.distance_to(wall.position)
				var offset := lerpf(.42, .035, smoothstep(1.5, 12.0, gap))
				var tangent := (remembered.normalized() + normal * offset).normalized()
				var room := _sweep_room(origin, tangent * minf(distance, 9.0))
				if room > .83:
					var weight := maxf(smoothstep(.24, .84, -intent.dot(normal)), .80 * smoothstep(.43, .88, -forecast.dot(normal)))
					_aim_turn_time = maxf(_aim_turn_time, .30)
					return intent.slerp(tangent, weight)
	if absf(turn) < .11:
		return intent
	if _steer_clearance(origin, incoming, turn, limit, distance, climb) > .99:
		return intent
	# When a wall cuts through the requested turn, carry along it in the direction
	# the player is already moving. Apply the rest of their turn as space opens up.
	var best := intent
	var room := 0.0
	for fraction: float in [.8, .6, .4, .2, 0.0, -.18, -.32]:
		var attempt := turn * fraction
		var candidate := _steer_clearance(origin, incoming, attempt, limit, distance, climb)
		if candidate > room + .025:
			room = candidate
			best = incoming.rotated(Vector3.UP, attempt)
		if candidate > .99:
			break
	return best

func _steer_clearance(origin: Transform3D, incoming: Vector3, turn: float, limit: float,
		distance: float, climb: float) -> float:
	var first_turn := clampf(turn, -limit * .5, limit * .5)
	var total_turn := clampf(turn, -limit, limit)
	var height := Vector3.UP * (climb * .5)
	var first := incoming.rotated(Vector3.UP, first_turn * .5) * (distance * .5) + height
	var clear := _sweep_room(origin, first)
	if clear < .99:
		return clear * .5
	var second := incoming.rotated(Vector3.UP, (first_turn + total_turn) * .5) * (distance * .5) + height
	return .5 + _sweep_room(origin.translated(first), second) * .5

func _sweep_room(origin: Transform3D, motion: Vector3) -> float:
	if not test_move(origin, motion, _clearance_contact, .075):
		return 1.0
	return clampf(_clearance_contact.get_travel().dot(motion) / motion.length_squared(), 0.0, 1.0)

func _brake_for_wall(dt: float) -> void:
	var plane := horizontal(velocity)
	var speed := plane.length()
	if speed < 7.0 or limp:
		return
	var horizon := .19 if _aim_turn_time > 0.0 or absf(_air_steer) > .08 else .24
	var origin := global_transform.translated(Vector3.UP * .16)
	var movement := plane * horizon
	movement.y = clampf(velocity.y * horizon, -maxf(0.0, _floor_distance - .35), 3.0)
	var room := _sweep_room(origin, movement)
	if room >= .99:
		return
	var surface := _clearance_contact.get_normal()
	var attached := not anchor.is_empty()
	var intentional := attached or _air_from_swing or web_moves.zip_phase() >= .0 or _contact_wish.dot(plane.normalized()) > .18
	if intentional and surface.y < .56 and room * movement.length() < .62 and _spring_from_balcony(
			_clearance_contact.get_collider(), _clearance_contact.get_position()):
		return
	if absf(surface.y) > .43:
		return
	if _clearance_contact.get_collider().get_meta("rideable_vehicle", false):
		return
	var normal := horizontal(surface).normalized()
	var into := maxf(0.0, -velocity.dot(normal))
	var distance := room * -movement.dot(normal)
	wall_run.mark_approach(_clearance_contact.get_collider(), _clearance_contact.get_position(), surface, _contact_wish)
	if distance < .62 and (attached or _contact_wish.dot(-normal) > .18):
		var collider := _clearance_contact.get_collider()
		if (access.try_balcony(collider, _clearance_contact.get_position(), velocity)
				or access.try_ladder(plane.normalized(), speed, true)
				or access.try_ledge(collider, _clearance_contact.get_position(), normal, velocity, attached)):
			_begin_access()
			return
	if attached and wall_run.try_swing_contact(_clearance_contact.get_collider(), surface, distance):
		return
	if distance < (.58 if _contact_wish.dot(-normal) > .28 else .38) and wall_run.try_enter(_clearance_contact.get_collider(), _clearance_contact.get_position(),
			surface, _contact_wish, attached or _air_from_swing):
		return
	var gap := maxf(0.0, distance - .24)
	var allowed := sqrt(2.0 * 135.0 * gap)
	velocity += normal * (maxf(0.0, into - allowed) * (1.0 - exp(-30.0 * dt)))

func _free_airborne() -> bool:
	if nyc_active and (pole.active or facade.active or actions.goal or actions.skim):return false
	return (not grounded and anchor.is_empty() and not preview_mode
		and not wall_run.active and wall_run.flight <= 0.0
		and not access.active() and access.exit_pose_time <= 0.0
		and not grind.active and not thread_gap.active
		and not sling.active and not sling.releasing()
		and not web_moves.pulling() and not web_moves.zipping() and web_moves.pose_time <= 0.0
		and _air_flip_time <= 0.0 and _takeoff_time <= 0.0
		and not (charge_jump.vertical and charge_jump.age < charge_jump.turn_end))

func _can_air_trick() -> bool:
	# Release flips and air weaves can replace the idle clip during free flight.
	# Check traversal state so a cosmetic clip never locks out a manual trick.
	return (_free_airborne()
		and descent != Descent.RECOVER and descent != Descent.DIVE
		and hero.current != "brace" and hero.current != "roll_brace")

func clear_flight(preserve_launch := false) -> void:
	if flair.move >= 0:
		flair.stop()
	charge_jump.stop()
	if not preserve_launch:
		_push = Vector3.ZERO
	air_float = 0.0
	_release_tricks.clear()
	_weave_clip = ""
	_weave_until = 0.0
	_animated_weave_side = 0
	_fall_tricks_pending = false
	descent = Descent.FREE
	_descent_active = false
	_manual_descent = false
	_air_from_rail = false
	_descent_time = INF
	_descent_height = INF
	_survey_time = 0.0
	_spread = 0.0
	_tuck = 0.0
	_dive_age = 0.0

func _slide(motion: Vector3, dash_from := INF) -> void:
	if motion.length_squared() < 0.00000001:
		return
	for iteration in 3:
		var start := global_position if dash_from < INF else Vector3.ZERO
		var contact := move_and_collide(motion, false, SWEEP_MARGIN)
		if dash_from < INF:
			var segment := DashContact.clip(start, global_position, motion, contact, dash_from, _dash_clock)
			if not segment.is_empty(): _dash_segments.append(segment)
			if contact: _dash_contact = false
			dash_from = INF
		if contact == null:
			return
		var normal := contact.get_normal()
		var attached := not anchor.is_empty()
		if nyc_active and grounded and not attached and velocity.y<=0. and _jump_charge<0. and _step_over_lip(contact):
			return
		var intended := horizontal(velocity)
		var intentional := attached or _air_from_swing or web_moves.zip_phase() >= .0 or _contact_wish.dot(intended.normalized()) > .18
		if not grounded and intentional and normal.y < .56 and _spring_from_balcony(contact.get_collider(), contact.get_position()):
			return
		if normal.y >= .56 and velocity.y <= 0.0:
			if velocity.y < -4.25 and access.cooldown <= 0.0 and city_canopy_contact(contact):
				_bounce_from_canopy(normal)
				return
			_met_floor = true
		elif not _surface_rebound and absf(normal.y) < .42 and not contact.get_collider().get_meta("rideable_vehicle", false):
			if not limp and (attached or _contact_wish.dot(-normal) > .18):
				var collider := contact.get_collider()
				var point := contact.get_position()
				if grounded and _jump_charge < 0.0:
					if access.try_vault(_contact_wish.normalized(), intended.length(), false, {
							"collider": collider, "position": point, "normal": normal}):
						_begin_access()
						return
				elif (access.try_balcony(collider, point, velocity)
						or access.try_ladder(intended.normalized(), intended.length(), true)
						or access.try_ledge(collider, point, normal, velocity, attached)):
					_begin_access()
					return
			if attached and wall_run.try_swing_contact(contact.get_collider(), normal, 0.0):
				motion = contact.get_remainder().slide(normal)
				continue
			if not limp and wall_run.try_enter(contact.get_collider(), contact.get_position(), normal, _contact_wish, attached or _air_from_swing):
				return
		if velocity.dot(normal) < 0.0:
			velocity = velocity.slide(normal)
		motion = contact.get_remainder().slide(normal)
		if motion.length_squared() < .000001:
			return

func _release_for_contact() -> void:
	_dash_contact = false
	if not anchor.is_empty():
		if not _loop_axis.is_zero_approx():
			_exit_loop()
		hero.begin_release(_line_load, 0.0, _steer_signal)
		web.release_end()
		web.retract(.14)
		_retiring_left = hero.web_left
		var previous := web
		web = retiring_web
		retiring_web = previous
		web.clear_visual()
		combat_opening.detach()
		anchor = {}
		_cast_pending = false
	clear_flight()
	_air_from_swing = false
	_line_load = 0.0
	_landing = 0.0
	_air_flip_time = 0.0
	_takeoff_time = 0.0
	_jump_charge = -1.0
	_jump_buffer = 0.0
	_coyote = 0.0
	_met_floor = false

func _begin_access() -> void:
	wall_run.finish_flight()
	_release_for_contact()
	grounded = false
	_airtime = 0.0
	_air_jump_available = true
	facing = access.facing
	_pose_access()

func _begin_wall_run(travel: Vector3) -> void:
	_release_for_contact()
	web_moves.caught_swing()
	grounded = false
	_airtime = 0.0
	_air_jump_available = true
	_floor_pose_offset = 0.0
	_pose_wall_offset = Vector3.ZERO
	velocity = travel
	phase = "Wall run"

func _leave_wall_run(launch: Vector3, jump: bool) -> void:
	velocity = launch.limit_length(Arc.MAX_SPEED)
	grounded = false
	_airtime = 0.0
	_reattach = .11 if jump else .0
	if jump:
		phase = "Wall transfer" if wall_run.transfer else "Wall jump"
	else:
		_update_pose(Vector3.ZERO, false)

func _pose_access() -> void:
	match access.mode:
		Access.Mode.VAULT, Access.Mode.EXIT: phase = "Vault"
		Access.Mode.CATCH: phase = "Ledge catch"
		Access.Mode.HANG: phase = "Hanging"
		Access.Mode.MANTLE: phase = "Climbing"
		Access.Mode.LADDER: phase = "Ladder climb"
	hero.play_motion(access.clip)

func city_canopy_contact(contact: KinematicCollision3D) -> bool:
	if nyc_active and contact.get_collider().has_meta("facade_tile"):
		var hit={"collider":contact.get_collider(),"shape":contact.get_collider_shape()}
		var label=street.skyline.facade_hit(hit).get("model","")
		if "awning" in label or "canopy" in label:
			actions.rebound_lock=.65
			return true
	return street.canopy_top_at(contact.get_collider(), contact.get_position())

func _spring_from_balcony(body: Object, contact: Vector3) -> bool:
	var outward := access.balcony_impact_normal(body, contact, global_position, velocity)
	if outward.is_zero_approx():
		return false
	var push := clampf(-velocity.dot(outward) * .36, 6.0, 16.0)
	var lift := lerpf(10.5, 17.5, smoothstep(6.0, 36.0, velocity.length()))
	var tangent := horizontal(velocity).slide(outward)
	_release_for_contact()
	web_moves.caught_swing()
	velocity = (tangent + outward * push + Vector3.UP * lift).limit_length(Arc.MAX_SPEED)
	access.exit_clip = "ledge_push"
	access.exit_caption = "Balcony spring"
	access.exit_pose_time = .32
	access.cooldown = .38
	_reattach = .12
	grounded = false
	_airtime = 0.0
	_surface_rebound = true
	return true

func _bounce_from_canopy(normal: Vector3) -> void:
	var speed := horizontal(velocity).length()
	var impact_speed := -velocity.y
	_release_for_contact()
	var recoil := lerpf(7.2, 17.0, smoothstep(4.2, 26.0, impact_speed))
	velocity = horizontal(velocity).limit_length(40.0) * .91 + Vector3.UP * recoil
	velocity += horizontal(normal) * minf(recoil * .20, 2.0)
	access.exit_clip = hero.pick_motion("canopy", ["vault_knee", "rise_tuck", "rise_open"], {
		"vault_knee": .66 + smoothstep(5.0, 21.0, speed), "rise_tuck": recoil * .06,
		"rise_open": .9 - smoothstep(5.0, 21.0, speed) * .56,
	}, false)
	access.exit_caption = "Canopy bounce"
	access.exit_pose_time = .26
	access.cooldown = .48
	_reattach = .17
	grounded = false
	_airtime = 0.0
	_surface_rebound = true

func _solve_rope(dt: float) -> void:
	var pivot: Vector3 = anchor.point
	var radial := global_position + CHEST - pivot
	if not _loop_axis.is_zero_approx():
		_solve_loop(radial, pivot)
		return
	var distance := radial.length()
	if distance < 0.02:
		return
	var grip := Arc.engagement(rope_time)
	if rope_time < .50 and distance < rope_length - .10:
		var inward := maxf(0.0, -velocity.dot(radial / distance))
		var reel_speed := minf(42.0, maxf(11.0, inward + 8.0))
		rope_length = move_toward(rope_length, maxf(2.8, distance + .10), reel_speed * grip * dt)
	if _floor_distance < 6.8 and velocity.y < 2.8:
		var floor_at := global_position.y - _floor_distance
		# Pay out silk through a fast low pass. Keep the capsule above the road.
		var clearance:=lerpf(1.28,.24,smoothstep(9.,19.,horizontal(velocity).length())*smoothstep(14.,19.,rope_length))
		var vertical := maxf(1.0, pivot.y - floor_at - CHEST.y - clearance)
		var across := radial.dot(_course.cross(Vector3.UP))
		var clear_length := sqrt(vertical * vertical + across * across)
		if clear_length>rope_length and clearance<.48 and _floor_distance<2.5 and swing_angle<.06 and velocity.y<=0. and _loop_axis.is_zero_approx():
			rope_length=move_toward(rope_length,clear_length,8.*dt*grip)
		if clear_length < rope_length:
			var gain := 1.0 - smoothstep(.6, 6.8, _floor_distance)
			rope_length = move_toward(rope_length, maxf(3.1, clear_length), 17.0 * gain * grip * dt)
	var n := radial / distance
	var allowed_stretch := lerpf(.48, .018, grip)
	if _combat_edge < 1. and n.dot(_combat_out) < 0.:
		# Pay out the outward part of a taut line before positional correction.
		rope_length = lerpf(rope_length,maxf(rope_length,distance-allowed_stretch),1.-_combat_edge)
	if distance > rope_length + allowed_stretch:
		_slide(-n * ((distance - rope_length - allowed_stretch) * grip))
		if anchor.is_empty():
			return
		radial = global_position + CHEST - pivot
		distance = radial.length()
		n = radial.normalized()
	var taut := grip * smoothstep(rope_length - .06, rope_length + .08, distance)
	if taut > .001:
		var redirect := lerpf(.92, .99, smoothstep(22.0, 52.0, velocity.length()))
		var catch_assist := redirect * (1.0 - smoothstep(.23, .58, rope_time))
		velocity = _pivot_velocity + Arc.constrain_velocity(velocity - _pivot_velocity, n, taut, catch_assist)
	# A solid surface can prevent the inward correction. Give the line the room
	# it needs so it stops trying to move the rider through the surface each step.
	if grip >= .95 and distance > rope_length + .52:
		rope_length = distance - allowed_stretch

func _solve_loop(radial: Vector3, pivot: Vector3) -> void:
	var normal := radial.slide(_loop_axis).normalized()
	if normal.is_zero_approx():
		return
	var wanted := normal * _loop_radius + _loop_axis * _loop_offset
	_slide(wanted - radial)
	if anchor.is_empty():
		return
	var actual := global_position + CHEST - pivot
	if actual.distance_squared_to(wanted) > .25:
		_blocked_loop_steps += 1
		if _blocked_loop_steps >= 4:
			_exit_loop()
			return
	else:
		_blocked_loop_steps = 0
	var projected := actual.slide(_loop_axis).normalized()
	var tangent := _loop_axis.cross(projected)
	velocity = tangent * velocity.dot(tangent)
	_loop_sweep += _loop_radial.signed_angle_to(projected, _loop_axis)
	_loop_radial = projected
	if _loop_sweep >= TAU:
		_loop_completed = true
		_exit_loop()

func _exit_loop() -> void:
	_loop_axis = Vector3.ZERO
	_loop_blend = 0.0
	_loop_check_at = rope_time + .35
	_blocked_loop_steps = 0

func _arc_angle(radial: Vector3) -> float:
	return atan2(radial.dot(_arc_heading), -radial.y)

func _update_swing_arc() -> void:
	_swing_high_y = maxf(_swing_high_y, global_position.y)
	_swing_drop = maxf(_swing_drop, _swing_high_y - global_position.y)
	swing_angle = _arc_angle(global_position + CHEST - Vector3(anchor.point))
	if swing_angle < -.28:
		_trough_ready = true
	if _trough_ready and _previous_angle < -.075 and swing_angle >= -.075 and velocity.dot(_arc_heading) > 8.0:
		_trough_ready = false
		troughs += 1
		_kick_start = rope_time
		if _wire_arc or flow.can_skim():_swing_kick=""
		else:pick_swing_kick()
		var intensity := smoothstep(9.0, 32.0, velocity.length())
		burst = maxf(burst, .23 + intensity * .59)
	_previous_angle = swing_angle

func swing_beat() -> String:
	if not web_moves.duck_clip().is_empty():
		return "Swing duck"
	if _skim_time > 0.0:
		return "Street skim"
	if not _loop_axis.is_zero_approx() and (absf(swing_angle) > 1.57 or swing_angle < -.23):
		return "Loop"
	if rope_time < .16:
		return "Catch"
	if swing_angle < -.23:
		return "Drop"
	if swing_angle > .28:
		return "Climb" if velocity.y > .75 else "Crest"
	return "Carve"

func _follow_vehicle(dt: float) -> void:
	if not is_instance_valid(_ride) or not grounded or _ride.collision_layer == 0:
		_ride = null
		_ride_speed = Vector3.ZERO
		return
	var motion := _ride.to_global(_ride_foot) - global_position
	# Discard route wraparound and teleports rather than sweeping the player across the city.
	if motion.length_squared() > 4.0 ** 2:
		_leave_vehicle(true)
		grounded = false
		return
	_ride_speed = motion / dt
	if motion.length_squared() > .000001:
		add_collision_exception_with(_ride)
		var blocked := move_and_collide(motion, false, SWEEP_MARGIN)
		remove_collision_exception_with(_ride)
		if blocked:
			_leave_vehicle(false)
			grounded = false

func _set_vehicle_support() -> void:
	var hit := street.hit(global_position + Vector3.UP * .36, global_position - Vector3.UP * .18)
	var deck := hit.get("collider") as AnimatableBody3D
	if is_instance_valid(deck) and deck.get_meta("rideable_vehicle", false) and hit.normal.y >= .56:
		_ride = deck
		_ride_foot = _ride.to_local(global_position)
	elif is_instance_valid(_ride):
		_leave_vehicle(hit.is_empty())
		if hit.is_empty():
			grounded = false

func _leave_vehicle(inherit: bool) -> void:
	if inherit and is_instance_valid(_ride):
		velocity += _ride_speed.limit_length(35.0)
	_ride = null
	_ride_speed = Vector3.ZERO

func _update_moving_anchor(dt: float) -> void:
	_pivot_velocity = Vector3.ZERO
	if not anchor.has("vehicle"):
		return
	var body: AnimatableBody3D = anchor.vehicle.get_ref()
	if not is_instance_valid(body) or body.collision_layer == 0:
		return
	var pin := body.to_global(anchor.local)
	_pivot_velocity = ((pin - Vector3(anchor.point)) / dt).limit_length(38.0)
	anchor.point = pin

func _measure_floor() -> float:
	var descent := maxf(0.0, -velocity.y)
	var stopping_distance := .44 + descent * descent / (2.0 * Arc.SWING_GRAVITY)
	var depth := 9.0 if anchor.is_empty() else maxf(9.0, stopping_distance)
	# Look far enough down to start levelling the shot before impact.
	# Share the ray, preserving the original range for traversal decisions.
	var probe := maxf(depth, descent * .61)
	var floor_hit: Dictionary = street.hit(global_position + Vector3.UP * .3, global_position - Vector3.UP * probe)
	var distance := INF
	if not floor_hit.is_empty() and floor_hit.normal.y >= .56:
		distance = maxf(0., global_position.y - floor_hit.position.y)
	follow_camera.ground_range = distance
	return distance if distance <= depth else INF

func find_anchor(travel: Vector3, side := 0.0) -> Dictionary:
	var start := global_position + CHEST
	var pool: Array[Dictionary] = []
	var direction := travel.normalized()
	var range_limit := MAX_ROPE
	var high_aim := smoothstep(.15, .53, -pitch)
	var low_aim := smoothstep(.08, .47, pitch)
	var aimed_slope := lerpf(.72, .19, low_aim) + high_aim * 1.04
	var aimed_line := (direction + Vector3.UP * aimed_slope).normalized()
	var slopes := [.34, .68, 1.08, 1.64, 2.45]
	if low_aim > .05:
		slopes.append(.21)
	street.append_sockets_near(start, range_limit, pool)
	if street.air_traffic:
		street.air_traffic.append_swing_contacts(street.hit, start, 145., pool, -camera.global_basis.z)
	for angle: float in [-1.32, -.95, -.58, -.30, -.16, .16, .30, .58, .95, 1.32]:
		var heading := direction.rotated(Vector3.UP, angle)
		for slope in slopes:
			var ray := (heading + Vector3.UP * float(slope)).normalized() * range_limit
			var surface: Dictionary = street.hit(start, start + ray)
			if not surface.is_empty() and surface.collider.get_meta("web_surface", false):
				pool.append({"point": surface.position + surface.normal * .11, "label": "Façade", "type": "wall"})
	var score := -1.0
	var best: Dictionary = {}
	var speed := horizontal(velocity).length()
	var ahead := global_position + direction * clampf(speed * .6 + 3.5, 5.5, 19.0)
	var floor_hit := street.hit(ahead + Vector3.UP * .42, ahead - Vector3.UP * 60.0)
	var floor_at: float = floor_hit.get("position", global_position - Vector3.UP * 17.0).y
	var side_axis := look.cross(Vector3.UP)
	var travel_side := direction.cross(Vector3.UP)
	var fast_carry := smoothstep(25.0, 65.0, speed)
	var desired_span := lerpf(13.0, 30.0, smoothstep(4.0, 31.0, speed)) + 15.0 * fast_carry
	var desired_ahead := lerpf(9.0, 24.0, smoothstep(4.0, 36.0, speed)) + 12.0 * fast_carry
	desired_span = lerpf(lerpf(desired_span, 11.0, low_aim), 40.0 + 9.0 * fast_carry, high_aim)
	desired_ahead = lerpf(desired_ahead, 8.0, low_aim)
	var incoming := horizontal(velocity).normalized()
	var turn_intent := smoothstep(.14, .55, 1.0 - direction.dot(incoming)) * smoothstep(7.0, 16.0, speed)
	var queued_turn := smoothstep(.18, .66, 1.0 - direction.dot(_requested_course)) if _aim_turn_time > 0.0 else 0.0
	var clearance_weight := .25
	var minimum_height := lerpf(4.2, 2.65, low_aim) if grounded else .62
	# Some sides of the training deck face only low roof edges. Allow the
	# usual downward-aim clearance there if no higher anchor is visible.
	var deck_launch := grounded and TrainingRoof.over_deck(global_position)
	var low_edge := {}
	var low_score := -INF
	for item in pool:
		var offset: Vector3 = item.point - start
		var distance := offset.length()
		var fallback := offset.y < minimum_height
		if fallback and (not deck_launch or offset.y < 2.65 or (item.type != "wall" and item.label != "Roof edge")):
			continue
		if distance < 2.8 or distance > (145. if item.has("vehicle") else range_limit):
			continue
		var bearing := horizontal(offset).normalized().dot(direction)
		if bearing < .06 and not (item.has("vehicle") and offset.normalized().dot(-camera.global_basis.z) > .97):
			continue
		var preference := 0.065 if item.type == "pole" else 0.0
		var height := clampf(offset.y / distance, 0.0, .95)
		var distance_preference := 1.0 - absf(distance - desired_span) / range_limit
		var ahead_preference := 1.0 - smoothstep(0.0, 28.0, absf(offset.dot(direction) - desired_ahead))
		var side_distance := offset.dot(travel_side)
		var bottom_y := float(item.point.y) - sqrt(maxf(0.0, distance * distance - side_distance * side_distance))
		var below_ground := maxf(0.0, floor_at + CHEST.y + .65 - bottom_y)
		var side_preference := clampf(horizontal(offset).normalized().dot(side_axis) * side, -.8, .8) * .23
		var reuse_penalty := .28 * (1.0 - smoothstep(3.0, 10.5, item.point.distance_to(_last_pivot))) if _has_last_pivot else 0.0
		var comfort := 0.0
		if item.label == "Lamppost" and bearing > .76 and not grounded:
			comfort = .31 * (1.0 - smoothstep(4.5, 8.5, distance))
		if _floor_distance < 2.4:
			comfort += .11 * height
		var clearance_cost := smoothstep(0.25, 16.0, below_ground) * clearance_weight
		var low_match := (1.0 - smoothstep(5.0, 23.0, distance)) * (1.0 - smoothstep(.48, .86, height))
		var high_match := smoothstep(8.0, 29.0, offset.y) * smoothstep(14.0, 39.0, distance)
		high_match *= 1.0 - .88 * smoothstep(42.0, MAX_ROPE, distance)
		var front := smoothstep(.35, .92, bearing) * (1.0 - smoothstep(9.0, 22.0, speed)) * (1.0 - low_aim)
		var rating := bearing * .59 + front * .18 + offset.normalized().dot(aimed_line) * .33
		rating += height * .14 + distance_preference * .27 + ahead_preference * .24 + preference + comfort
		rating += low_aim * low_match * .53 + high_aim * high_match * .40
		var rise_room := smoothstep(5.0, 25.0, offset.y) * smoothstep(16.0, 31.0, offset.dot(direction))
		rating += fast_carry * (1.0 - low_aim) * rise_room * .32
		rating += queued_turn * smoothstep(6.0, 25.0, offset.dot(direction)) * .70
		rating += side_preference - clearance_cost - reuse_penalty
		if item.has("vehicle"):
			var camera_alignment := offset.normalized().dot(-camera.global_basis.z)
			rating += smoothstep(.70, .995, camera_alignment) * 1.28
		var threshold := low_score if fallback else score
		if rating <= threshold or (fallback and not best.is_empty()):
			continue
		if item.has("vehicle"):
			var hit := street.hit(start, item.point)
			if not hit.is_empty() and hit.collider != item.vehicle.get_ref():
				continue
		elif not line_is_clear(start, item.point):
			continue
		if turn_intent > .02:
			rating -= turn_intent * _turn_path_cost(start, direction, incoming, item.point, floor_at, speed)
			if rating <= threshold:
				continue
		if fallback:
			low_score = rating
			low_edge = item
			continue
		score = rating
		best = item
	return low_edge if best.is_empty() else best

func _turn_path_cost(start: Vector3, travel: Vector3, incoming: Vector3, point: Vector3,
		floor_at: float, speed: float) -> float:
	# Check the space the rider will move through during the turn, including the drop under this line.
	var span := clampf(speed * .29, 4.0, 13.0)
	var first := start + incoming.lerp(travel, .62).normalized() * (span * .46)
	var exit := first + travel * (span * .68)
	var length_squared := start.distance_squared_to(point)
	var rise_floor := minf(start.y, floor_at + CHEST.y + 1.4)
	var previous := start
	for sample: Vector3 in [first, exit]:
		var radial := horizontal(sample - point)
		var drop_y := point.y - sqrt(maxf(0.0, length_squared - radial.length_squared()))
		sample.y = clampf(lerpf(start.y, drop_y, .50), rise_floor, start.y + 2.0)
		var hit := street.hit(previous, sample)
		if not hit.is_empty():
			return .44 if absf(hit.normal.y) < .65 else .21
		if not line_is_clear(sample, point):
			return .39
		previous = sample
	return 0.0

func line_is_clear(from: Vector3, point: Vector3) -> bool:
	var hit := street.hit(from, point)
	return hit.is_empty() or hit.position.distance_squared_to(point) <= .49

func catch_web(pick: Dictionary, heading_hint: Vector3 = Vector3.ZERO) -> void:
	charge_jump.stop()
	cancel_charge()
	wall_run.finish_flight()
	var dive_entry := descent != Descent.FREE and velocity.y < -7.0
	var transfer:bool=flow.link>0. and not grounded
	flow.link=0.
	var chaining := transfer or (_air_from_swing and _release_age < .9)
	anchor = pick.duplicate()
	_update_moving_anchor(1.0 / 60.0)
	_air_flip_time = 0.0
	_swing_consumed = true
	rope_length = (global_position + CHEST).distance_to(anchor.point) + .18
	_pump=0.
	_pump_spent=false
	_swing_high_y = global_position.y
	_swing_drop = 0.0
	_swing_work = 0.0
	rope_time = 0.0
	_loop_check_at = 0.0
	_loop_sweep = 0.0
	_loop_completed = false
	_kick_start = -INF
	_blocked_loop_steps = 0
	_course = heading_hint if heading_hint.length_squared() > .5 else look
	_arc_heading = _course
	swing_angle = _arc_angle(global_position + CHEST - Vector3(anchor.point))
	_previous_angle = swing_angle
	_pose_angle = swing_angle
	_trough_ready = swing_angle < -.11
	swing_count += 1
	_air_from_swing = false
	# Quickly casting the next web still carries the end of the previous release.
	clear_flight(true)
	var ground_entry := grounded
	var running_entry := grounded and horizontal(velocity).length() > 4.6
	combat_departed.emit("swing")
	combat_opening.attach(anchor.type == "pole",velocity)
	if grounded: _combat_floor = global_position.y
	if horizontal(velocity).length() >= 12.: combat_opening.guarding_landing = false
	_combat_edge = combat_opening.edge_factor(combat_support(_course), true) if combat_opening.guarding_landing else 1.
	var propulsion := combat_opening.line_scale()*_combat_edge
	if anchor.type == "pole":
		pole_count += 1
	if grounded:
		var incoming := horizontal(velocity).length()
		var entry := lerpf(incoming, maxf(incoming, 16.5), propulsion)
		velocity = _course * entry + Vector3.UP * (10.8 * propulsion)
		_leave_vehicle(true)
		_coyote = 0.0
	grounded = false
	var n := (global_position + CHEST - Vector3(anchor.point)).normalized()
	var tangent := velocity.slide(n)
	if tangent.length() < 13.0:
		var impulse := (_course + Vector3.UP * .42).slide(n).normalized()
		velocity += impulse * minf(4.4, (13.0 - tangent.length()) * .42) * propulsion
	var lateral := (Vector3(anchor.point) - global_position).dot(look.cross(Vector3.UP))
	if not _has_last_pivot or absf(lateral) > .95:
		hero.web_left = lateral < 0.0
	var cast := "swing_start_left" if hero.web_left else "swing_start"
	# Hold one pose bias over the whole arc so the wrist, chest and legs
	# move coherently as speed and steering change.
	_swing_expression = Vector3(_motion_rng.randf_range(-1.0, 1.0),
		_motion_rng.randf_range(-1.0, 1.0), _motion_rng.randf_range(-1.0, 1.0))
	# Bias the pose for the equipped rig without changing swing physics.
	if _uses_symbiote():_swing_expression.y=-.9
	elif Hero.CHARACTERS[hero.index] in ["miles","street"]:_swing_expression.x=.88
	elif Hero.CHARACTERS[hero.index] in ["iron_spider","hybrid"]:_swing_expression.z=-.85
	var opening_cast := _first_cast
	_first_cast = false
	_wire_arc = hero.venom_swing()
	_entry_clip = cast
	if dive_entry:
		_entry_clip="swing_dive_catch"
	elif transfer or (not ground_entry and chaining):
		_entry_clip="swing_catch"
	elif running_entry and not opening_cast:
		_entry_clip="run_swing"
	_entry_source=int(_wire_arc)
	_swing_region = ""
	_swing_style_at = -1.0
	_swing_style = "swing_left" if hero.web_left else "swing"
	hero.begin_reach()
	hero.play_motion(_entry_clip, 1.0, true, _entry_source)
	_cast_pending = true
	burst = 0.43
	web_moves.caught_swing()

func pick_swing_kick() -> void:
	var drive_clip := "kick_drive_left" if hero.web_left else "kick_drive"
	var left := _weave_side > 0 if _weave_side != 0 else hero.web_left
	var split := "kick_split" if left else "kick_split_right"
	var drive := smoothstep(22.0, 50.0, velocity.length())
	_swing_kick_rate = lerpf(.87, 1.34, drive) * (1.0 + .095 * _swing_expression.z)
	if _weave_side != 0 and velocity.length() > 24.0:
		_swing_kick = split
		return
	# Continue the same source through the bottom instead of cutting
	# to an unrelated pose for only a few frames.
	_swing_kick = ""
	if _pump>0. or _wire_arc or velocity.length() < 19. or rope_time < Hero.AIR_SEGMENTS[_entry_clip].z + .12:
		return
	match _swing_style:
		"swing", "swing_left": _swing_kick = drive_clip
		"swing_extend", "swing_extend_right": _swing_kick = split
		"swing_tuck": _swing_kick = "kick_tuck"
		"swing_long": _swing_kick = "kick_snap"

func _swing_motion() -> String:
	if _wire_arc:return "swing_left" if hero.web_left else "swing"
	var region := "load"
	if _line_load < .19 and (velocity.y > 4.0 or swing_angle > .62):
		region = "crest"
	elif velocity.y > 2.2:
		region = "climb"
	elif velocity.y < -4.6 and swing_angle < -.15:
		region = "drop"
	var side := _weave_side if velocity.length() > 18.0 else 0
	var lead := "swing_left" if hero.web_left else "swing"
	if _pump>.045 and not hero.venom_only:
		_swing_style="swing_tuck"
		_swing_style_at=rope_time
		return _swing_style
	if side == 0 and (_wire_arc or hero.venom_only):
		_swing_style_side = 0
		_swing_style = lead
		return lead
	if (region == _swing_region and side == _swing_style_side) or rope_time - _swing_style_at < .34:
		return _swing_style
	var continuing := _swing_region != "" and _swing_style_side == side
	_swing_region = region
	_swing_style_at = rope_time
	_swing_style_side = side
	var split := "swing_extend" if hero.web_left else "swing_extend_right"
	var effort := smoothstep(16.0, 51.0, velocity.length())
	var reach := smoothstep(10.0, 38.0, rope_length)
	var turn := maxf(absf(_steer_signal), absf(_air_steer) * .65)
	var drop := smoothstep(3.0, 22.0, -velocity.y)
	var climb := smoothstep(3.0, 25.0, velocity.y)
	if side != 0:
		var reach_clip := "swing_extend" if side > 0 else "swing_extend_right"
		var leg_clip := "swing_high_leg" if side > 0 else "swing_high_leg_mirror"
		_swing_style = hero.pick_motion("swing_climb", [reach_clip, leg_clip, "swing_tuck", "swing_long"], {
			"swing_tuck": drop * 1.24 + (1.0 - reach) * .76,
			"swing_long": reach * .68 + effort * .72 + .35 * _swing_expression.y,
			reach_clip: .95 * (1.0 - climb) + _line_load * .53,
			leg_clip: .30 + climb * 1.12 + effort * .49,
		}, true, swing_angle)
		return _swing_style
	# Keep a chosen body through the load. Allow a single distinct exit.
	if continuing and region == "load" and _swing_style not in ["swing_fold","swing_hang"]:
		return _swing_style
	var candidates := [lead, split, "swing_tuck", "swing_long"]
	var preferences := {
		lead: .42 + _line_load * .58,
		split: .25 + turn * 1.25 + float(region == "crest") * .69 + .40 * _swing_expression.x,
		"swing_tuck": (1.0 - reach) * .84 + drop * .66 - .33 * _swing_expression.x,
		"swing_long": reach * .73 + effort * .62 + climb * .49 + .30 * _swing_expression.y,
	}
	if _uses_symbiote():preferences.swing_tuck+=1.1
	elif Hero.CHARACTERS[hero.index] in ["miles","street"]:preferences[split]+=1.
	elif Hero.CHARACTERS[hero.index] in ["iron_spider","hybrid"]:preferences.swing_long+=1.
	if effort < .28 and _line_load < .48:
		candidates.append("swing_hang")
		preferences.swing_hang = 1.8
	if region == "drop":
		candidates.append("swing_fold")
		preferences.swing_fold = .44 + drop * 1.18 + (1.0 - reach) * .48
	if region == "crest":
		candidates.append("swing_unfold")
		preferences.swing_unfold = 1.6 + reach * .68 + turn * .35
	if region in ["climb", "crest"] and velocity.y > 3.0 and effort > .18 and _floor_distance > 2.8:
		var high_leg := "swing_high_leg_mirror" if hero.web_left else "swing_high_leg"
		candidates.append(high_leg)
		preferences[high_leg] = .83 + climb * .96 + effort * .36 + .50 * _swing_expression.y
	_swing_style = hero.pick_motion("swing_arc", candidates, preferences, true, swing_angle)
	return _swing_style

func detach(jump: bool) -> void:
	if anchor.is_empty():
		return
	if jump: combat_departed.emit("jump")
	_air_from_swing = true
	_last_pivot = anchor.point
	_has_last_pivot = true
	var radial := (global_position + CHEST - _last_pivot).normalized()
	var line_height := (_last_pivot - global_position - CHEST).y
	_low_release = (1.0 - smoothstep(9.0, 19.0, rope_length)) * (1.0 - smoothstep(2.0, 10.0, line_height))
	var propulsion := combat_opening.release_scale()
	_push = Vector3.ZERO
	if jump:
		if propulsion == 1.:
			_push = Arc.push_off(velocity, radial, _course, _floor_distance, _low_release)
		else:
			# Scale the free kick first, then apply Arc.push_off's full floor support.
			_push = Arc.push_off(velocity, radial, _course, INF, _low_release) * propulsion
			_push.y += maxf(0., 2.9 - velocity.y - _push.y) * (1. - smoothstep(.65, 3., _floor_distance))
	# An ascending release carries upward without trading away its horizontal speed.
	var plane := horizontal(velocity)
	var forward := plane.normalized().dot(_course)
	var climb := velocity.y / maxf(1.0, velocity.length())
	var carry := Arc.release_carry(plane.dot(_course), _swing_work) * smoothstep(.38, .88, forward)
	carry *= 1.0 - .67 * smoothstep(.26, .69, climb)
	if _loop_completed or not _loop_axis.is_zero_approx():
		carry = 0.0
	_push.y += Arc.climb_release_lift(velocity, rope_length) * (1.0 - .95 * _low_release) * smoothstep(-.15, .7, forward) * propulsion
	carry *= propulsion
	var forward_push := plane.normalized() * carry
	if carry > 1.0 and _floor_distance > 5.0 and not _air_path_clear(velocity + _push + forward_push, .80):
		forward_push *= .35
	_push += forward_push
	if combat_opening.guarding_landing:
		_push -= _combat_out * maxf(0.,_push.dot(_combat_out)) * (1.-_combat_edge)
	var swing_pace := velocity.slide(radial).length()
	var exit := velocity + _push
	var elevation := atan2(exit.y, maxf(6.0, horizontal(exit).length()))
	hero.begin_release(_line_load, elevation, _steer_signal)
	_release_age = 0.0
	_release_clip = "release"
	if jump and _floor_distance > 2.2:
		_release_clip = "swing_jump_left" if hero.web_left else "swing_jump"
	_release_pose_time = Hero.AIR_SEGMENTS[_release_clip].z - .02
	_release_rise_time = maxf(0.0, velocity.y + _push.y) / G
	_fall_tricks_pending = true
	_plan_release_tricks(exit, swing_pace, jump)
	if not _loop_axis.is_zero_approx():
		_exit_loop()
	combat_opening.detach()
	anchor = {}
	_reattach = .09 if jump else .055
	if jump:
		burst = maxf(burst, .28 + smoothstep(2.0, 10.0, _push.length()) * .58)
	_cast_pending = false
	if web.state != web.State.IDLE:
		web.release_end()
		web.retract(.18)
		_retiring_left = hero.web_left
		var old := web
		web = retiring_web
		retiring_web = old
		web.clear_visual()

func _plan_release_tricks(exit: Vector3, swing_pace: float, boosted: bool) -> void:
	_release_tricks.clear()
	_release_trick_step = -1
	var plane := horizontal(exit)
	var speed := plane.length()
	var steering := _weave if absf(_weave) > .34 else _steer_signal
	# Use the stronger of the on-web carve and the player's input at release.
	if absf(_weave) <= .34 and absf(_air_steer) * .65 > absf(steering):
		steering = -_air_steer * .65
	_release_steering = steering
	var turn := absf(steering)
	_paired_release = hero.venom_swing() and (_wire_arc or hero.venom_only) and web_moves.corner_time <= 0.0 and web_moves.duck_clip().is_empty()
	if _paired_release:
		_release_pose_time = Hero.AIR_SEGMENTS[_release_clip].z
	var turning := turn > .16
	var turn_side := "_mirror" if steering < 0.0 else ""
	var drive := smoothstep(26.0, 61.0, speed)
	var rise := smoothstep(8.0, 30.0, exit.y)
	var dip := smoothstep(3.0, 22.0, _swing_drop)
	var load := maxf(_line_load, smoothstep(80.0, 410.0, _swing_work))
	var arc := smoothstep(10.0, 47.0, rope_length)
	var low := maxf(_low_release, (1.0 - rise) * drive)
	_rise_clip = hero.pick_motion("rise", RISE_POSES, {
		"rise_reach": .65 * drive,
		"rise_open": .70 * turn,
		"rise_tuck": .65 * smoothstep(6.0, 16.0, exit.y),
		"rise_bound": .84 * smoothstep(12.0, 32.0, exit.y),
	})
	var rising := exit.y > (8.5 if boosted else 12.5)
	var driving := exit.y > -2.0 and swing_pace > (28.0 if boosted else 34.0) and _swing_drop > 4.0
	var room := Arc.time_to_ground(_floor_distance, exit.y) - .34
	var apex := maxf(0.0, exit.y) / G
	# A short rising hop needs room to settle into the apex pose.
	var paired := (_paired_release and room >= _release_pose_time + TRICK_MIN_TIME
		and (exit.y <= 0.0 or apex >= _release_pose_time + .42))
	if _floor_distance < 5.0 or (not paired and (swing_pace < 20.0 or not (rising or driving))):
		return

	var end := _release_pose_time
	# A low release earns a quick accent. A rising release can continue into a combo before the soar.
	var combo_limit := minf(room, apex)
	var accumulated := swing_pace + minf(6.0, _swing_drop * .22)
	var trick_count := 1 + int(accumulated >= 43. and combo_limit-end > 1.32)
	trick_count += int(accumulated >= 73. and combo_limit-end > 2.12)
	_release_side = steering
	var tempo := Arc.aerial_drive(exit.length())
	var max_rate := lerpf(1.03, 1.18, tempo)
	var preferences := {
		"air_flip_open": .32 + .72 * rise + .18 * arc,
		"air_flip_twist": .31 + .83 * turn,
		"air_flip_tuck": .48 + .32 * dip * (1.0 - arc),
		"front_tuck": .50 + .37 * low + .19 * dip,
		"front_twist": .34 + .80 * turn + .20 * low,
		"standing_backflip": .72 + .30 * (1.0 - turn) + .15 * rise,
		"swing_backflip": 1.16 * rise + .28 * load + .24 * arc,
	}
	if not _paired_release:
		match _swing_style:
			"swing_high_leg", "swing_high_leg_mirror", "swing_long": preferences.swing_backflip += 1.2
			"swing_fold", "swing_tuck": preferences.air_flip_tuck += 1.25
			"swing_unfold", "swing_hang": preferences.air_flip_open += 1.15
			"swing_extend", "swing_extend_right": preferences.air_flip_twist += 1.05
	var first: Array = Hero.AIR_FLIPS + ["swing_backflip"] if rising else ["front_tuck", "front_twist"]
	var follow := Hero.AIR_FLIPS + ["swing_backflip", "front_tuck", "front_twist"]
	if driving:
		preferences.scissor_kick = .62 + .77 * low + .13 * dip
		preferences.goalkeeper_drop_kick = .48 + .75 * drive + .23 * load - .28 * turn
		first += Hero.STRAIGHT_RELEASE_TRICKS
		follow += Hero.STRAIGHT_RELEASE_TRICKS
	if turning:
		var banked := ["corkscrew", "aerial_evade", "hurricane_kick", "side_flip", "chapa_giratoria"]
		preferences["corkscrew" + turn_side] = .30 + 1.03 * turn + .35 * rise
		preferences["aerial_evade" + turn_side] = .54 + .76 * turn + .45 * low + .88 * (1. - drive) * turn
		preferences["hurricane_kick" + turn_side] = .43 + turn * (.49 + .79 * drive)
		preferences["side_flip" + turn_side] = .36 + .64 * turn + .92 * rise + .20 * arc
		preferences["chapa_giratoria" + turn_side] = .48 + .82 * turn + .40 * low + .23 * load
		if turn >= .47 and swing_pace >= 43.0 and apex >= .72 and room >= 1.35:
			banked.append("breakdance_swipe")
			preferences["breakdance_swipe" + turn_side] = .55 + .74 * turn + .63 * drive + .29 * load
		for key: String in banked:
			first.append(key + turn_side)
			follow.append(key + turn_side)
		if turn > .46:
			first = banked.map(func(key: String) -> String: return key + turn_side)

	if paired and "swing_backflip" not in first:
		first.append("swing_backflip")
	var used_sources := PackedStringArray()
	var previous := ""
	var outgoing: Animation
	for index in trick_count:
		var available := (room if index == 0 else combo_limit) - end
		if available < TRICK_MIN_TIME:
			break
		# Check the shared trajectory once for the moves being considered at this slot.
		var longest := minf(lerpf(.94, .82, tempo), available)
		while longest >= TRICK_MIN_TIME and not _air_path_clear(exit, end + longest + .14):
			longest -= .07
		if longest < TRICK_MIN_TIME:
			break
		var choices: Array[String] = []
		var scores := {}
		for key: String in (first if index == 0 else follow):
			if Hero.CLIPS[key] in used_sources:
				continue
			var nominal: float = Hero.AIR_SEGMENTS[key].z
			var duration := minf(longest, trick_duration(key, exit, _floor_distance))
			if duration < TRICK_MIN_TIME or nominal / duration > max_rate:
				continue
			var score: float = preferences.get(key, .18)
			if not previous.is_empty():
				if not _continues_rotation(previous,key): continue
				if _release_trick_family(previous)==_release_trick_family(key): score += .44
			if _release_trick_family(key)=="kick": continue
			choices.append(key)
			scores[key] = score
		if choices.is_empty():
			break
		var paired_flip := paired and index == 0 and "swing_backflip" in choices
		var clip := "swing_backflip" if paired_flip else hero.pick_motion("trick", choices, scores, true, INF, outgoing)
		var authored := int(paired_flip or hero.venom_only)
		var duration := minf(longest, trick_duration(clip, exit, _floor_distance))
		end += duration
		_release_tricks.append({"clip": clip, "end": end, "rate": Hero.AIR_SEGMENTS[clip].z / duration,
			"authored": authored, "paired": paired_flip})
		used_sources.append(Hero.CLIPS[clip])
		previous = clip
		outgoing = hero.prepare_venom(clip, hero.web_left) if authored==1 else hero.prepare_motion(clip)

func _continues_rotation(before: String, after: String) -> bool:
	# A tuck can open or twist, but never reverse angular direction in air.
	var forward := ["front_tuck","front_twist"]
	if before in forward or after in forward:
		return before in forward and after in forward
	if _release_trick_family(before)=="twist":
		return _release_trick_family(after)=="twist" and before.ends_with("_mirror")==after.ends_with("_mirror")
	return after in ["air_flip_open","air_flip_tuck","air_flip_twist","swing_backflip","standing_backflip"]

func _release_trick_family(clip: String) -> String:
	match clip.trim_suffix("_mirror"):
		"scissor_kick", "goalkeeper_drop_kick", "hurricane_kick", "chapa_giratoria":
			return "kick"
		"air_flip_twist", "front_twist", "corkscrew", "aerial_evade", "side_flip", "breakdance_swipe":
			return "twist"
		_:
			return "flip"

func trick_duration(clip: String, exit: Vector3, clearance: float) -> float:
	var nominal: float = Hero.AIR_SEGMENTS[clip].z
	var height := smoothstep(7.0, 26.0, exit.y)
	var space := smoothstep(5.5, 18.0, clearance)
	var tempo := Arc.aerial_drive(exit.length())
	var duration := nominal * lerpf(1.07, 1.32, maxf(height, space * .65)) * lerpf(1.0, .87, tempo)
	var available := Arc.time_to_ground(clearance, exit.y) - .22
	var shortest := maxf(TRICK_MIN_TIME, nominal / lerpf(1.03, 1.18, tempo))
	return clampf(minf(duration, available), shortest, .88)

func _air_path_clear(travel: Vector3, time: float) -> bool:
	var origin := global_transform
	var previous := Vector3.ZERO
	for fraction: float in [.5, 1.0]:
		var elapsed := time * fraction
		var projected := travel * elapsed + Vector3.DOWN * (.5 * G * elapsed * elapsed)
		if _sweep_room(origin, projected - previous) < .99:
			return false
		origin.origin += projected - previous
		previous = projected
	return true

func land(down_speed: float, from_descent := false) -> void:
	impact = clampf(down_speed / 21.0, .05, 1.0)
	var travel := horizontal(velocity)
	var pace := travel.length()
	_landing = 0.0
	_landing_rate = 1.12
	if down_speed > lerpf(11.0, 17.0, _low_release if _air_from_swing else 0.0) and pace > 7.5 and _sweep_room(global_transform.translated(Vector3.UP * .18), travel.normalized() * 3.0) > .98:
		_landing_clip = hero.pick_motion("roll", Hero.ROLL_LANDINGS, {
			"land_roll": smoothstep(11.0, 25.0, pace) * .92,
			"land_roll_short": .65 * (1.0 - smoothstep(11.0, 23.0, pace)),
		})
		_landing_rate = lerpf(.92, 1.34, smoothstep(8.0, 26.0, pace))
		_landing = Hero.AIR_SEGMENTS[_landing_clip].z / _landing_rate
	elif _air_from_swing and pace > 6.5 and (down_speed < 10.0 or _low_release > .36):
		_landing_clip = hero.pick_motion("swing_landing", ["swing_land", "land_swing_crouch"], {
			"swing_land": smoothstep(7.0, 17.0, pace) * 1.34,
			"land_swing_crouch": .58 + smoothstep(4.0, 9.0, down_speed) * .44,
		})
		_landing = Hero.AIR_SEGMENTS[_landing_clip].z / _landing_rate
	elif from_descent and down_speed > 6.0:
		_landing_clip = "land_fall"
		_landing = Hero.AIR_SEGMENTS.land_fall.z / _landing_rate
	elif down_speed > 10.0:
		_landing_clip = "land"
		_landing = .43
	elif down_speed > 4.1:
		_landing_clip = "land_soft"
		_landing = .32

func _release_combo_active() -> bool:
	return not _release_tricks.is_empty() and _release_age < float(_release_tricks.back().end)

func _flight_motion() -> String:
	if _release_age < _release_pose_time:
		return _release_clip
	if _fall_tricks_pending and velocity.y < 0.0:
		# Finish a trick started on the climb before dropping any unused slots.
		var continuing: bool = (not _release_tricks.is_empty() and _release_tricks[0].get("paired", false)
			and _release_age < float(_release_tricks[0].end))
		var finishing := continuing or _airtime < _weave_until or (_release_trick_step >= 0
			and _release_trick_step < _release_tricks.size() and _release_age < float(_release_tricks[_release_trick_step].end))
		if not finishing:
			_fall_tricks_pending = false
			_release_tricks.clear()
			_release_trick_step = -1
	elif not _fall_tricks_pending and velocity.y >= 0.0 and _release_combo_active():
		_release_tricks.clear()
	for index in _release_tricks.size():
		var trick := _release_tricks[index]
		if _release_age >= float(trick.end):
			continue
		if index != _release_trick_step:
			if not _air_path_clear(velocity, trick.end - _release_age + .14):
				_release_tricks.clear()
				break
			_release_trick_step = index
		_release_trick_rate = trick.rate
		return trick.clip
	if velocity.y > 3.4 and _release_age < _release_pose_time + Hero.AIR_SEGMENTS[_rise_clip].z / Arc.aerial_pose_rate(velocity):
		return _rise_clip
	if velocity.y > -4.3:
		return "soar"
	return "fall"

func _gait_motion(group: String, candidates: Array, wait: float, preferences: Dictionary) -> String:
	if hero.current in candidates and (hero.motion_age < wait or not hero.near_foot_plant()):
		return hero.current
	return hero.pick_motion(group, candidates, preferences, false)

func _sling_follow_through() -> void:
	# Only commit after the arms sweep past the hips. Ordinary actions
	# can take over on any frame, including before the first rotation.
	if not sling.releasing() or sling.release < .24 or _takeoff_time <= 0.:
		return
	if grounded or not anchor.is_empty() or _air_flip_time > 0. or web_moves.zipping() or web_moves.pulling():
		return
	if sling.power < .22 or not _air_path_clear(velocity, .58):
		return
	var weights := {"front_tuck": 1.05, "air_flip_tuck": .88, "front_twist": .85,
		"air_flip_open": .77, "standing_backflip": .74, "swing_backflip": .72, "air_flip_twist": .71}
	if absf(_air_steer) > .22:
		weights = _directional_air_weights(-1 if _air_steer > 0. else 1, horizontal(velocity).length())
	_air_flip = hero.pick_motion("trick", weights.keys(), weights)
	_air_flip_duration = minf(.54, trick_duration(_air_flip, velocity, _floor_distance))
	_air_flip_time = _air_flip_duration
	_sling_trick = true
	_takeoff_time = 0.

func _update_pose(wish: Vector3, sprint: bool) -> void:
	if nyc_active and actions.skim:
		phase="Water skim"
		hero.play_motion(actions.surf_clip)
		return
	_sling_follow_through()
	var speed := horizontal(velocity).length()
	var clip := "idle"
	var rate := 1.0
	var restart := false
	var source_override := -1
	var duck := web_moves.duck_clip()
	if flow.lift>.19 and _free_airborne() and not flow.wings.active and dash_age==INF and flair.move<0:
		phase="Updraft"
		clip="rise_open"
		rate=.84
	elif (flow.wings.active or flow.wings.folding) and not grounded and anchor.is_empty():
		flow.wings.select_motion()
		phase=flow.wings.caption
		clip=flow.wings.motion
		rate=.84 if flow.wings.folding else 1.
	elif dash_age < ArmKit.END and not grounded:
		phase = "Spider dash"
		match vault:
			"wall": clip="rise_reach"
			"rise": clip="rise_open"
			"dive":
				# Only JumpAttackDesc has the prone starting pose used below.
				clip = "dive_track"
				source_override = 1
				restart = hero.current == clip and hero.current_venom.is_empty()
			_: clip="rise_bound" if dash_age<.38 else "soar"
	elif web_moves.pulling() or web_moves.zipping() or web_moves.pose_time > 0.0:
		phase = web_moves.caption
		clip = web_moves.clip
		rate = web_moves.rate
	elif not duck.is_empty() and not anchor.is_empty():
		phase = "Swing duck"
		clip = duck
		rate = web_moves.duck_rate()
	elif not anchor.is_empty():
		phase = "Swinging"
		if rope_time < Hero.AIR_SEGMENTS[_entry_clip].z:
			clip = _entry_clip
			source_override = _entry_source
		elif not _swing_kick.is_empty() and _pump<=0. and rope_time - _kick_start < Hero.AIR_SEGMENTS[_swing_kick].z / _swing_kick_rate:
			clip = _swing_kick
			rate = _swing_kick_rate
		else:
			clip = _swing_motion()
			source_override = int(_wire_arc and clip in ["swing","swing_left"])
	elif not grounded and access.exit_pose_time > 0.0:
		phase = access.exit_caption
		clip = access.exit_clip
	elif not grounded and _air_flip_time > 0.0:
		phase = "Slingshot" if _sling_trick else "Double jump"
		clip = _air_flip
		if _sling_trick and hero.venom_enabled and clip == "front_tuck":
			source_override = 1
		rate = Hero.AIR_SEGMENTS[clip].z / _air_flip_duration
	elif not grounded and wall_run.flight > 0.0 and wall_run.air_pose().x >= 0.0:
		var beat := wall_run.air_pose()
		phase = "Wall transfer" if wall_run.transfer else "Wall jump"
		clip = wall_run.air_clip(int(beat.x))
		rate = beat.y
		if beat.x > 0.0:
			source_override = 0
	elif not grounded and (descent == Descent.DIVE or descent == Descent.RECOVER or _air_from_rail):
		phase = "Nosedive" if descent == Descent.DIVE else ("Pullout" if descent == Descent.RECOVER else "Rail launch")
		clip = "fall"
		rate = Arc.aerial_pose_rate(velocity)
		if hero.current != "fall":
			source_override = hero.active_fall_source()
	elif not grounded and velocity.y < -8.0 and _floor_distance < minf(1.20, -velocity.y * .08):
		phase = "Airborne"
		clip = "roll_brace" if speed > 7.5 and velocity.y < -11.0 else "brace"
	elif not grounded and descent == Descent.GLIDE:
		phase = "Glide"
		clip = "soar"
		rate = Arc.aerial_pose_rate(velocity)
	elif not grounded and _air_from_swing:
		var previous_trick := _release_trick_step
		clip = _flight_motion()
		phase = "Swing release" if clip in Hero.SWING_RELEASES else ("Float" if air_float > .32 else "Airborne")
		if clip in Hero.SWING_RELEASES:
			source_override = int(_paired_release)
		elif clip == "fall" or clip == "soar" or clip in RISE_POSES:
			rate = Arc.aerial_pose_rate(velocity)
		elif clip in Hero.RELEASE_FLIPS:
			rate = _release_trick_rate
			if _release_trick_step >= 0 and _release_trick_step < _release_tricks.size():
				source_override = _release_tricks[_release_trick_step].get("authored", -1)
			restart = _release_trick_step != previous_trick and clip == hero.current
	elif not grounded and (_takeoff_time > 0. or (charge_jump.vertical and charge_jump.age < charge_jump.turn_end)):
		phase = "Jump"
		clip = _takeoff_clip
		rate = 1.1
	elif not grounded and charge_jump.vertical:
		phase = "Airborne"
		clip = "fall"
		rate = Arc.aerial_pose_rate(velocity)
	elif not grounded and charge_jump.strength > .4:
		phase = "Airborne"
		# A tucked turn is visual only. The independent air jump stays ready.
		if charge_jump.acrobatic and charge_jump.age < .35 and charge_jump.strength > .72:
			charge_jump.twist = _air_path_clear(velocity, .74)
		if charge_jump.twist and charge_jump.age < .96:
			clip = "front_twist"
			source_override = 0
			rate = Hero.AIR_SEGMENTS[clip].z / .64
		else:
			clip = _rise_clip if charge_jump.age < .75 else "soar"
			rate = .86 if clip == _rise_clip else Arc.aerial_pose_rate(velocity)
	elif not grounded:
		phase = "Airborne"
		clip = _rise_clip if velocity.y > 5.0 else ("soar" if velocity.y > -3.0 else "fall")
		rate = Arc.aerial_pose_rate(velocity)
	elif _jump_charge >= 0.0 and speed < 3.1:
		phase = "Charging jump"
		clip = "jump_charge"
	elif _landing > 0.0:
		phase = "Landing"
		clip = _landing_clip
		rate = _landing_rate
	elif _stop_timer > 0.0:
		phase = "Braking"
		clip = _brake_clip
		rate = 1.08
	elif _turn_timer > 0.0:
		phase = "Turn"
		clip = _turn_state
		rate = 1.9
	elif speed > 4.1 or (sprint and wish.length_squared() > .04):
		phase = "Sprint"
		if speed < 5.8 and hero.current not in Hero.RUNS:
			clip = "jog"
		else:
			clip = _gait_motion("run", Hero.RUNS, 1.65, {
				"sprint": .36, "sprint_stride": smoothstep(6.0, 8.7, speed) * .56,
				"sprint_quick": smoothstep(2.0, 22.0, _ground_acceleration) * .65,
				"sprint_light": .54 if hero.index in [0, 2] else .18,
			})
		rate = hero.gait_rate(clip, speed)
	elif speed > .22:
		phase = "Walking"
		# Keep one gait throughout a continuous walk. Re-pick on the next
		# departure instead of crossfading two planted feet mid-stride.
		clip = hero.current if hero.current in Hero.WALKS else hero.pick_motion("walk", Hero.WALKS, {
			"walk": .34, "walk_brisk": smoothstep(1.0, 2.15, speed) * .54,
			"walk_light": .58 if hero.index in [0, 2] else .20,
		}, false)
		rate = hero.gait_rate(clip, speed)
	else:
		phase = "Ready"
		if hero.current in Hero.IDLES and hero.motion_age < 4.6:
			clip = hero.current
		else:
			clip = hero.pick_motion("idle", Hero.IDLES, {"idle": .32}, false)
	if not flow.wings.active and not flow.wings.folding and not grounded and anchor.is_empty() and (clip in ["soar", "fall"] or clip in RISE_POSES) and descent == Descent.FREE and not _air_from_rail:
		var weave_clip := _air_weave_motion(speed)
		if not weave_clip.is_empty():
			clip = weave_clip
			rate = _weave_rate
	if street.carrying() and anchor.is_empty() and not (sling.active or web_moves.pulling() or web_moves.zipping() or dash_age < ArmKit.END or wall_run.active or grind.active or thread_gap.active):
		var state := "idle"
		rate = 1.
		if street.carry_phase < 1.: state = "lift"
		elif not grounded: state = "jump" if velocity.y > 0. else "fall"
		elif _landing > 0.: state = "land"
		elif speed > .4:
			state = "run" if speed > 4.1 else "walk"
			rate = clampf(speed/(7. if state=="run" else 2.6),.6,1.55)
		clip = "carry_"+state+("_large" if street.carry_large else "_small")
		source_override = 1
		if state=="idle" and not street.carry_large and not hero.venom_only and (
			hero.prepared.has_meta("baked_gameplay") or hero.source.has_animation(Hero.CLIPS.carry_box)):
			clip = "carry_box"
			source_override = 0
		phase = "Set down" if street.placing() else "Carry"
		restart = false
	hero.play_motion(clip, rate, restart, source_override)

func _process(dt: float) -> void:
	if hero == null or camera == null:
		return
	if _pole_drawn:
		hero.basis=_before_pole
		_pole_drawn=false
	if flow.render_hang(dt):return
	if flair.move >= 0: flair.restore()
	var render_position := get_global_transform_interpolated().origin
	hero.global_position = render_position
	var direction := horizontal(velocity)
	var pace := direction.length()
	var tilt := 0.0
	var bank := 0.0
	var clip_phase := -1.0
	var swing_pose := Vector4.ZERO
	var soar_pose := Vector2.ZERO
	var web_elevation := clampf(_camera_velocity.normalized().y, -.92, .92)
	var loop_heading := Vector3.ZERO
	if not _loop_axis.is_zero_approx() and not preview_mode:
		var radial := (render_position + CHEST - Vector3(anchor.point)).slide(_loop_axis).normalized()
		var tangent := horizontal(_loop_axis.cross(radial))
		if tangent.length_squared() > .08:
			loop_heading = tangent.normalized()
	var soaring := not grounded and anchor.is_empty() and not preview_mode and not access.active()
	var steer := _weave
	var web_shape := Vector2(0.0, steer if not grounded and not preview_mode else 0.0)
	if not preview_mode:
		var desired_facing := direction.normalized() if pace > .7 else facing
		if web_moves.pulling():
			desired_facing = web_moves.point_facing()
		elif web_moves.springing():
			desired_facing = web_moves.steering()
		elif web_moves.zip_phase() >= 0.0:
			desired_facing = desired_facing.slerp(web_moves.move_direction,
				.62 * (1.0 - smoothstep(.39, .89, web_moves.zip_phase())))
		if not loop_heading.is_zero_approx():
			desired_facing = desired_facing.slerp(loop_heading, _loop_blend)
		if combat_opening.charge.kind != "":
			desired_facing = combat_opening.charge.heading
		elif sling.active:
			desired_facing = sling.heading
		elif grounded and hero.training_heading != Vector3.ZERO:
			# Steering during a strike must not turn the stance away from the
			# target, or the next directional input loses its head-on opening.
			desired_facing = hero.training_heading
		elif grounded and _move_intent.length_squared() > .02:
			desired_facing = _move_intent.normalized()
		var heading_error := facing.signed_angle_to(desired_facing, Vector3.UP)
		var response := 19.0 if grounded else 10.0
		facing = facing.rotated(Vector3.UP, heading_error * (1.0 - exp(-response * dt)))
		var running := smoothstep(2.7, SPRINT_SPEED, pace)
		_turn_lean = lerpf(_turn_lean, clampf(heading_error * .60, -.42, .42) * running, 1.0 - exp(-11.0 * dt))
	var wanted_yaw := atan2(facing.x, facing.z)
	if not anchor.is_empty() and not preview_mode:
		var to_anchor := (Vector3(anchor.point) - (render_position + CHEST)).normalized()
		web_shape.x = _line_load
		var effort := smoothstep(12.0, 48.0, velocity.length())
		bank = -.27 * steer
		tilt = -lerpf(.22, .42, effort) * tanh(velocity.y / 15.0) + _line_load * .09
		if not _loop_axis.is_zero_approx():
			tilt = clampf(-atan2(velocity.y, maxf(2.0, pace)) * .84, -1.12, 1.12)
		var travel_angle := atan2(-to_anchor.dot(facing), to_anchor.y)
		if not loop_heading.is_zero_approx():
			travel_angle = lerpf(travel_angle, .70 * tanh(velocity.y / 13.0) - .45 * to_anchor.y, _loop_blend)
		_pose_angle = lerpf(_pose_angle, travel_angle, 1.0 - exp(-dt * 13.0))
		var kick_time := rope_time - _kick_start
		var drive := smoothstep(0.0, .065, kick_time) * (1.0 - smoothstep(.075, .28, kick_time))
		swing_pose = Vector4(clampf(_pose_angle, -1.0, 1.0), Arc.engagement(rope_time), drive, effort)
		if hero.current in Hero.SWING_BODIES:
			var travel := Hero.swing_sample(hero.current, _pose_angle)
			clip_phase = clampf(travel + sin(PI * travel) * _swing_expression.z * .065, 0.0, 1.0)
	elif soaring:
		var travel_elevation := atan2(velocity.y, maxf(6.0, pace))
		tilt = clampf(.24 - .65 * travel_elevation, -.40, .61)
		if hero.current == "soar":
			tilt = clampf(.15 - travel_elevation * .25, .15, .34) if descent == Descent.GLIDE else lerpf(-.23, .12, air_float)
			soar_pose.x = 1.0 if descent == Descent.GLIDE else lerpf(.4, 1.0, air_float)
		elif hero.current == "fall" and _tuck > .001:
			soar_pose = Vector2(_tuck, _dive_age)
			tilt = lerpf(tilt, .04, _tuck)
			web_shape.y = lerpf(steer, _air_steer, _tuck)
		elif hero.current in Hero.RELEASE_FLIPS:
			tilt *= .36
		bank += -.27 * steer
		if dash_age < ArmKit.END:
			var punch := smoothstep(.03,.28,dash_age)*(1.-smoothstep(.58,1.04,dash_age))
			if vault in ["wall","rise"]: tilt -= punch*.55
		elif hero.current in ["soar","fall"]:
			bank += _release_side*.31*exp(-_release_age*1.7) if _air_from_swing else 0.
			tilt -= flow.lift*.32
	elif grounded and not preview_mode:
		tilt = lerpf(0.0, .18, smoothstep(WALK_SPEED, SPRINT_SPEED, pace))
		if hero.current in Hero.GAIT:
			tilt += clampf(_ground_acceleration * .005, -.08, .12)
		bank = _turn_lean
		if sling.active:
			clip_phase = .25 * smoothstep(0., sling.CONTACT, sling.age) + .75 * sling.power
			if sling.pins.size() == 1:
				clip_phase = .06 + .14*smoothstep(0.,sling.CONTACT,sling.age) + .33*sling.power
				clip_phase += .014*sin(4.*sling.age)*sling.power
			tilt = 0.
		elif hero.current == "jump_charge":
			clip_phase = ChargeJump.power(_jump_charge)
	if web_moves.hurdling():
		clip_phase = lerpf(.48,.99,web_moves.hurdle_phase())
		tilt = .22 * sin(PI * web_moves.hurdle_phase())
		bank = 0.
	elif web_moves.planting():
		clip_phase = web_moves.plant_phase() * (.48 if web_moves.clip == "point_coil_vault" else 1.)
		tilt = 0.0
		bank = 0.0
	elif web_moves.pulling():
		clip_phase = web_moves.approach_phase()
		# Spend the extra travel on the extended flight pose, never replay
		# the wind-up or arrest the rotation in the middle of a short catch.
		if hero.current_venom == "WireAttack":
			clip_phase = lerpf(clip_phase,1.-pow(1.-clip_phase,2.4),smoothstep(22.,90.,web_moves._pull_length)*.81)
		tilt = lerpf(.24 - web_elevation * .70, -.04, smoothstep(.74, 1.0, clip_phase))
		bank = -.12 if web_moves.cast_left else .12
	elif web_moves.zip_phase() >= 0.0:
		var zip_beat := web_moves.zip_phase()
		clip_phase = web_moves.zip_clip_phase()
		var pull := smoothstep(.12, .36, zip_beat) * (1.0 - smoothstep(.71, .98, zip_beat))
		tilt = (.24 - web_elevation * .64) * pull
		bank += (.24 if web_moves.cast_left else -.24) * pull
		if web_moves.clip in ["zip_reach","zip_draw_reach","zip_carry_line","zip_exit_fold"]:
			tilt += .59 * smoothstep(.23,.62,zip_beat) * (1.-smoothstep(.8,1.,zip_beat))
			bank *= .55
	elif web_moves.duck_weight > .02 and not anchor.is_empty():
		# Keep the head low until the back of the collision capsule clears the bar.
		clip_phase = lerpf(.08, .54, web_moves.duck_weight)
		tilt += web_moves.duck_weight * .31
	elif access.active():
		clip_phase = access.phase()
	elif hero.current in Hero.BRACES:
		clip_phase = 1.0 - clampf(_floor_distance / maxf(-velocity.y * .15, .01), 0.0, 1.0)
	if grind.active and not preview_mode:
		clip_phase = clampf(.34 + grind.speed * .006 + sin(grind.travel * .36) * .048, .31, .88) if grind.riding else clampf(grind.age/grind.duration,0.,.97)
		tilt = 0.
		bank = 0.
	if thread_gap.active and not preview_mode:
		clip_phase = thread_gap.clip_phase
		tilt = 0.0
		bank = 0.0
	if dash_age < ArmKit.END and not preview_mode and not flow.wings.active:
		var drive := smoothstep(.04,.32,dash_age)*(1.-smoothstep(.72,1.18,dash_age))
		var lean := 1.15+.22*smoothstep(20.,75.,pace)-.42*atan2(velocity.y,maxf(8.,pace))
		clip_phase = .18 + .57 * smoothstep(0., 1.2, dash_age)
		if vault == "dive":
			# The track already pitches forward. Keep its reach and leave the
			# somersault out. Only the residual pitch belongs on the root.
			clip_phase = .18 + .045 * drive
			var descent_angle := atan2(-velocity.y, maxf(2., pace))
			tilt = clampf(descent_angle - .19, .04, 1.33) * smoothstep(.04, .28, dash_age)
			tilt = lerpf(tilt, .34, smoothstep(.93, ArmKit.END, dash_age))
		else:
			if vault == "wall": lean = -.12
			if vault == "rise": lean = .38
			# Avoid flipping the yaw and bank axes as a forward dash drops.
			tilt = lerpf(tilt, minf(lean, 1.48), drive)
		bank = lerpf(bank,-.49*dash_bank+.065*sin(8.*dash_age),drive)
	if nyc_active and not preview_mode:
		if facade.active:
			clip_phase=facade.mantle_phase if facade.leaving else .16
			tilt=0.
			bank=0.
			wanted_yaw=atan2(-facade.normal.x,-facade.normal.z)
		elif pole.active and pole.guided:
			clip_phase=.97
			tilt=0.
			bank=0.
		elif actions.goal:
			clip_phase=actions.phase
			tilt=0.
			bank=0.
		elif actions.skim:
			clip_phase=.48+.24*sin(actions.surf_travel*.19)+.11*actions.carve
			tilt=-.09+.04*smoothstep(8.,48.,velocity.length())
			bank=actions.carve*.23
			wanted_yaw=atan2(velocity.x,velocity.z)
	var unplant := 2.5 if wall_run.exit_blend > 0.0 and not preview_mode else 1.0
	if hero.training_heading != Vector3.ZERO:
		# Sample the authored strike without the traversal pose corrections.
		# Keep the swing solver, strand endpoints and camera running.
		hero.rotation = Vector3(0., atan2(hero.training_heading.x, hero.training_heading.z), 0.)
		_finish_traversal_frame(dt, render_position)
		return
	hero.rotation.y = lerp_angle(hero.rotation.y, wanted_yaw, 1.0 - exp(-19.0 * dt * unplant))
	hero.rotation.x = lerpf(hero.rotation.x, tilt, 1.0 - exp(-10.0 * dt * unplant))
	hero.rotation.z = lerpf(hero.rotation.z, bank, 1.0 - exp(-12.0 * dt * unplant))
	if street.carrying() and hero.current.begins_with("carry_lift"):
		clip_phase = street.carry_phase
	if flow.wings.active and not preview_mode:
		clip_phase=flow.wings.sample_phase()
	hero.advance(dt, not anchor.is_empty() and not preview_mode, anchor.get("point", Vector3.ZERO),
		clip_phase, pace if grounded and not preview_mode else 0.0, web_shape, swing_pose, soar_pose, _swing_expression, flow.wings.active or flow.wings.folding or phase=="Spider dash")
	if not preview_mode:
		if jump_style.age<jump_style.length and phase in ["Jump","Airborne"] and not grounded and anchor.is_empty() and not charge_jump.vertical and charge_jump.strength<=.4 and dash_age==INF and not flow.wings.active:
			jump_style.shape(hero)
		flow.shape(dt)
	if dash_age < ArmKit.END and not preview_mode and not flow.wings.active:
		ArmKit.shape_body(hero,dash_age,vault)
	if wall_run.active and not preview_mode:
		wall_run.render(dt, render_position)
	elif thread_gap.active and not preview_mode:
		thread_gap.render(render_position)
	elif not preview_mode:
		wall_run.carry_pose(dt)
	if not preview_mode and web_moves.duck_weight > .02 and not anchor.is_empty():
		hero.shape_swing_duck(web_moves.duck_weight)
	if not preview_mode and web_moves.planting():
		var support: Vector3 = web_moves.target.point - Vector3.UP * .055
		var is_balcony: bool = web_moves.target.label in ["Balcony", "Fire Escape", "Terrace"]
		var outward: Vector3 = web_moves.target.outward
		# The capsule can stay clear of a tight façade while the soles stay
		# on the measured lip through compression and push-off.
		if is_balcony:
			_point_pose_offset = (support - render_position) * .86
			hero.global_position += _point_pose_offset
		hero.shape_point_plant(web_moves.plant_phase(), support, outward, web_moves.point_facing(), is_balcony)
	elif not preview_mode and web_moves.hurdling():
		_point_pose_offset *= exp(-24.*dt)
		hero.global_position += _point_pose_offset
		hero.shape_hurdle(web_moves.hurdle_phase())
	elif not preview_mode and web_moves.pulling():
		var travel := web_moves.approach_phase()
		if travel >= 0.0:
			hero.shape_point_reel(travel, web_moves.cast_left, web_elevation)
	elif not preview_mode and web_moves.zip_phase() >= 0.0:
		hero.shape_web_zip(web_moves.zip_phase(), web_moves.move_power, web_moves.cast_left, web_elevation)
	elif not preview_mode and web_moves.springing():
		_point_pose_offset *= exp(-14.0 * dt)
		hero.global_position += _point_pose_offset
		hero.shape_point_spring(hero.player.current_animation_position / hero.player.current_animation_length, web_moves.cast_left)
	elif not preview_mode and access.active():
		var grip := access.grip_weight()
		if access.mode == Access.Mode.LADDER and access._route_finish_clip != "":
			var holds := access.ladder_grips()
			var weight := smoothstep(.04, .25, access.phase()) * .88
			hero.align_grip(true, holds[0], .64, weight, true)
			hero.align_grip(false, holds[1], .64, weight, true)
		elif grip > 0.0:
			var hand_span := access.normal.cross(Vector3.UP) * .22
			hero.align_grip(true, access.ledge + hand_span, .65, grip, true)
			hero.align_grip(false, access.ledge - hand_span, .65, grip, true)
	elif not preview_mode and not wall_run.active and not thread_gap.active:
		_keep_pose_clear(render_position + CHEST, dt)
		_anchor_ground_pose(render_position.y, dt)
	flow.wings.render(self,dt)
	if not web_moves.planting() and not web_moves.hurdling() and not web_moves.springing():
		_point_pose_offset = Vector3.ZERO
	if not preview_mode and (_jump_charge > 0. or charge_jump.strength > 0.):
		charge_jump.render(hero, render_position, facing, _jump_charge, pace)
	if not preview_mode and (sling.active or sling.releasing()):
		if sling.active or sling.combat_only or (not grounded and anchor.is_empty() and hero.current == _takeoff_clip):
			sling.render(hero, render_position)
		else:
			sling.reset()
	if street.carrying() and not preview_mode: street.update_carried_object(hero)
	if flair.move >= 0:
		if _can_air_trick():
			if flair.act: flair.act.effects = follow_camera.motion > 0.
			flair.render(hero, dt, camera)
			# The underlying fall and soar takes have different root translations.
			# Settle the visual rig at the camera pivot without moving the capsule.
			var hold := flair.hold_focus()
			if hold > 0.:
				var hip := hero.rig.to_global(hero.rig.get_bone_global_pose(hero.hips).origin)
				var pivot := render_position + Vector3.UP * follow_camera.TORSO + _pose_wall_offset
				hero.global_position += (pivot - hip) * hold
		else:
			flair.stop()
	if nyc_active and not preview_mode:
		if pole.active or (pole.exit_age<pole.RELEASE_BLEND and not grounded and anchor.is_empty() and not grind.active and _air_from_swing):
			_before_pole=hero.basis
			_pole_drawn=true
			pole.render(hero,render_position)
		elif facade.active:facade.pose(render_position)
		actions.render()
		actions.water_draw(dt)
		if actions.skim:actions.surf_balance(hero)
		if actions.hold or actions.skim:
			var dy=INF
			for side in ["Right","Left"]:
				var toe_id=hero.bone(side+"ToeBase")
				if toe_id>=0:
					var toe=hero.rig.to_global(hero.joint_position(toe_id))
					dy=minf(dy,toe.y-render_position.y)
			if is_finite(dy):
				if actions.skim:
					var depth=.28+.065*absf(actions.carve)+.025*sin(actions.surf_travel*.32)
					hero.global_position.y-=dy+render_position.y+.45+depth
				else:hero.global_position.y-=(dy-.032)*smoothstep(0.,.13,actions.age)
	_finish_traversal_frame(dt, render_position)

func _finish_traversal_frame(dt: float, render_position: Vector3) -> void:
	var zip_point := web_moves.line_point()
	var strand := web_moves.line_fraction()
	if not preview_mode and anchor.is_empty() and zip_point.is_finite() and strand > .015:
		if web_moves.hand_lock > 0.0:
			hero.align_grip(hero.web_left, zip_point, .63, web_moves.hand_lock * .86)
		var wrist := hero.hand_position()
		web.prepare_surface(wrist, wrist.lerp(zip_point, strand))
		_zip_visual = true
	elif _zip_visual:
		web.clear_visual()
		_zip_visual = false
	if not anchor.is_empty():
		var wrist := hero.hand_position()
		var pin: Vector3 = anchor.point
		if anchor.has("vehicle"):
			var body: AnimatableBody3D = anchor.vehicle.get_ref()
			if is_instance_valid(body):
				pin = body.get_global_transform_interpolated() * Vector3(anchor.local)
		if _cast_pending:
			web.cast(wrist, pin, Arc.WEB_FLIGHT_TIME, 1.008)
			_cast_pending = false
		elif anchor.has("vehicle"):
			web.set_endpoints(wrist, pin)
			web.sync_wrist(wrist)
		else:
			web.sync_wrist(wrist)
	if retiring_web.state != retiring_web.State.IDLE:
		retiring_web.sync_wrist(hero.wrist_position(_retiring_left))
	if not preview_mode:
		flow.visible=true
		flow.effects(dt,render_position)
		grind.render(dt)
	else:flow.visible=false
	_adjust_camera(dt, render_position)
	if (scheme.enabled or nyc_active) and not preview_mode: scheme.select(self)

func _anchor_ground_pose(capsule_feet: float, dt: float) -> void:
	var target := 0.0
	if grounded or web_moves.planting():
		var left := hero.bone("LeftToeBase")
		var right := hero.bone("RightToeBase")
		if left >= 0 and right >= 0:
			var a := hero.rig.to_global(hero.rig.get_bone_global_pose(left).origin)
			var b := hero.rig.to_global(hero.rig.get_bone_global_pose(right).origin)
			target = clampf(capsule_feet + .025 - minf(a.y, b.y), -.46, .54)
	_floor_pose_offset = lerpf(_floor_pose_offset, target, 1.0 - exp(-24.0 * dt))
	hero.global_position.y += _floor_pose_offset

func _keep_pose_clear(center: Vector3, dt: float) -> void:
	_pose_wall_offset *= exp(-18.0 * dt)
	_pose_clearance.transform = Transform3D(Basis.IDENTITY, center)
	if not get_world_3d().direct_space_state.intersect_shape(_pose_clearance, 1).is_empty():
		# Resolve the visible reach separately from the capsule so wall slides keep their original feel.
		for id in hero.wall_joints:
			var joint := hero.rig.to_global(hero.rig.get_bone_global_pose(id).origin) + _pose_wall_offset
			var reach := (joint - center).normalized()
			var contact := street.hit(center, joint + reach * SKIN_CLEARANCE, Street.WALL_LAYER)
			if contact.is_empty() or absf(contact.normal.y) > .5:
				continue
			var normal := horizontal(contact.normal).normalized()
			if normal.dot(reach) > 0.0:
				normal = -normal
			var penetration := SKIN_CLEARANCE - (joint - Vector3(contact.position)).dot(normal)
			_pose_wall_offset += normal * maxf(0.0, penetration)
	hero.global_position += _pose_wall_offset

var _escape_arm=Vector3.ZERO
func _frame_wall(focus:Vector3,dt:float):
	var arm=camera_clearance(focus,camera.global_position)-focus
	var span=arm.length()
	if span<1.35:
		var back=camera.global_basis.z.slide(Vector3.UP).normalized()
		if back.is_zero_approx():back=Vector3.BACK
		var best=arm
		# Retain the same shoulder until the original view clears.
		if _escape_arm.length_squared()>1.:
			best=camera_clearance(focus,focus+_escape_arm)-focus
			if best.length_squared()<arm.length_squared():best=arm
		for angle in [.98,-.98,1.76,-1.76,2.5,-2.5]:
			if best.length_squared()>4.4:break
			var goal=focus+back.rotated(Vector3.UP,angle)*2.45+Vector3.UP*.89
			var test=camera_clearance(focus,goal)-focus
			if test.length_squared()>best.length_squared():best=test
		_escape_arm=best
	elif _escape_arm!=Vector3.ZERO:
		var t=1.-exp(-dt*10.)
		var trial=_escape_arm.slerp(arm,t)
		var visible=camera_clearance(focus,focus+trial)-focus
		_escape_arm=Vector3.ZERO if visible.length_squared()<1. or visible.distance_squared_to(arm)<.003 else visible
	camera.global_position=focus+arm
	if _escape_arm.length_squared()>1.:
		camera.global_position=focus+_escape_arm
		if absf(_escape_arm.normalized().y)<.99:
			camera.look_at(focus)

func frame_impact(point: Vector3, push: float) -> void:
	_impact_camera.frame(self,point,push)

func _adjust_camera(dt: float, render_position: Vector3) -> void:
	var camera_motion := velocity
	if nyc_active and pole.active:
		var settle := smoothstep(0.,.14,pole.age)
		camera_motion = pole.forward*minf(pole.entry_speed,18.)
		render_position=render_position.lerp(pole.pivot-pole.HIP,settle*.78)
	elif nyc_active and pole.exit_age<.16:
		var remain := 1.-smoothstep(0.,.16,pole.exit_age)
		render_position-=pole.radial(pole.angle)*pole.RADIUS*.78*remain
	_camera_velocity = _camera_velocity.lerp(camera_motion, 1.0 - exp(-22.0 * dt))
	thread_gap.camera_mix = move_toward(thread_gap.camera_mix, float(thread_gap.active and not preview_mode), dt * 6.)
	sling.camera_mix = move_toward(sling.camera_mix, float(sling.active), dt * (3.6 if sling.active else 7.))
	charge_jump.camera(dt, _jump_charge if not preview_mode else -1.)
	follow_camera.follow(self, render_position, _camera_velocity, dt)
	if nyc_active and not preview_mode:
		var focus=render_position+CHEST
		_frame_wall(focus,dt)
	if combat_push > 0.: _impact_camera.apply(self,render_position+CHEST)

func camera_clearance(from: Vector3, to: Vector3) -> Vector3:
	var direction := to - from
	if direction.length_squared() < .0025:
		return to
	_camera_query.collision_mask = 1
	_camera_query.shape = _camera_collision
	_camera_query.transform = Transform3D(Basis.IDENTITY, from)
	_camera_query.motion = direction
	var fractions := get_world_3d().direct_space_state.cast_motion(_camera_query)
	var reach := fractions[0] if not fractions.is_empty() else 1.0
	var ray: Dictionary = street.hit(from, to)
	if not ray.is_empty():
		reach = minf(reach, (from.distance_to(ray.position) - CAM_RADIUS) / direction.length())
	return from + direction * clampf(reach, 0., 1.0)

func _rail_depart() -> void:
	_release_for_contact()
	web_moves.caught_swing()
	_floor_pose_offset = 0.
	_point_pose_offset = Vector3.ZERO

# Gate by the move being performed, never by speed or residual camera burst.
func verse_action() -> bool:
	if not anchor.is_empty() or web_moves.zipping() or web_moves.pulling():
		return true
	if grounded:
		return hero.current in Hero.ROLL_LANDINGS
	if flair.move >= 0:
		return flair.acrobatic()
	return (_air_flip_time > 0. or hero.current in Hero.RELEASE_FLIPS
		or hero.current in Hero.SWING_RELEASES or hero.current in Hero.WEB_ACTION_CLIPS
		or descent in [Descent.DIVE, Descent.RECOVER]
		or (charge_jump.vertical and charge_jump.age <= charge_jump.turn_end))

func _start_web_zip() -> void:
	_release_for_contact()
	_leave_vehicle(false)
	grounded = false
	_swing_consumed = false
	_airtime = 0.0
	_coyote = 0.0
	hero.web_left = web_moves.cast_left
	hero.play_motion(web_moves.clip, web_moves.rate, true)
	phase = web_moves.caption

# Clear a low lip using only the horizontal travel left in this physics slice.
# The capsule settles onto the rounded contact over several frames at a walk.
const STEP_LIMIT := .36
var _step_floor := KinematicCollision3D.new()

func _step_over_lip(hit: KinematicCollision3D) -> bool:
	var normal := hit.get_normal()
	if normal.y < -.08 or normal.y > .99 or _contact_wish.dot(-normal) < .05:
		return false
	var run := horizontal(hit.get_remainder())
	if run.dot(-normal) < .00001 or hit.get_collider().get_meta("rideable_vehicle",false):
		return false
	var edge := hit.get_position()
	if edge.y-global_position.y > STEP_LIMIT:return false
	# Check the actual tread inside the edge. A tall wall with a low contact
	# point must still go through the regular wall and vault handlers.
	var inside := horizontal(edge)-horizontal(normal).normalized()*.055+Vector3.UP*global_position.y
	var top := street.hit(inside+Vector3.UP*(STEP_LIMIT+.04),inside)
	if top.is_empty() or top.normal.y < .8 or top.collider != hit.get_collider():return false
	var rise: float = top.position.y-global_position.y
	if rise < .005 or rise > STEP_LIMIT:return false
	var lift := Vector3.UP*(rise+.035)
	if test_move(global_transform,lift,null,SWEEP_MARGIN):return false
	var raised := global_transform.translated(lift)
	if test_move(raised,run,null,SWEEP_MARGIN):return false
	if not test_move(raised.translated(run),-lift,_step_floor,SWEEP_MARGIN):return false
	var climbed := lift.y+_step_floor.get_travel().y
	if climbed <= 0. or climbed > STEP_LIMIT+.02 or _step_floor.get_normal().y <= .05:return false
	global_position += run+Vector3.UP*climbed
	velocity.y=0.
	_met_floor=true
	return true
