extends RefCounted

const Street = preload("res://street.gd")
const Access = preload("res://surface_traversal.gd")
const Hero = preload("res://hero_pose.gd")
const Arc = preload("res://swing_profile.gd")
const HEIGHT := Vector3.UP * 1.21
const ZIP_RANGE := 145.0
const POINT_RANGE := 125.0
const ZIP_RECOVERY := .27
const ZIP_PROPS := {
	"water_tank": "Water tower", "balcony": "Balcony", "fire_escape": "Fire escape",
	"rooftop_equipment": "Rooftop equipment", "equipment": "Equipment", "crane": "Crane",
	"worksite": "Construction", "civic": "Fixture", "streetlight": "Lamppost", "lighthouse": "Lighthouse",
	"bus_shelter": "Bus shelter", "barrier": "Barrier", "bollard": "Bollard", "bench": "Bench",
	"planter": "Planter", "movable_planter": "Planter", "crate": "Crate", "loose_crate": "Crate",
	"vehicle": "Vehicle", "boat": "Boat", "hydrant": "Hydrant",
}

enum Result { PULLING, LAUNCHED, BLOCKED, RELEASED }

var targets: Array[Dictionary] = []
var target: Dictionary = {}
var portal: Node3D
var zip_candidate: Dictionary = {}
var zip_target: Dictionary = {}
var caption := ""
var clip := ""
var rate := 1.0
var pose_time := 0.0
var corner_time := 0.0
var corner_heading := Vector3.ZERO
var _corner_entry := Vector3.ZERO
var _corner_point := Vector3.ZERO
var duck_weight := 0.0
var hand_lock := 0.0
var cast_left := false
var move_power := 0.0
var move_direction := Vector3.ZERO
var point_contacts := 0

var _body: CharacterBody3D
var _city: Street
var _access: Access
var _hero: Hero
var _camera: Camera3D
var _target_time := 0.0
var _zip_ready := true
var _zip_age := 0.0
var _zip_flight := .10
var _zip_span := .2
var _zip_velocity := Vector3.ZERO
var _zip_contact := KinematicCollision3D.new()
var _zip_wall_normal := Vector3.ZERO
var _zip_wall_weight := 0.0
var _zip_down := 0.0
var _zip_draw_clip := ""
var _zip_carry_clip := ""
var _zip_exit_clip := ""
var _zip_exit_point := Vector3.INF
var _route := PackedVector3Array()
var _next := 0
var _needs_tuck := false
var _pull_speed := 0.0
var _pull_entry := 0.0
var _pull_elapsed := 0.0
var _pull_length := 0.0
var _arrival_span := 0.0
var _pull_traveled := 0.0
var _plant_left := 0.0
var _plant_span := 0.0
var _launch := Vector3.ZERO
var _hurdle := PackedVector3Array()
var _vault_time := 0.0
var _vault_span := 0.0
var _desired := Vector3.ZERO
var _spring_speed := 0.0
var _spring_rise := 0.0
var _approach_heading := Vector3.FORWARD
var _launch_clip := ""
var _plant_clip := ""
var _spring_active := false
var _lamp_scan := 0.0
var _lamp: Dictionary = {}
var _duck_clip := ""
var _duck_rate := 1.0

func _init(body: CharacterBody3D, city: Street, access: Access, hero: Hero, camera: Camera3D) -> void:
	_body = body
	_city = city
	_access = access
	_hero = hero
	_camera = camera

func reset() -> void:
	targets.clear()
	zip_candidate = {}
	target = {}
	_route.clear()
	_hurdle.clear()
	_vault_span = 0.0
	_needs_tuck = false
	_plant_left = 0.0
	_target_time = 0.0
	_clear_zip()
	pose_time = 0.0
	corner_time = 0.0
	duck_weight = 0.0
	_spring_active = false
	_lamp = {}
	_lamp_scan = 0.0
	_zip_ready = true
	hand_lock = 0.0

func tick(dt: float) -> void:
	pose_time = maxf(0.0, pose_time - dt)
	corner_time = maxf(0.0, corner_time - dt)
	_target_time -= dt
	_lamp_scan -= dt
	# Keep the two keycaps on one live anchor between aim scans.
	if zip_candidate.has("air"):
		var aircraft: AnimatableBody3D = zip_candidate.body.get_ref()
		if not aircraft or not aircraft.collision_layer:
			zip_candidate = {}
			if targets and targets[0].has("air"): targets.pop_front()
			_target_time = 0.
		else:
			zip_candidate.point = aircraft.to_global(zip_candidate.local)
			if targets and targets[0].has("air"):
				targets[0].edge = zip_candidate.point
				targets[0].point = zip_candidate.point
				zip_candidate.launch_point = zip_candidate.point

func settled() -> void:
	_zip_ready = true
	if not pulling():
		pose_time = 0.0
		_spring_active = false
		_clear_zip()

func caught_swing() -> void:
	_spring_active = false
	corner_time = 0.0
	_zip_ready = true
	pose_time = 0.0
	_clear_zip()

func refresh_targets(force := false) -> void:
	if (_target_time > 0.0 and not force) or pulling() or zipping():
		return
	var eye := _camera.global_position
	var looking := -_camera.global_basis.z
	if is_instance_valid(portal):
		var ray := portal.global_position - eye
		# Acquire within 38 degrees, hold to 48 while the swing camera banks.
		var threshold := .67 if zip_candidate.has("portal") else .78
		if ray.normalized().dot(looking) > threshold and _camera.is_position_in_frustum(portal.global_position) and _zip_line_clear(eye,portal.global_position,portal):
			var option := _zip_option(portal,portal.global_position,"Portal")
			if not option.is_empty():
				option.portal = true
				zip_candidate = option
				targets.clear()
				_target_time = .045
				return
	var samples := _access.scan_web_surfaces(eye, looking, _camera.global_basis.x, ZIP_RANGE + 10.0)
	targets = _access.point_launch_targets(eye, looking, samples, POINT_RANGE)
	zip_candidate = _air_target(eye, looking)
	if zip_candidate.is_empty():
		zip_candidate = _pick_zip(eye, looking, samples)
	elif _body.global_position.distance_to(zip_candidate.point) <= POINT_RANGE:
		var moving := zip_candidate.duplicate()
		moving.edge = moving.point
		zip_candidate.launch_point = moving.point
		targets.push_front(moving)
	if zip_candidate.is_empty() and absf(looking.y) < .62:
		zip_candidate = _street_line(looking.slide(Vector3.UP).normalized())
	_target_time = .22 if _city.browser_city else .15

# A reticle hit wins over nearby roofs. Small craft get a narrow aim assist.
# Recast from the wrist so a roof between player and camera cannot be bypassed.
func _air_target(eye: Vector3, aim: Vector3) -> Dictionary:
	var traffic := _city.air_traffic
	if not traffic: return {}
	var sight := _city.hit(eye, eye + aim * 180.)
	var craft := sight.get("collider") as Node3D
	var center: Vector3
	if craft and craft.get_meta("semantic_kind","") == "aircraft":
		center = sight.position - sight.normal * .1
	else:
		craft = null
		var best := .996
		for flight in traffic.flights:
			if not flight.hull: continue
			var diff := flight.hull.global_position - eye
			if diff.length_squared() > 180.*180.: continue
			var alignment := diff.normalized().dot(aim)
			if alignment > best:
				best = alignment
				craft = flight.rig
				center = flight.hull.global_position
	if not craft: return {}
	var wrist := _body.global_position + HEIGHT
	var hit := _city.hit(wrist, center)
	if hit.get("collider") != craft: return {}
	var pin: Vector3 = hit.position + hit.normal * .05
	var pick := _zip_option(craft, pin, craft.get_meta("vehicle_label","Aircraft"))
	if pick.is_empty(): return {}
	pick.air = true
	pick.normal_local = craft.global_basis.inverse() * hit.normal
	return pick

func _pick_zip(eye: Vector3, aim: Vector3, samples: Array[Dictionary]) -> Dictionary:
	var best := {}
	var best_score := INF
	for hit: Dictionary in samples:
		var body := hit.collider as Node3D
		if not is_instance_valid(body) or body.get_meta("rideable_vehicle", false):
			continue
		var label: String = ZIP_PROPS.get(body.get_meta("semantic_kind", ""), "")
		# Threadable tanks use a shared roof collider category.
		if label.is_empty() and str(body.get_meta("semantic_id","")).begins_with("thread/tank/"):
			label = "Water tower"
		if label.is_empty():
			label = _access.zip_rail_label(hit, hit.aim)
		if label.is_empty() and hit.normal.y >= .56 and (
				body.get_meta("roof", false) or (hit.aim.y < -.32 and body.get_meta("semantic_kind", "") == "building")):
			label = "Rooftop"
		if label.is_empty():
			continue
		var point: Vector3 = hit.position + Vector3(hit.normal) * .028
		var score := _aim_cost(eye, aim, point) + (.075 if label == "Rooftop" else (-.042 if label == "Water tower" else 0.0))
		if score >= best_score:
			continue
		var target_pick := _zip_option(body, point, label)
		if not target_pick.is_empty():
			best_score = score
			best = target_pick
	for ledge in targets:
		var body: Node3D = ledge.body.get_ref()
		if not is_instance_valid(body):
			continue
		var point: Vector3 = ledge.edge
		var score := _aim_cost(eye, aim, point) - .012
		if score >= best_score:
			continue
		var target_pick := _zip_option(body, point, ledge.label, ledge)
		if not target_pick.is_empty():
			best_score = score
			best = target_pick
	if not best.is_empty() and not Vector3(best.launch_point).is_finite():
		for ledge in targets:
			if best.body.get_ref() == ledge.body.get_ref() and Vector3(best.point).distance_squared_to(ledge.edge) < 1.8 ** 2:
				best.launch_point = ledge.point
				break
	return best

# Between buildings the web can catch either side of the street. The
# attachment and the direction of the boost are deliberately independent.
func _street_line(course: Vector3) -> Dictionary:
	var wrist := _body.global_position + HEIGHT
	var right := course.cross(Vector3.UP)
	var side := -1. if _hero.web_left else 1.
	for spread: float in [.34, -.34, .69, -.69, 1.16, -1.16]:
		var ray := (course + right*spread*side + Vector3.UP*.31).normalized()
		var hit := _city.hit(wrist, wrist+ray*ZIP_RANGE, Street.WALL_LAYER)
		if hit.is_empty() or absf(hit.normal.y) > .45: continue
		var pick := _zip_option(hit.collider,hit.position+hit.normal*.045,"Facade")
		if not pick.is_empty(): return pick
	return {}

func _aim_cost(eye: Vector3, aim: Vector3, point: Vector3) -> float:
	var offset := point - eye
	return (1.0 - offset.normalized().dot(aim)) * 18.0 + offset.length() * .0008

func _zip_option(body: Node3D, point: Vector3, label: String, ledge := {}) -> Dictionary:
	var origin := _body.global_position + HEIGHT
	var distance := origin.distance_to(point)
	if (distance < 4.2 and body != portal) or distance > ZIP_RANGE or not _zip_line_clear(origin, point, body):
		return {}
	return {"point": point, "body": weakref(body), "label": label, "local": body.to_local(point),
		"launch_point": ledge.get("point", Vector3.INF)}

func _zip_line_clear(from: Vector3, pin: Vector3, body: Node3D) -> bool:
	var hit := _city.hit(from, pin)
	return hit.is_empty() or (hit.collider == body and hit.position.distance_squared_to(pin) < .23)

func pulling() -> bool:
	return not target.is_empty()

func select_point() -> Dictionary:
	if pulling():
		return {}
	# The prompt and the launch use the same selected point.
	for candidate in targets:
		var support: Object = candidate.body.get_ref()
		if not is_instance_valid(support) or _camera.is_position_behind(candidate.point):
			continue
		var visible := _camera.get_viewport().get_visible_rect()
		var distance := (_camera.unproject_position(candidate.point) - visible.get_center()).length()
		if distance <= minf(visible.size.x, visible.size.y) * .32:
			return candidate
	return {}

func begin_point(candidate: Dictionary, aim: Vector3, entry: Vector3) -> bool:
	var air := candidate.has("air")
	if candidate.is_empty() or (not air and not _access.point_support_valid(candidate)):
		return false
	var route: Dictionary
	if air:
		var craft: Node3D = candidate.body.get_ref()
		if not craft or not craft.collision_layer: return false
		candidate.edge = craft.to_global(candidate.local)
		if not _zip_line_clear(_body.global_position + HEIGHT,candidate.edge,craft): return false
		route = {"in":PackedVector3Array([_body.global_position,candidate.edge-HEIGHT])}
	else:
		route = _access.point_launch_path(candidate)
	if route.is_empty():
		return false
	target = candidate
	corner_time = 0.0
	targets.clear()
	_needs_tuck = route.get("tucked", false)
	_route = _access.soften_point_path(route["in"], _needs_tuck)
	_access.set_web_tuck(_needs_tuck)
	_next = 1
	_pull_elapsed = 0.0
	_pull_traveled = 0.0
	_pull_length = 0.0
	for index in range(1, _route.size()):
		_pull_length += _route[index - 1].distance_to(_route[index])
	_plant_left = 0.0
	var speed := entry.slide(Vector3.UP).length()
	var power := smoothstep(4.0, 49.0, speed)
	move_power = power
	_pull_entry = speed
	move_direction = (Vector3(candidate.edge) - _body.global_position).slide(Vector3.UP).normalized()
	var cross_body := move_direction.dot(_hero.global_basis.x.normalized())
	cast_left = cross_body > .12 or (_hero.web_left and absf(cross_body) < .12)
	_spring_active = false
	_arrival_span = minf(_pull_length * .32, lerpf(2.2, 5.0, power))
	_pull_speed = minf(68.0, maxf(40.0 + speed * .31 + minf(_pull_length * .10, 8.0), speed * .87))
	var intended := aim.slide(Vector3.UP).normalized()
	_approach_heading = move_direction if not move_direction.is_zero_approx() else intended
	if intended.is_zero_approx():
		intended = _approach_heading if not _approach_heading.is_zero_approx() else -_camera.global_basis.z.slide(Vector3.UP).normalized()
	_desired = intended
	var up_speed := lerpf(10.8, 16.5, power) + minf(4.0, maxf(0.0, entry.y) * .23)
	var exit_speed := minf(50.0, 23.0 + speed * .36)
	_spring_speed = exit_speed
	_spring_rise = up_speed
	if not air and not _plan_departure():
		_end_point()
		return false
	_hero.begin_venom_route("point",cast_left)
	_hero.takes.air.point_alt=not _hero.takes.air.point_alt
	# A single airborne take is retimed to the distance, including long pulls.
	# A short catch has no time for a full rotation.
	clip = reel_motion(_pull_length,power)
	_plant_clip = "point_coil_vault" if not _hurdle.is_empty() else "point_coil_load"
	_plant_span = lerpf(.165, .115, power)

	caption = "Point launch · " + str(candidate.label).to_lower()
	rate = lerpf(1.36, 1.78, power)
	hand_lock = 0.0
	_clear_zip()
	pose_time = 0.0
	return true

func cancel_point() -> void:
	if not pulling(): return
	_end_point()
	pose_time = 0.
	zip_candidate = {}
	_target_time = 0.

# Chase a body-local grip. Push away along the available tangent on contact,
# including underside catches where a vertical roof launch would hit the hull.
func _reel_aircraft(dt: float, steer: Vector3) -> int:
	var craft: AnimatableBody3D = target.body.get_ref()
	var pin := craft.to_global(target.local)
	var wrist := _body.global_position + HEIGHT
	if not craft.collision_layer or _pull_elapsed > 4. or not _zip_line_clear(wrist,pin,craft):
		cancel_point()
		return Result.BLOCKED
	var carry := ((pin - Vector3(target.edge))/dt).limit_length(38.)
	target.edge = pin
	target.point = pin
	_pull_elapsed += dt
	var delta := pin - wrist
	var normal: Vector3 = craft.global_basis * target.normal_local
	var pace := lerpf(_pull_speed*.68, _pull_speed, smoothstep(0.,.11,_pull_elapsed))
	var step := delta.limit_length(pace*dt)
	var contact := _body.move_and_collide(step,false,.009)
	if contact and contact.get_collider() != craft:
		_body.velocity = _body.velocity.slide(contact.get_normal())
		cancel_point()
		return Result.BLOCKED
	_pull_traveled += step.length()
	_pull_length = _pull_traveled + maxf(0.,delta.length()-step.length())
	hand_lock = smoothstep(.02,.11,_pull_elapsed)
	if not contact and delta.length() > step.length()+.42:
		_body.velocity = step/dt
		return Result.PULLING
	if contact: normal = contact.get_normal()
	var heading := steer.normalized() if not steer.is_zero_approx() else _desired
	var tangent := (heading*_spring_speed + Vector3.UP*_spring_rise).slide(normal)
	if tangent.length() < 5.: tangent = _camera.global_basis.x.slide(normal)*_spring_speed
	_launch = tangent + normal*10. + carry
	_launch_clip = "point_spring_wall"
	point_contacts += 1
	_zip_ready = true
	return _launch_from_point()

func follow_point(dt: float, steer := Vector3.ZERO) -> int:
	if not is_instance_valid(target.body.get_ref()):
		_end_point()
		return Result.BLOCKED
	if target.has("air"): return _reel_aircraft(dt, steer)
	if hurdling():
		return _advance_hurdle(dt)
	if not steer.is_zero_approx():
		_desired = steer.normalized()
	if _plant_left > 0.0:
		_plant_left -= dt
		if _plant_left > 0.0:
			return Result.PULLING
		if not _access.point_support_valid(target):
			_end_point()
			return Result.BLOCKED
		# Obstacles and stick input can change during the pull.
		if not _plan_departure():
			return _blocked_exit()
		_launch_clip = "point_spring_stride" if move_power > .57 else "point_spring_step"
		if not _hurdle.is_empty():
			_launch_clip = "point_spring_wall"
			_vault_time = 0.
			_vault_span = lerpf(.205, .145, move_power)
			_access.set_web_tuck(true)
			clip = "point_coil_vault"
			caption = "Hurdle"
			return _advance_hurdle(dt)
		return _launch_from_point()

	_pull_elapsed += dt
	var at := _body.global_position
	var first_speed := clampf(_pull_entry, .60 * _pull_speed, _pull_speed)
	var pace := lerpf(first_speed, _pull_speed, smoothstep(0.0, .09, _pull_elapsed))
	var near := 1.0 - smoothstep(.0, _arrival_span, _pull_length - _pull_traveled)
	pace = lerpf(pace, 7.0 + pace * .23, near)
	hand_lock = smoothstep(.024, .12, _pull_elapsed) * (1.0 - near)
	var remaining := pace * dt
	while remaining > .001 and _next < _route.size():
		var offset := _route[_next] - _body.global_position
		var step := offset.limit_length(remaining)
		if step.length_squared() > .000001 and _body.move_and_collide(step, false, .009):
			_body.velocity = (_body.global_position - at) / dt
			_end_point()
			return Result.BLOCKED
		var length := step.length()
		remaining -= length
		_pull_traveled += length
		if offset.length_squared() < .000001 or _body.global_position.distance_squared_to(_route[_next]) < .000004:
			_next += 1
	_body.velocity = (_body.global_position - at) / dt
	if _next == _route.size():
		if not _access.point_support_valid(target):
			_end_point()
			return Result.BLOCKED
		_body.velocity = Vector3.ZERO
		_plant_left = _plant_span
		_zip_ready = true
		point_contacts += 1
		clip = _plant_clip
		rate = 1.0
		caption = "Point launch"
		hand_lock = 0.0
	return Result.PULLING

func approach_phase() -> float:
	if not pulling() or planting() or hurdling():
		return -1.0
	return clampf(_pull_traveled / maxf(.1, _pull_length), 0.0, .97)

func planting() -> bool:
	return _plant_left > 0.0

func plant_phase() -> float:
	return clampf(1.0 - _plant_left / _plant_span, 0.0, 1.0)

func steering() -> Vector3:
	var direction := _launch.slide(Vector3.UP).normalized()
	return _approach_heading if direction.is_zero_approx() else direction

func point_facing() -> Vector3:
	var exit := steering()
	if _approach_heading.is_zero_approx():
		return exit
	var blend := 1.0 if planting() or hurdling() else smoothstep(.58, .99, approach_phase())
	return _approach_heading.rotated(Vector3.UP, _approach_heading.signed_angle_to(exit, Vector3.UP) * blend)

func _plan_departure() -> bool:
	_hurdle.clear()
	var start: Vector3 = target.stand
	var outward: Vector3 = target.outward
	var rail: bool = _needs_tuck or target.label in ["Balcony", "Fire Escape", "Terrace"]
	var up := Vector3.UP * _spring_rise
	_launch = _desired * _spring_speed + up
	if not rail and _access.spring_clear(start, _launch, Arc.AIR_GRAVITY):
		return true
	# Get the head past the projecting slab before standing up. Prefer a
	# diagonal down the frontage to a reversal directly back at the camera.
	var side := Vector3.UP.cross(outward)
	if side.dot(_desired) < 0.: side = -side
	var options: Array[Vector3] = []
	if not rail or _desired.dot(outward) > .35:
		options.append(_desired)
	options.append_array([(outward*.68+side*.74).normalized(),
		(outward*.68-side*.74).normalized(),outward])
	for direction in options:
		# Include the inset from our foot plant to the actual edge.
		var inset := maxf(0.,(Vector3(target.edge)-start).dot(outward))
		var clearance := minf(1.25,inset/maxf(.45,direction.dot(outward)))
		for reach: float in [1.55+clearance, 2.55+clearance]:
			var crest := start + direction * reach * .51 + Vector3.UP * (.18 if rail else .63)
			var end := start + direction * reach + Vector3.UP * (.27 if rail else .72)
			var impulse := direction * _spring_speed + up
			if _access.hurdle_clear(start,crest,end) and _access.spring_clear(end,impulse,Arc.AIR_GRAVITY):
				_hurdle = PackedVector3Array([start,crest,end])
				_launch = impulse
				return true
	return false

func hurdling() -> bool:
	return _vault_span > 0.

func hurdle_phase() -> float:
	return clampf(_vault_time / _vault_span, 0., 1.) if hurdling() else 0.

func _advance_hurdle(dt: float) -> int:
	_vault_time += dt
	var t := hurdle_phase()
	var segment := 0 if t < .5 else 1
	var to := _hurdle[segment].lerp(_hurdle[segment+1], t*2.-segment)
	var step := to - _body.global_position
	if not step.is_zero_approx() and _body.move_and_collide(step,false,.009):
		return _blocked_exit()
	_body.velocity = step/dt
	if t < 1.: return Result.PULLING
	if not _access.spring_clear(_body.global_position,_launch,Arc.AIR_GRAVITY):
		return _blocked_exit()
	return _launch_from_point()

func _blocked_exit() -> int:
	_body.velocity = Vector3.ZERO
	_end_point()
	return Result.BLOCKED

func launch_contact(direction:Vector3, speed:float, carry:Vector3) -> void:
	move_power=smoothstep(4.,60.,speed)
	cast_left=false
	_launch_clip="point_spring_stride" if move_power>.57 else "point_spring_step"
	_launch=direction*minf(50.,23.+speed*.36)+Vector3.UP*lerpf(10.8,16.5,move_power)+carry
	_launch_from_point()

func _launch_from_point() -> int:
	_body.velocity = _launch
	_end_point()
	caption = "Point launch"
	clip = _launch_clip
	rate = lerpf(.96, 1.39, move_power)
	pose_time = Hero.AIR_SEGMENTS[clip].z / rate
	_spring_active = true
	return Result.LAUNCHED

func _end_point() -> void:
	_access.set_web_tuck(false)
	target = {}
	_route.clear()
	_hurdle.clear()
	_vault_span = 0.0
	_plant_left = 0.0
	hand_lock = 0.0
	_target_time = .16

func can_zip() -> bool:
	if zip_candidate.has("portal") and is_instance_valid(portal):
		return not pulling() and not zipping()
	return (_zip_ready and not pulling() and not zipping() and not zip_candidate.is_empty()
		and not (_zip_exit_point.is_finite() and pose_time > 0.0))

func try_gate(gate:Node3D,entry:Vector3,near_ground:bool)->bool:
	portal=gate
	zip_candidate=_zip_option(gate,gate.global_position,"Portal")
	if not zip_candidate.is_empty():zip_candidate.portal=true
	var started := not zip_candidate.is_empty() and try_zip(entry,near_ground)
	clear_portal()
	return started

func try_zip(entry: Vector3, near_ground := false, command := Vector3.ZERO) -> bool:
	if not zip_candidate.has("portal") and not zip_candidate.has("air") and not command.is_zero_approx() and (zip_candidate.is_empty() or
			command.dot((Vector3(zip_candidate.point)-_body.global_position).normalized()) < .25):
		var line := _street_line(command)
		if line.is_empty(): return false
		zip_candidate = line
	if not can_zip():
		return false
	var locked := zip_candidate
	var body: Node3D = locked.body.get_ref()
	if locked.has("air") and is_instance_valid(body): locked.point = body.to_global(locked.local)
	if not is_instance_valid(body) or not _zip_line_clear(_body.global_position + HEIGHT, locked.point, body):
		return false
	_zip_ready = false
	corner_time = 0.0
	_spring_active = false
	zip_target = locked
	_access.set_web_tuck(false)
	duck_weight = 0.0
	_lamp = {}
	zip_candidate = {}
	targets.clear()
	_zip_exit_point = Vector3.INF
	_zip_age = 0.0
	var incoming := entry.slide(Vector3.UP)
	var speed := incoming.length()
	move_power = smoothstep(5.0, 68.0, speed)
	var to_anchor := Vector3(locked.point) - _body.global_position - HEIGHT
	var direction := to_anchor.normalized()
	var distance := to_anchor.length()
	# Capture the movement input at cast time. A sky-high side attachment
	# should carry the rider down the avenue without pulling up the wall.
	var look := -_camera.global_basis.z
	var aimed := look.slide(Vector3.UP).normalized()
	var directed := not command.is_zero_approx()
	move_direction = command if directed else aimed
	if move_direction.is_zero_approx():
		move_direction = direction.slide(Vector3.UP).normalized()
	var course := incoming.normalized() if speed > 5. else move_direction
	var angle := move_direction.signed_angle_to(course,Vector3.UP)
	var carry := lerpf(.18,.43,smoothstep(5.,63.,speed)) * (.54 if directed else 1.)
	var heading := move_direction.rotated(Vector3.UP,clampf(angle,-1.32,1.32)*carry)
	var long_pull := smoothstep(28.,137.,distance)
	var pace := minf(Arc.MAX_SPEED,maxf(37.+speed*.22+13.*long_pull,speed*.99+1.6))
	var lift := clampf(3.7+entry.y*.17,2.7,7.)
	var elevation := lift/pace
	# Retain deliberate roof dives and clearance over a sighted parapet.
	if locked.label != "Facade" and move_direction.dot(direction.slide(Vector3.UP).normalized()) > .72:
		if look.y < -.32:
			elevation = maxf(-.96,look.y)
		elif direction.y > .04 and (look.y > .07 or Vector3(locked.launch_point).is_finite()):
			elevation = maxf(elevation,minf(.72,direction.y+.27*smoothstep(.03,.22,direction.y)))
	_zip_down = smoothstep(.12,.78,-elevation)
	_zip_velocity = (heading*sqrt(1.-elevation*elevation) + Vector3.UP*elevation)*pace
	if locked.has("air"): _zip_velocity = direction*pace
	_zip_wall_normal = Vector3.ZERO
	_zip_wall_weight = 0.0
	if near_ground and not _body.test_move(_body.global_transform, Vector3.UP * .45, null, .009):
		_body.velocity.y = maxf(4.2, _body.velocity.y)
	var across := direction.dot(_hero.global_basis.x.normalized())
	cast_left = across > .14 or (absf(across) <= .14 and not _hero.web_left)
	var bend := smoothstep(.12, 1.3, absf(angle))
	_zip_flight = clampf(distance / 515.0, .058, .140)
	_zip_span = minf(lerpf(.33,.26,move_power),.294+.036*smoothstep(16.,36.,distance))
	if locked.has("portal"):
		_zip_velocity = direction * maxf(51.,pace)
		_zip_span = distance / _zip_velocity.length() + .24
	_choose_zip_motions(bend, direction.y)
	rate = 1.0
	pose_time = _zip_flight + _zip_span
	caption = "Web zip · " + str(locked.label)
	hand_lock = 0.0
	return true

func _choose_zip_motions(bend: float, rise: float) -> void:
	_hero.begin_venom_route("zip",cast_left)
	_hero.takes.air.zip_alt=not _hero.takes.air.zip_alt
	# Adjacent source ranges are contiguous, including the recovery. Select
	# once for the entire cast, never reroll individual pieces mid-spin.
	if move_power > .53:
		clip = "zip_cast_quick"
		_zip_draw_clip = "zip_draw_hook"
		_zip_carry_clip = "zip_carry_bank"
		_zip_exit_clip = "zip_exit_kick"
	elif move_power > .055 or bend > .42 or rise > .62:
		clip = "zip_cast_twin"
		_zip_draw_clip = "zip_draw_hip"
		_zip_carry_clip = "zip_carry_fold"
		_zip_exit_clip = "zip_exit_open"
	else:
		clip = "zip_reach"
		_zip_draw_clip = "zip_draw_reach"
		_zip_carry_clip = "zip_carry_line"
		_zip_exit_clip = "zip_exit_fold"

func zipping() -> bool:
	return not zip_target.is_empty()

func advance_zip(dt: float) -> int:
	var body: Node3D = zip_target.body.get_ref()
	if zip_target.has("air") and is_instance_valid(body) and body.collision_layer:
		zip_target.point = body.to_global(zip_target.local)
		_zip_velocity = (Vector3(zip_target.point) - _body.global_position - HEIGHT).normalized()*_zip_velocity.length()
	var pin: Vector3 = zip_target.point
	var ahead := _body.global_position + HEIGHT
	if not is_instance_valid(body) or (zip_target.has("air") and not body.collision_layer) or body.to_global(zip_target.local).distance_squared_to(pin) > .032 or not _zip_line_clear(ahead, pin, body):
		var latched := _zip_age >= _zip_flight
		_finish_zip(latched)
		return Result.RELEASED if latched else Result.BLOCKED
	var prior := _zip_age
	_zip_age += dt
	if _zip_age < _zip_flight:
		if _zip_down < .30 and _body.velocity.y < 0.0:
			_body.velocity.y = move_toward(_body.velocity.y, 0.0, 19.0 * dt)
		hand_lock = smoothstep(0.0, _zip_flight, _zip_age) * .62
		return Result.PULLING
	var yank := _zip_age - _zip_flight
	var draw_time := minf(.185, _zip_span * .58)
	if prior < _zip_flight:
		clip = _zip_draw_clip
	elif yank >= draw_time:
		clip = _zip_carry_clip

	if yank >= _zip_span:
		_finish_zip(true)
		return Result.RELEASED

	# The cast fixes a bearing and a brief pull. The anchor does not steer
	# the rider after the yank begins or define where the zip must end.
	var response := lerpf(18.0, 8.5, move_power)
	if _zip_draw_clip == "zip_draw_reach":
		# Ease into tension, drive through the elbow pull, then coast.
		response *= .18 + 1.16 * smoothstep(.0, .090, yank)
	var motion := _body.velocity.lerp(_zip_velocity, 1.0 - exp(-response * dt))
	# Peel along a nearby wall early enough that the emergency brake does not
	# spend the incoming momentum before the rider has room to pass.
	if zip_target.has("portal"):
		# Track the aperture after cast wind-up, including sideways swing momentum.
		motion = (pin-ahead).normalized()*_zip_velocity.length()
	var lookahead := motion * .30
	var wall_weight := 0.0
	if _body.test_move(_body.global_transform, lookahead, _zip_contact, .012):
		var wall := _zip_contact.get_normal()
		if absf(wall.y) < .43 and lookahead.length_squared() > .00001:
			_zip_wall_normal = wall
			var room := clampf(_zip_contact.get_travel().dot(lookahead) / lookahead.length_squared(), 0.0, 1.0)
			wall_weight = lerpf(.42, .18, room)
	_zip_wall_weight = move_toward(_zip_wall_weight, wall_weight, dt * (10.0 if wall_weight > _zip_wall_weight else 1.1))
	if _zip_wall_weight > .0 and motion.dot(_zip_wall_normal) < .0:
		var along := motion.slide(_zip_wall_normal)
		if along.slide(Vector3.UP).length_squared() > motion.length_squared() * .22:
			var pace := motion.length()
			motion = motion.lerp(along.normalized() * pace, _zip_wall_weight).normalized() * pace
	if _body.test_move(_body.global_transform, motion * dt * 2.35, _zip_contact, .012):
		var normal := _zip_contact.get_normal()
		var balcony := _access.balcony_impact_normal(_zip_contact.get_collider(), _zip_contact.get_position(),
			_body.global_position, motion)
		# Let body contact resolve balcony spring-offs and rooftop landings.
		var settle_on_surface := not balcony.is_zero_approx() or (normal.y >= .56 and motion.y < 0.0)
		_body.velocity = motion if settle_on_surface else motion.slide(normal)
		_finish_zip(true)
		return Result.RELEASED
	_body.velocity = motion
	hand_lock = lerpf(.69, .18, smoothstep(.0, .23, yank))
	if _zip_draw_clip == "zip_draw_reach":
		hand_lock = .85 * (1. - smoothstep(.018,.141,yank))
	return Result.PULLING

func clear_portal() -> void:
	portal = null
	if zip_candidate.has("portal"):
		zip_candidate = {}
	_target_time = 0.

func cross_portal(direction: Vector3) -> void:
	if zip_target.has("portal"):
		_finish_zip(true)
		move_direction = direction
		_zip_exit_point = _body.global_position + HEIGHT
	else:
		reset()
	clear_portal()
	targets.clear()
	zip_candidate = {}

func cancel_zip() -> void:
	if zipping():
		_finish_zip(false)

func _finish_zip(released: bool) -> void:
	_zip_ready = released
	_zip_exit_point = zip_target.point if released else Vector3.INF
	zip_target = {}
	_zip_age = 0.0
	pose_time = ZIP_RECOVERY if released else 0.0
	if released:
		clip = _zip_exit_clip
	hand_lock = 0.0
	_target_time = .12

func zip_latched() -> bool:
	return zipping() and _zip_age >= _zip_flight

func _clear_zip() -> void:
	zip_target = {}
	_zip_age = 0.0
	_zip_exit_point = Vector3.INF

func zip_phase() -> float:
	if zipping():
		if _zip_age < _zip_flight:
			return .25 * _zip_age / _zip_flight
		var pull := clampf((_zip_age - _zip_flight) / _zip_span, 0.0, 1.0)
		return lerpf(.25, .74, pull)
	if _zip_exit_point.is_finite() and pose_time > 0.0:
		return lerpf(.74, 1.0, 1.0 - pose_time / ZIP_RECOVERY)
	return -1.0

func zip_camera_lift() -> float:
	var beat := zip_phase()
	return _zip_down * smoothstep(.0, .32, beat) * (1.0 - smoothstep(.62, 1.0, beat))

func zip_clip_phase() -> float:
	var phase := zip_phase()
	if phase < .25:
		return clampf(phase / .25, 0.0, 1.0)
	if phase < .74:
		var yank := maxf(0.0, _zip_age - _zip_flight)
		var draw_time := minf(.185, _zip_span * .58)
		if clip == _zip_draw_clip:
			return clampf(yank / draw_time, 0.0, 1.0)
		return clampf((yank - draw_time) / (_zip_span - draw_time), 0.0, 1.)
	return (phase - .74) / .26

func springing() -> bool:
	return _spring_active and pose_time > 0.0

func line_point() -> Vector3:
	if pulling() and not planting() and not hurdling():
		return target.edge
	if zipping():
		return zip_target.point
	return _zip_exit_point

func line_fraction() -> float:
	if pulling():
		return smoothstep(0.0, .11, _pull_elapsed) * (1.0 - smoothstep(.84, 1.0, approach_phase()))
	if zipping():
		return clampf(_zip_age / _zip_flight, 0.0, 1.0)
	return smoothstep(0.0, ZIP_RECOVERY * .33, maxf(0.0, pose_time - ZIP_RECOVERY * .67)) if _zip_exit_point.is_finite() else 0.0

func corner_pick(direction: Vector3, side: float, speed: float) -> Dictionary:
	if corner_time > 0.0 or speed < 7.0:
		return {}
	var from := _body.global_position + HEIGHT
	var right := direction.cross(Vector3.UP) * signf(side)
	var step_size := clampf(1.0 + speed * .10, 2.7, 6.0)
	var start := from + Vector3.UP * lerpf(4.4, 7.4, smoothstep(8.0, 46.0, speed))
	var seen := false
	var last: Dictionary = {}
	var approach := start
	for index in 9:
		var probe := start + direction * (float(index) * step_size - 2.0)
		var hit := _city.hit(probe, probe + right * 21.0, Street.WALL_LAYER)
		var same: bool = not hit.is_empty() and hit.collider.get_meta("web_surface", false)
		if same and (not seen or hit.collider == last.collider):
			last = hit
			approach = probe
			seen = true
		elif seen:
			var open := probe
			for refine in 5:
				var midpoint := approach.lerp(open, .5)
				var edge := _city.hit(midpoint, midpoint + right * 21.0, Street.WALL_LAYER)
				if not edge.is_empty() and edge.collider == last.collider:
					last = edge
					approach = midpoint
				else:
					open = midpoint
			var point: Vector3 = last.position + Vector3(last.normal) * .12
			var ahead := (point - from).dot(direction)
			if ahead < 1.8 or ahead > minf(28.0, speed * .69 + 6.0) or not _city.hit(from, from + direction * minf(4.4, ahead)).is_empty():
				return {}
			_corner_entry = direction
			_corner_point = point
			corner_heading = (direction * .25 + right).normalized()
			return {"point": point, "label": "Corner", "type": "wall"}
	return {}

func corner_course() -> Vector3:
	var ahead := (_corner_point - _body.global_position).dot(_corner_entry)
	return _corner_entry.slerp(corner_heading, 1.0 - smoothstep(-2.0, 3.2, ahead))

func start_corner(speed: float) -> void:
	var power := smoothstep(9.0, 58.0, speed)
	var mirror := "_mirror" if not _hero.web_left else ""
	var slip := "corner_slip" + mirror
	var curl := "corner_curl" + mirror
	var extend := "swing_extend" if _hero.web_left else "swing_extend_right"
	clip = _hero.pick_motion("corner", [extend, slip, curl], {
		extend: 1.16 - power, slip: .80 + power * .45, curl: power * 1.50,
	}, false)
	rate = lerpf(1.05, 1.66, power)
	corner_time = clampf((_corner_point - _body.global_position).dot(_corner_entry) / speed, .12, .90) + .47
	pose_time = minf(corner_time, .48)
	caption = "Corner tether"

func update_duck(dt: float, attached: bool, floor: float, velocity: Vector3) -> void:
	var speed := velocity.slide(Vector3.UP).length()
	if not attached or floor < .16 or floor > 4.7 or speed < 4.0:
		_lamp = {}
		_set_duck(dt, false, speed)
		return
	if _lamp.is_empty() and _lamp_scan <= 0.0:
		_lamp_scan = .075
		var lamps: Array[Dictionary] = []
		var origin := _body.global_position
		_city.append_sockets_near(origin + velocity * .10 + Vector3.UP * 1.1, maxf(3.5, speed * .18 + 1.7), lamps)
		for item: Dictionary in lamps:
			if item.has("bar") and _lamp_ahead(item, velocity) and _access.swing_tuck_clear(velocity * .075):
				_lamp = item
				break
	var under := not _lamp.is_empty() and _lamp_ahead(_lamp, velocity, true)
	_set_duck(dt, under, speed)
	if not under:
		_lamp = {}

func _lamp_ahead(lamp: Dictionary, velocity: Vector3, continuing := false) -> bool:
	var feet := _body.global_position
	var speed := velocity.slide(Vector3.UP).length()
	var heading := velocity.slide(Vector3.UP) / speed
	var bar: Vector3 = lamp.bar
	var axis: Vector3 = lamp.bar_axis
	var half: float = lamp.bar_half
	var along := (bar - feet).dot(heading)
	var window := clampf(speed * .22, 1.35, 12.5)
	if along < (-1.06 if continuing else .10) or along > window:
		return false
	var across := heading.cross(Vector3.UP)
	var span := absf(axis.dot(across)) * half
	var shaft := absf((bar - feet).dot(across))
	if shaft > span + .25 or shaft < .405:
		return false
	var crossing_y := feet.y + velocity.y * clampf(along / speed, 0.0, .22)
	return crossing_y + .91 < bar.y + .04 and crossing_y + 1.68 > bar.y - (.22 if continuing else .09)

func _set_duck(dt: float, under: bool, speed: float) -> void:
	if under and duck_weight <= .001:
		var power := smoothstep(5.0, 33.0, speed)
		_duck_clip = _hero.pick_motion("duck", ["duck_shoulders", "duck_slide", "swing_tuck"], {
			"duck_shoulders": 1.06 - power * .56, "duck_slide": .48 + power * 1.03, "swing_tuck": .74,
		}, false)
		_duck_rate = lerpf(1.0, 1.74, power)
	duck_weight = move_toward(duck_weight, float(under), dt * (12.0 if under else 7.0))
	_access.set_web_tuck(under or duck_weight > .08)

func duck_clip() -> String:
	return _duck_clip if duck_weight > .02 else ""

func duck_rate() -> float:
	return _duck_rate

func reel_motion(distance:float,power:float)->String:
	if distance<17. or (distance<26. and power>.66):return "point_reel_climb"
	return "point_reel_stride" if power>.57 else "point_reel"
