extends RefCounted

const Street = preload("res://street.gd")
const Hero = preload("res://hero_pose.gd")
const UP := Vector3.UP
const GAP := .36
const PUSH_TIME := .105
const PUSH_RATE := Hero.CONTACT_SEGMENTS.wall_push.z / PUSH_TIME
const RUN_LIMIT := 39.0
const CRAWL_SPEED := 3.4
const CRAWL_SIDE_SPEED := 2.8
const SIDE_TRICKS := ["aerial_evade", "side_flip", "corkscrew"]
const SIDE_TRICKS_MIRRORED := ["aerial_evade_mirror", "side_flip_mirror", "corkscrew_mirror"]

var body
var active := false
var running := false
var normal := Vector3.ZERO
var tangent := Vector3.ZERO
var wall_point := Vector3.ZERO
var speed := 0.0
var age := 0.0
var flight := 0.0
var transfer := false
var jumps := 0
var target := Vector3.INF
var _heading := Vector3.ZERO
var _departure_normal := Vector3.ZERO
var _release_lock := 0.0
var _miss := 0.0
var _run_clip := ""
var _flip := ""
var _followup := ""
var _flip_time := 0.0
var _second_time := 0.0
var _from_orientation := Quaternion.IDENTITY
var _pose_basis := Basis.IDENTITY
var _pose_offset := Vector3.ZERO
var _foot_ids := PackedInt32Array()
var _pose_rig: Skeleton3D
var _target_life := 0.0
var _ground_scan := 0.0
var _roof_scan := 0.0
var _attach_scan := 0.0
var _entry_contact := KinematicCollision3D.new()
var sprinting := false
var _view_at_latch := Basis.IDENTITY
var _camera_offset := Vector3.ZERO
var _view_yaw := 0.0
var _view_pitch := 0.0
var camera_fov := 70.0
var _trim_gap := 0.0
var exit_blend := 0.0

func _init(rider) -> void:
	body = rider

func reset() -> void:
	active = false
	running = false
	flight = 0.0
	transfer = false
	_release_lock = 0.0
	_departure_normal = Vector3.ZERO
	_pose_basis = Basis.IDENTITY
	_pose_offset = Vector3.ZERO
	jumps = 0
	target = Vector3.INF
	_target_life = 0.0
	_ground_scan = 0.0
	_roof_scan = 0.0
	_attach_scan = 0.0
	_trim_gap = 0.0
	exit_blend = 0.0
	sprinting = false

func tick(dt: float) -> void:
	_release_lock = maxf(0.0, _release_lock - dt)
	exit_blend = maxf(0.0, exit_blend - dt)
	_target_life = maxf(0.0, _target_life - dt)
	_ground_scan = maxf(0.0, _ground_scan - dt)
	_attach_scan = maxf(0.0, _attach_scan - dt)
	if _target_life <= 0.0:
		target = Vector3.INF
	if flight > 0.0:
		flight = maxf(0.0, flight - dt)
		if flight <= 0.0:
			transfer = false

func finish_flight() -> void:
	flight = 0.0
	transfer = false

func swing_off() -> void:
	_depart(Vector2.ZERO, false)

func _wall(collider: Object, outward: Vector3) -> bool:
	if not collider is StaticBody3D or absf(outward.y) > .44:
		return false
	var kind: String = collider.get_meta("semantic_kind", "")
	return kind in ["building", "wall", "facade"] or (
		kind in ["", "surface"] and collider.get_meta("web_surface", false))

func _probe(at: Vector3, outward: Vector3, distance: float, mask := Street.WALL_LAYER) -> Dictionary:
	var hit: Dictionary = body.street.hit(at, at - outward * distance, mask)
	if hit.is_empty() or not _wall(hit.collider, hit.normal) or outward.dot(hit.normal) < .68:
		return {}
	return hit

func _facade(at: Vector3, outward: Vector3, distance: float) -> Dictionary:
	# The chest ray is the common path. Alternate heights and either side of
	# the capsule regain the façade across window recesses and narrow trim.
	var side := UP.cross(outward)
	for offset: Vector3 in [UP * .94, UP * 1.55, UP * .28, UP * .94 + side * .43, UP * .94 - side * .43]:
		var hit := _probe(at + offset + outward * .66, outward, distance + .66)
		if not hit.is_empty():
			return hit
	# Some imported buildings have architectural collision on the main layer.
	return _probe(at + UP * .94 + outward * .66, outward, distance + .66, 1)

func try_near(wish: Vector3, jump: bool, from_swing: bool) -> bool:
	if _release_lock > 0.0 or not (jump or (_attach_scan <= 0.0 and wish.length_squared() > .13)):
		return false
	_attach_scan = .067
	var approach: Vector3 = (body.look if jump and wish.length_squared() < .13 else wish).normalized()
	var at: Vector3 = body.global_position
	var reach := 1.00 if jump else (.74 if body.grounded else .86)
	# Use the capsule first so gaps between individual trim pieces do not
	# require lining up the center ray with a solid patch.
	if body.test_move(body.global_transform, approach * reach, _entry_contact):
		var normal_hit := _entry_contact.get_normal()
		if approach.dot(normal_hit) < -.24 and try_enter(_entry_contact.get_collider(),
				_entry_contact.get_position(), normal_hit, wish, from_swing, true):
			return true
	if jump:
		for height: float in [.92, .40, 1.49]:
			var start := at + UP * height - approach * .22
			var hit: Dictionary = body.street.hit(start, start + approach * (reach + .30), 1)
			if not hit.is_empty() and approach.dot(hit.normal) < -.24 and try_enter(hit.collider, hit.position, hit.normal, wish, from_swing, true):
				return true
	return false

func mark_approach(collider: Object, at: Vector3, outward: Vector3, wish: Vector3) -> void:
	if _wall(collider, outward) and minf(body.look.dot(outward), wish.dot(outward)) < -.42:
		target = at + outward * .08
		_target_life = .12

func mark_ground_approach(wish: Vector3) -> void:
	if _ground_scan > 0.0 or wish.length_squared() < .25:
		return
	_ground_scan = .12
	var head: Vector3 = body.global_position + UP * 1.44
	var hit: Dictionary = body.street.hit(head, head + wish * 3.5, Street.WALL_LAYER)
	if not hit.is_empty():
		mark_approach(hit.collider, hit.position, hit.normal, wish)

func try_swing_contact(collider: Object, outward: Vector3, gap: float) -> bool:
	if body.anchor.is_empty() or gap > .45 or not _wall(collider, outward):
		return false
	var face := outward.slide(UP).normalized()
	if sprinting and -body._contact_wish.dot(face) > .38:
		return false
	var v: Vector3 = body.velocity
	var impact := -v.dot(face)
	if impact < -.5:
		return false
	if gap > .01 and impact > 2.:
		return true # Let the capsule reach the wall before redirecting.
	# Bend the incoming arc along the plane once. Repeated rope corrections
	# must never pump extra energy into the swing.
	if impact > 0.:
		var glide := v.slide(face)
		var pace := sqrt(glide.length_squared() + .68 * impact * impact)
		var line: Vector3 = body.anchor.point - body.global_position
		var guide := line.slide(face).normalized()
		if glide.length() < 2.:
			glide = guide if not guide.is_zero_approx() else UP
		body.velocity = glide.normalized() * pace + face * minf(.65, impact * .035)
	return true

func try_enter(collider: Object, contact: Vector3, outward: Vector3, wish: Vector3, from_swing: bool,
		reach := false) -> bool:
	if active or body.web_moves.zipping() or body.web_moves.pulling() or not _wall(collider, outward):
		return false
	var next_normal := outward.slide(UP).normalized()
	if not body.anchor.is_empty() and (not sprinting or -wish.dot(next_normal) <= .38):
		return false
	var incoming: Vector3 = body.velocity
	var crossing := flight > 0.0 and next_normal.dot(_departure_normal) < -.38 and _release_lock < .09
	if _release_lock > 0.0 and not crossing:
		return false
	var impact := -incoming.dot(next_normal)
	var aim: float = -body.look.dot(next_normal)
	var input := -wish.dot(next_normal)
	if not crossing and not reach:
		var turning_in: bool = body._aim_turn_time > 0.0 and aim > .39 and aim + body._incoming_turn.dot(next_normal) > .21
		var aimed_into_wall := aim > .60 or turning_in
		var impact_needed := 2.0 if from_swing and input < .28 and not turning_in else .35
		if impact < impact_needed or (not aimed_into_wall and input < .28):
			return false
		if incoming.y < -29.0 and impact < 9.0:
			return false
	var at: Vector3 = body.global_position
	var surface := _facade(at, next_normal, 1.28)
	if surface.is_empty() and reach:
		return false
	if reach and not surface.is_empty():
		var separation := (at - Vector3(surface.position)).dot(next_normal)
		if separation > 1.22:
			return false
	if not crossing and flight <= 0.0:
		jumps = 0
	normal = next_normal
	wall_point = contact if surface.is_empty() else surface.position
	var side := UP.cross(normal)
	var along := incoming.dot(side)
	var aimed := float(body.look.dot(side)) * 4.0 + wish.dot(side) * 5.0
	var lift := maxf(3.9, maxf(incoming.y, impact * .72))
	var side_run := absf(along) > maxf(3., impact * .42) or absf(wish.dot(side)) > .4
	var carry := maxf(incoming.slide(next_normal).length(), incoming.length() * .92)
	running = side_run or sprinting or (carry > 9. and incoming.y > -6.)
	if side_run and absf(along) < 2.:
		along = aimed
	tangent = (side * along + UP * lift).normalized() if running else UP
	speed = clampf(carry, 5.5, body.Arc.MAX_SPEED) if running else CRAWL_SPEED
	_heading = side * signf(along) if absf(along) > .35 else side
	_from_orientation = body.hero.global_basis.orthonormalized().get_rotation_quaternion()
	_pose_basis = Basis(_from_orientation)
	lookout=0.
	rest_weight=0.
	rest_age=0.
	pin=Vector3.INF
	_run_clip = ""
	age = 0.0
	_miss = 0.0
	_roof_scan = 0.0
	_trim_gap = 0.0
	active = true
	exit_blend = 0.0
	target = Vector3.INF
	flight = 0.0
	transfer = false
	_view_at_latch = body.camera.global_basis.orthonormalized()
	_view_yaw = body.yaw
	_view_pitch = body.pitch
	camera_fov = body.camera.fov
	_camera_offset = _view_at_latch.inverse() * (body.camera.global_position - (at + UP * 1.21))
	body._begin_wall_run(tangent * speed)
	_run_clip = _motion()
	body.hero.play_motion(_run_clip, 1.0, false, int(not running))
	return true

func camera_view() -> Basis:
	var view := _view_at_latch.rotated(UP, wrapf(body.yaw - _view_yaw, -PI, PI))
	return view.rotated(view.x, _view_pitch - float(body.pitch))

func camera_offset(view: Basis) -> Vector3:
	return view * _camera_offset

func step(dt: float, move: Vector2, sprint: bool, jump: bool) -> bool:
	if not active:
		return false
	age += dt
	if jump:
		_depart(move, true)
		return true
	var at: Vector3 = body.global_position
	var side := UP.cross(normal)
	var right: Vector3 = body.look.cross(UP)
	var on_screen := right.dot(side)
	var across := move.x * signf(on_screen) if absf(on_screen) > .28 else -move.x * signf(body.look.dot(side))
	var facing_wall: float = -body.look.dot(normal)
	var advance := -move.y
	var climb := advance * clampf(facing_wall, .28, 1.0)
	var along: float = across + maxf(0.0, advance) * float(body.look.dot(side)) * (1.0 - maxf(facing_wall, 0.0))
	if absf(along) > .20 and advance >= 0.0:
		climb = maxf(climb, absf(along) * .48)
	var has_input := move.length_squared() > .04
	if has_input:
		var commanded := side * along + UP * climb
		if commanded.length_squared() > .02:
			var diagonal := advance >= 0.0 and absf(along) > .25 and absf(along) > climb * .42
			var run_request := diagonal or (sprint and advance > .1) or (running and advance >= 0. and speed > 7.)
			if run_request and running:
				var rotation := tangent.signed_angle_to(commanded, normal)
				tangent = tangent.rotated(normal, rotation * (1.0 - exp(-dt * lerpf(7.8, 3.8, smoothstep(11.0, 33.0, speed))))).normalized()
			else:
				tangent = commanded.normalized()
			running = run_request
	elif running:
		tangent = (tangent - UP * dt * .28).normalized()
	if running:
		var cruise := (26.0 if sprint else 17.0) if has_input else 0.0
		if not sprint and tangent.y > .92 and absf(along) < .2:
			cruise = CRAWL_SPEED
		var drive := (22.0 if sprint else 12.0) if speed < cruise else (13. if cruise == CRAWL_SPEED else (4.3 if has_input else 8.0))
		if speed > RUN_LIMIT:
			drive = maxf(drive, 18.)
		speed = move_toward(speed, cruise, drive * dt)
		if not has_input and speed < CRAWL_SIDE_SPEED:
			running = false
	else:
		var crawl_pace := lerpf(CRAWL_SIDE_SPEED, CRAWL_SPEED, absf(tangent.y)) if has_input else 0.0
		if speed > CRAWL_SPEED:
			speed = CRAWL_SPEED
		speed = move_toward(speed, crawl_pace, 25.0 * dt)
	if absf(tangent.dot(side)) > .20:
		_heading = side * signf(tangent.dot(side))

	var surface := _facade(at, normal, 1.32)
	_roof_scan -= dt
	if _roof_scan <= 0.0 and tangent.y * speed > 1.0:
		_roof_scan = .10
		if _probe(at + UP * 2.20 + normal * .68, normal, 1.95).is_empty() and _try_roof():
			return true
	if surface.is_empty():
		_miss += dt
		# Bridge shallow recesses only when the next patch is still there.
		var seam := clampf(speed * .08, .55, 1.40)
		var ahead := _facade(at + tangent * seam, normal, 1.32) if speed > .25 and _miss < .13 else {}
		if ahead.is_empty():
			if tangent.y > .1 and _try_roof():
				return true
			_depart(move, false)
			return true
	else:
		_miss = 0.0
		wall_point = surface.position
	var gap := (at - wall_point).dot(normal)
	_trim_gap = move_toward(_trim_gap, 0.0, dt * 1.8)
	var motion := (tangent * speed + normal * clampf((GAP + _trim_gap - gap) * 16.0, -4.2, 5.5)) * dt
	var hit: KinematicCollision3D = body.move_and_collide(motion, false, body.SWEEP_MARGIN)
	if hit:
		var n := hit.get_normal()
		if n.y > .56 and tangent.y <= 0.0:
			_end_contact()
			body.grounded = true
			body.velocity = Vector3.ZERO
			body._update_pose(Vector3.ZERO, false)
			return true
		if tangent.y > .1 and _try_roof(hit.get_collider(), hit.get_position()):
			return true
		if not _clear_trim(hit):
			speed = minf(speed, CRAWL_SPEED)
	body.velocity = tangent * speed
	body.hero.motion_velocity = body.velocity
	_run_clip = _motion()
	var rate := lerpf(.82, 1.76, smoothstep(5.0, RUN_LIMIT, speed)) if running else .96
	if _run_clip == "wall_cling":
		rate = 1.0
	body.hero.play_motion(_run_clip, rate, false, int(not _run_clip.begins_with("wall_run_")))
	body.phase = "Wall cling" if _run_clip == "wall_cling" else (
		"Wall sprint" if sprint and speed > 16.0 else ("Wall run" if _run_clip.begins_with("wall_run_") else "Wall climb"))
	return true

func _clear_trim(hit: KinematicCollision3D) -> bool:
	var collider := hit.get_collider()
	if not collider is StaticBody3D or collider.get_meta("semantic_kind", "") not in ["building", "wall", "facade", "surface", ""]:
		return false
	var step := hit.get_remainder().slide(normal)
	if step.length_squared() < .0001:
		return true
	var at: Transform3D = body.global_transform
	for spacing: float in [.20, .40, .65]:
		var offset := normal * spacing
		if body.test_move(at, offset) or body.test_move(at.translated(offset), step):
			continue
		# Keep the escape from a projecting frame collision-checked in both directions.
		_trim_gap = maxf(_trim_gap, (at.origin - wall_point).dot(normal) + spacing - GAP)
		body.move_and_collide(offset.limit_length(.16), false, body.SWEEP_MARGIN)
		return true
	return false

func _try_roof(collider: Object = null, point := Vector3.INF) -> bool:
	var at: Vector3 = body.global_position
	var face := _probe(at + UP * .28 + normal * .66, normal, 2.0)
	if face.is_empty() and not is_instance_valid(collider):
		return false
	var support: Object = face.get("collider", collider)
	var edge: Vector3 = face.get("position", point)
	var travel := tangent * speed - normal * 4.0
	if not body.access.try_wall_mantle(support, edge, normal, travel):
		return false
	_end_contact()
	body._begin_access()
	return true

func _motion() -> String:
	if speed < .26:
		return "wall_cling"
	if not running:
		if absf(tangent.y) > .52:
			return "wall_climb_up" if tangent.y > 0.0 else "wall_climb_down"
		return "wall_climb_left" if tangent.dot(UP.cross(normal)) > 0.0 else "wall_climb_right"
	if speed > (16.0 if _run_clip == "wall_run_dash" else 20.0):
		return "wall_run_dash"
	return "wall_run_stride"

func _end_contact() -> void:
	active = false
	running = false
	exit_blend = .10

func _depart(move: Vector2, jump: bool) -> void:
	_end_contact()
	_departure_normal = normal
	_release_lock = .23
	var pace := smoothstep(5.0, 34.0, speed)
	var directed_side: Vector3 = body.look.cross(UP) * move.x
	var along := tangent.slide(UP) * speed * (.68 if jump else 1.)
	if absf(move.x) > .2 and absf(directed_side.dot(_heading)) > .35:
		along = directed_side.slide(normal).normalized() * maxf(6.0, speed * .70)
	var launch := along + normal * (lerpf(10.0, 20.0, pace) if jump else 3.0)
	launch.y = lerpf(10.3, 16.4, pace) + 4.2 * maxf(tangent.y, 0.0) if jump else minf(4.0, tangent.y * speed)
	if jump and move.y > .3:
		launch.y *= .62
	var time := 0.0
	if jump:
		var opposite := _transfer_launch(launch)
		if opposite != Vector4.ZERO:
			launch = Vector3(opposite.x, opposite.y, opposite.z)
			time = opposite.w
	transfer = time > 0.0
	var available := minf(time - .045 if transfer else 1.45, body.Arc.time_to_ground(body._measure_floor(), launch.y) - .11)
	var flip_group: Array = ["standing_backflip", "air_flip_tuck", "front_twist"]
	var bias := absf(move.x) > .18 or transfer
	if bias:
		var left: bool = launch.dot(body.look.cross(UP)) < 0.0
		flip_group = SIDE_TRICKS_MIRRORED if left else SIDE_TRICKS
	elif tangent.y > .83 and move.y < -.24:
		flip_group = ["front_twist", "front_tuck", "air_flip_open"]
	if available < .36:
		flip_group = []
	_flip = "" if flip_group.is_empty() else body.hero.pick_motion("wall_jump", flip_group, {
		flip_group[0]: 1.15 - pace * .70, flip_group[1]: .48 + pace * 1.20, flip_group[2]: .63 + float(transfer) * .55
	}, false)
	_flip_time = 0.0 if _flip.is_empty() else clampf(Hero.AIR_SEGMENTS[_flip].z * lerpf(.94, .67, pace), .23, minf(.70, available - PUSH_TIME))
	_followup = ""
	_second_time = 0.0
	if not _flip.is_empty() and speed > 27.0 and available - PUSH_TIME - _flip_time > .47:
		_followup = body.hero.pick_motion("wall_followup", ["front_twist", "swing_backflip", "air_flip_tuck"], {}, false)
		_second_time = minf(.52, available - PUSH_TIME - _flip_time - .04)
	flight = maxf(time + .21, PUSH_TIME + _flip_time + _second_time + .05) if jump else 0.0
	age = flight
	if jump:
		jumps += 1
	body._leave_wall_run(launch, jump)
	if jump:
		body.hero.play_motion("wall_push", PUSH_RATE, true, int(transfer or pace > .58))

func _transfer_launch(launch: Vector3) -> Vector4:
	var at: Vector3 = body.global_position
	var flat := launch.slide(UP)
	var wanted: Vector3 = body.look if body.look.dot(normal) > .35 else flat.normalized()
	var search := flat.normalized().slerp(wanted, .32).normalized()
	if search.dot(normal) < .40:
		return Vector4.ZERO
	for pitch: float in [.20, .0, .40]:
		var eye := at + UP * 1.0
		var hit: Dictionary = body.street.hit(eye, eye + (search + UP * pitch) * 27.0, Street.WALL_LAYER)
		if hit.is_empty() or not _wall(hit.collider, hit.normal) or normal.dot(hit.normal) > -.45:
			continue
		var gap := (Vector3(hit.position) - eye).slide(UP)
		if gap.length() < 3.8:
			continue
		var time := clampf(gap.length() / maxf(13.0, flat.length()), .37, 1.16)
		var destination := Vector3(hit.position) - UP + Vector3(hit.normal) * .45
		var v: Vector3 = (destination - at) / time + UP * body.G * time * .5
		if v.y < 4.2 or v.y > 24.0 or not body._air_path_clear(v, time * .97):
			continue
		return Vector4(v.x, v.y, v.z, time)
	return Vector4.ZERO

func air_pose() -> Vector2:
	var elapsed := age - flight
	if elapsed < PUSH_TIME:
		return Vector2(0.0, PUSH_RATE)
	if elapsed < PUSH_TIME + _flip_time:
		return Vector2(1.0, Hero.AIR_SEGMENTS[_flip].z / _flip_time)
	if elapsed < PUSH_TIME + _flip_time + _second_time:
		return Vector2(2.0, Hero.AIR_SEGMENTS[_followup].z / _second_time)
	return Vector2(-1.0, 0.0)

func air_clip(beat: int) -> String:
	return "wall_push" if beat == 0 else (_flip if beat == 1 else _followup)

func render(dt: float, render_at: Vector3) -> void:
	var hero = body.hero
	var crawling := not _run_clip.begins_with("wall_run_")
	var front := -normal if crawling else tangent
	var up := UP if crawling else (normal * .81 + UP.slide(front) * .62).normalized()
	var right := up.cross(front).normalized()
	var basis := Basis(right, front.cross(right), front)
	var pickup := smoothstep(0.0, .17, age)
	_pose_basis = _pose_basis.slerp(basis, 1.0 - exp(-dt * 24.0))
	hero.global_transform = Transform3D(Basis(_from_orientation).slerp(_pose_basis, pickup), render_at)
	# Fit the closest animated sole to the wall plane. Keep the capsule upright and
	# collision-safe while the visible body leans out over the street.
	if not is_instance_valid(_pose_rig) or _pose_rig != hero.rig:
		_pose_rig = hero.rig
		_bound.clear()
		lookout_digits.clear()
		for side in ["Left","Right"]:
			for digit in ["Thumb","Index","Middle","Ring","Pinky"]:
				for segment in range(1,4):
					var joint:int=hero.bone(side+"Hand"+digit+str(segment))
					if joint>=0:lookout_digits.append(joint)
		_foot_ids.clear()
		for name: String in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
			_foot_ids.append(hero.bone(name))
	_update_rest(hero,dt,pickup)
	var lowest := INF
	for bone in _foot_ids:
		if bone < 0:
			continue
		var foot: Vector3 = hero.rig.to_global(hero.rig.get_bone_global_pose(bone).origin)
		lowest = minf(lowest, (foot - wall_point).dot(normal))
	if not is_inf(lowest):
		_pose_offset = normal * clampf(.045 - lowest, -.28, 1.05) * pickup
		hero.global_position += _pose_offset
	if rest_weight > .001:
		var blend:=smoothstep(0.,1.,lookout)
		if blend<1.:
			for side in ["Left","Right"]:
				_touch(hero,side,rest_weight*(1.-blend),false)
		if blend>.001:_touch(hero,"Right" if facing_side>0 else "Left",blend*pickup,true)

func carry_pose(dt: float) -> void:
	if _pose_offset.length_squared() > .0001:
		_pose_offset *= exp(-37.0 * dt)
		body.hero.global_position += _pose_offset
	else:
		_pose_offset = Vector3.ZERO

# Sample the catalog poses only at rest. Wall0 is the menu beam hold
# baked in wall space, including the raised knee and the trailing leg.
const RESTS := ["Wall143","Wall59","Wall117","Wall263",""]
var _bound := {}
var rest_index := -1
var rest_weight := 0.
var rest_age := 0.
var lookout := 0.
var facing_side := 1.
var pin := Vector3.INF
var lookout_digits := PackedInt32Array()

func _blend_hold(hero, name:String, mirrored:bool, weight:float):
	if name.is_empty() or weight<.001:return
	var key:=name+str(mirrored)
	var rig:Skeleton3D=hero.rig
	if not _bound.has(key):
		if not Hero.infinity_bank:Hero.infinity_bank=load("res://infinity_air.res")
		if not Hero.infinity_bank or not Hero.infinity_bank.has_animation(name):return
		var src:Animation=Hero.infinity_bank.get_animation(name)
		var clip:=Hero.VenomMotion.retarget_span(hero,src,Vector3(0,src.length,src.length),mirrored)
		var ids:=PackedInt32Array()
		for t in clip.get_track_count():
			ids.append(rig.find_bone(clip.track_get_path(t).get_subname(0)))
		_bound[key]=[clip,ids]
	var anim:Animation=_bound[key][0]
	var joints:PackedInt32Array=_bound[key][1]
	var time:=fposmod(rest_age,anim.length)
	for t in joints.size():
		var j:=joints[t]
		if j<0:continue
		var original:=rig.get_bone_pose_rotation(j)
		if not hero._open_digits.has(j):hero._open_digits[j]=original
		rig.set_bone_pose_rotation(j,original.slerp(anim.rotation_track_interpolate(t,time),weight))

func _update_rest(hero,dt:float,pickup:float):
	var resting:bool=_run_clip=="wall_cling" and speed<.26 and not hero.awaiting_bank
	if resting and rest_age==0.:rest_index=(rest_index+1)%RESTS.size()
	rest_weight=move_toward(rest_weight,float(resting),dt*(4. if resting else 7.))
	if rest_weight<=0.:
		rest_age=0.
		lookout=0.
		pin=Vector3.INF
		return
	rest_age+=dt
	var view:float=body.look.dot(UP.cross(-normal))
	if lookout<=.001:
		facing_side=signf(view)
		pin=Vector3.INF
	var target:=smoothstep(.34,.79,absf(view)) if resting and facing_side*view>0. else 0.
	lookout=move_toward(lookout,target,dt*(3.6 if target>lookout else 7.))
	var w:=smoothstep(0.,1.,lookout)
	for j in lookout_digits:
		if not hero._open_digits.has(j):hero._open_digits[j]=hero.rig.get_bone_pose_rotation(j)
	if w<1.:_blend_hold(hero,RESTS[rest_index],false,smoothstep(0.,1.,rest_weight)*pickup)
	_blend_hold(hero,"Wall0",facing_side>0.,w*pickup)
	# Turn the whole beam stance onto the facade. This keeps every leg
	# angle intact while bringing the trailing boot clear of the wall.
	var hip:Vector3=hero.rig.to_global(hero.joint_position(hero.hips))
	var pitch:=lerpf(.16 if rest_index==0 else .0,.26,w)*rest_weight*pickup
	var yaw:=facing_side*.55*w*pickup
	var turn:=Basis(UP.cross(-normal),pitch)*Basis(UP,yaw)
	hero.global_basis=turn*hero.global_basis
	hero.global_position+=hip-hero.rig.to_global(hero.joint_position(hero.hips))

func _touch(hero,side:String,weight:float,locked:bool):
	if weight<.001:return
	var rig:Skeleton3D=hero.rig
	var left:=side=="Left"
	var arm:int=hero.bone(side+"Arm")
	var elbow:int=hero.bone(side+"ForeArm")
	var wrist:int=hero.bone(side+"Hand")
	if mini(arm,mini(elbow,wrist))<0:return
	var a:=rig.to_global(hero.joint_position(arm))
	var e:=rig.to_global(hero.joint_position(elbow))
	var h:=rig.to_global(hero.joint_position(wrist))
	var lateral:=UP.cross(-normal)*(1. if left else -1.)
	var reach:float=(a.distance_to(e)+e.distance_to(h))*.974
	var gap:=normal.dot(a-wall_point)
	var depth:=.075 if locked else .062
	var radius:=sqrt(maxf(0.,reach*reach-pow(gap-depth,2)))
	var offset:Vector3=(h-a).slide(normal)
	if offset.length()<.1:offset=UP*.18+lateral*.12
	var goal:=a+normal*(depth-gap)+offset.limit_length(radius)
	if locked:
		if not pin.is_finite() or weight<.999:pin=goal
		goal=pin
	var local:=rig.global_basis.orthonormalized().transposed()
	hero.align_grip(left,goal,1.,weight/.95,true,local*(e-a).normalized())
	var stem:=side+"Hand"
	if mini(hero.bone(stem+"Middle1"),mini(hero.bone(stem+"Pinky1"),hero.bone(stem+"Index1")))<0:return
	var palm:Vector3=local*(-normal)
	var forward:Vector3=local*(UP+lateral*.30).normalized()
	var ray:Vector3=(forward+palm*.25).normalized()
	var start:=rig.get_bone_global_pose(wrist).basis.orthonormalized()
	hero.set_joint_basis(wrist,start.slerp(hero.hand_frame(side,ray,palm),weight))
	# Fan the fingers and arch the distal joints down to the wall plane.
	var across:=palm.cross(forward)*(1. if left else -1.)
	var fan:=[.34,.04,-.23,-.52,1.35]
	var finger:=0
	for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
		var line:Vector3=(forward+across*float(fan[finger])).normalized()
		finger+=1
		var chain:=PackedInt32Array()
		for n in range(1,5):
			var j:int=hero.bone(stem+digit+str(n))
			if j<0:break
			chain.append(j)
		for n in range(chain.size()-1):
			var joint:=chain[n]
			var at:=rig.to_global(hero.joint_position(joint))
			var child:=chain[n+1]
			var length:=at.distance_to(rig.to_global(hero.joint_position(child)))
			var remaining:=chain.size()-1-n
			var delta:=normal.dot(at-wall_point)-.007
			var pitch:=clampf(delta/maxf(.0001,length*remaining)*(.48 if remaining==3 else (.77 if remaining==2 else 1.)),-.5,.97)
			hero.aim_joint(joint,hero.limb_direction(joint,child),line*sqrt(1.-pitch*pitch)+palm*pitch,weight)
