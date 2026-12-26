extends RefCounted

const Arc = preload("res://swing_profile.gd")
const HIP := Vector3.UP * 1.04
const RADIUS := 1.04
const RELEASE_BLEND := .55
var pose := preload("res://pole_pose.gd").new()
var active := false
var guided := false
var reel_rise := 0.0
var held_entry := false
var last_step := 0.0
var pivot := Vector3.ZERO
var forward := Vector3.FORWARD
var angle := 0.0
var turns := 0
var entry_speed := 0.0
var exit_age := INF
var exit_angle := INF
var age := 0.0
var _start := 0.0
var _previous := 0.0
var _entry_offset := Vector3.ZERO
var _turn := 0.0
var _bones: Array[Quaternion] = []


func reset() -> void:
	active = false
	exit_age = INF
	turns = 0


func tangent(a: float) -> Vector3:
	return forward * cos(a) + Vector3.UP * sin(a)


func radial(a: float) -> Vector3:
	return forward * sin(a) + Vector3.DOWN * cos(a)


func _clear(actor, point: Vector3, direction: Vector3) -> bool:
	# The grip surface itself is a socket. Solid posts must be outside the swept body.
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.24, 4.48, 4.48)
	query.shape = box
	query.transform = Transform3D(Basis.looking_at(direction), point)
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	return actor.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func try_catch(actor, dt: float, target_id: String = "") -> bool:
	var hip: Vector3 = actor.global_position + HIP
	var v: Vector3 = actor.velocity
	var flat := v.slide(Vector3.UP)
	if flat.length() < 3.0:
		return false
	var best := INF
	for bar in actor.street.swing_bars.nearby(hip, 3.5 + v.length() * dt, "pole_swing"):
		if target_id!="" and bar.owner!=target_id:continue
		var axis: Vector3 = bar.normal
		var travel := flat.slide(axis)
		if travel.length() < flat.length() * .67:
			continue
		var heading := travel.normalized()
		var offset: Vector3 = hip - bar.point
		var ahead := -offset.dot(heading)
		if ahead < -.12 or ahead > .98 + travel.length() * dt:
			continue
		# Sweep into reach even when a single physics tick crosses the catch window.
		var reach := offset + v * clampf((ahead - .65) / travel.length(), 0., dt)
		var along := reach.dot(axis)
		if absf(along) > bar.span_m * .5 - .67 or reach.y > -.35 or reach.y < -1.52:
			continue
		var point: Vector3 = bar.point + axis * along
		var start := clampf(atan2(reach.dot(heading), -reach.y), -.92, 0.)
		var error := absf(reach.slide(axis).length() - RADIUS)
		var score := error + ahead * .1
		if error > .56 or score >= best or not _clear(actor, point, heading):
			continue
		if actor.test_move(
			actor.global_transform,
			point + heading * sin(start) * RADIUS - Vector3.UP * cos(start) * RADIUS - hip
		):
			continue
		best = score
		pivot = point
		forward = heading
		_start = start
	if best == INF:
		return false
	if not actor.anchor.is_empty():
		actor.detach(false)
	actor.clear_flight()
	actor.hero.reset_web_pose()
	guided = not target_id.is_empty()
	if not guided:
		actor.hero.play_motion("idle")
	actor.aim_pick = {}
	actor._air_from_swing = false
	actor._jump_buffer = 0.
	actor._coyote = 0.
	actor._takeoff_time = 0.
	actor._air_flip_time = 0.
	actor._swing_consumed = true
	actor.facing = forward
	actor.pole_count += 1
	actor.phase = "Pole swing"
	actor.cue.emit("catch", .65)
	active = true
	age = 0.
	last_step=0.
	held_entry=false
	turns = 0
	_turn = 0.
	angle = _start
	_previous = angle
	exit_age = INF
	exit_angle = INF
	_entry_offset = hip - pivot - radial(angle) * RADIUS
	entry_speed = maxf(v.dot(forward), v.dot(tangent(angle)))
	return true


func _omega(a: float) -> float:
	# Keep the animation readable even at web speeds. Gravity trades kinetic
	# energy for height. A minimum powered swing carries a slow catch over the top.
	var laps := maxf(0., (a - _start) / TAU)
	var bottom := clampf(6.4 + entry_speed*.32 + minf(1.2,laps*.55),7.,26.)
	return sqrt(bottom * bottom - 10.0 * (1. - cos(a)))


func advance(actor, dt: float, held: bool, intent: Vector3) -> void:
	last_step=dt
	if not (held or held_entry) and is_inf(exit_angle):
		# A tap commits to a complete revolution. Releasing inverted queues
		# the next forward upswing instead of throwing the player backwards.
		var elevation := clampf(.78 - actor.pitch * .65, .60, 1.18)
		var base := TAU * maxi(clampi(1+floori((entry_speed-12.)/17.),1 if guided else 0,3),floori(angle / TAU))
		if angle > base + 1.20:
			base += TAU
		exit_angle = maxf(angle, base + elevation)
	held_entry=false
	_previous = angle
	var next := minf(exit_angle, angle + dt * _omega(angle + .5 * dt * _omega(angle)))
	age += dt
	var target := pivot + radial(next) * RADIUS - HIP + _entry_offset * (1. - smoothstep(0., .10, age))
	var collision = actor.move_and_collide(target - actor.global_position)
	if collision:
		reset()
		actor.velocity = actor.velocity.slide(collision.get_normal())
		actor._reattach = .18
		actor.phase = "Airborne"
		return
	angle = next
	turns = floori((angle - _start) / TAU)
	actor.velocity = tangent(angle) * RADIUS * _omega(angle)
	if angle < exit_angle:
		return
	active = false
	exit_age = 0.
	# Model the work of pumping as added specific energy with diminishing
	# returns. Preserve high entry speeds without multiplying them each lap.
	var work := 360.0 * (1. - exp(-.48 * turns))
	var speed := minf(Arc.MAX_SPEED, sqrt(entry_speed * entry_speed + 2. * work))
	_turn = clampf(forward.signed_angle_to(intent, Vector3.UP), -.47, .47)
	actor.velocity = tangent(angle).rotated(Vector3.UP, _turn) * speed
	var launch:Vector3=actor.velocity.normalized()*clampf(speed*.42,5.,26.)
	if actor.test_move(actor.global_transform,launch) or actor.test_move(actor.global_transform,launch.slide(Vector3.UP)):
		var up=Vector3.UP*launch.length()
		if not actor.test_move(actor.global_transform,up):
			actor.velocity=Vector3.UP*speed
		else:
			actor.velocity=Vector3.UP*minf(7.,speed)-forward*minf(speed*.4,12.)
	actor.facing = forward.rotated(Vector3.UP, _turn)
	actor._air_from_swing = true
	actor._release_age = 0.
	actor._release_rise_time = actor.velocity.y / Arc.AIR_GRAVITY
	actor._low_release = 0.
	actor._rise_clip = "rise_open"
	actor._reattach = .12
	actor._swing_consumed = false
	actor.burst = minf(1., .36 + speed * .012)
	actor.phase = "Pole launch"
	actor.hero.play_motion("rise_open")
	actor.cue.emit("boost", actor.burst)


# Overlay the study's two-hand solver on the normal animation player.
func render(h, position: Vector3) -> void:
	var t := 0. if active else exit_age
	var fraction := Engine.get_physics_interpolation_fraction()
	var sample_age := maxf(0.,age-last_step*(1.-fraction))
	var weight := smoothstep(0., .115 if guided else .09, sample_age) * (1. - smoothstep(.27, RELEASE_BLEND, t))
	if guided and active and weight < 1.:
		h.shape_point_reel(.97,false,reel_rise)
	var original: Transform3D = h.global_transform
	var blend := weight < 1.
	if blend:
		_bones.resize(h.rig.get_bone_count())
		for i in _bones.size():
			_bones[i] = h.rig.get_bone_pose_rotation(i)
	var a := lerpf(_previous, angle, fraction) if active else angle
	var heading := Basis(Vector3.UP, atan2(forward.x, forward.z))
	var center: Vector3 = heading * pose.pose(h, a, t, 0., _turn)
	h.global_basis = heading * h.basis
	var hip := pivot + center
	if not active:
		hip = position + HIP + (center - radial(angle) * RADIUS) * (1. - smoothstep(0., .18, t))
	h.global_position = hip - h.global_basis * h.joint_position(h.hips)
	if blend:
		var shaped:Transform3D = h.global_transform
		h.global_basis = original.basis.slerp(shaped.basis,weight)
		var old_hip:Vector3=original*h.joint_position(h.hips)
		h.global_position=old_hip.lerp(hip,weight)-h.global_basis*h.joint_position(h.hips)
		for i in _bones.size():
			h.rig.set_bone_pose_rotation(i, _bones[i].slerp(h.rig.get_bone_pose_rotation(i), weight))
