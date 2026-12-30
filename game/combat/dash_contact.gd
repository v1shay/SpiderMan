extends RefCounted
## Contacts belong to the launch, even if hitstop ends between two crossings.
const Squad = preload("res://combat/squad.gd")
const Henchman = preload("res://combat/henchman.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Moves = preload("res://combat/moves.gd")
const DASH_START := .085
const DASH_END := .79
# Cover the capsule with overlapping spheres, preferring its center on full passes.
const HEIGHTS := [.5, .75, .25, 1., 0.]
var _launch := -1
var _struck := {}
var _from := 0.
var _to := 1.

# Only the approach is powered travel. A collision consumes part of the
# substep, before any slide along the floor or wall or contact correction.
static func clip(start: Vector3, end: Vector3, motion: Vector3, contact: KinematicCollision3D, from_age: float, to_age: float, first_age := DASH_START, last_age := DASH_END) -> Dictionary:
	if start == end: return {}
	if contact:
		var fraction := clampf(contact.get_travel().dot(motion)/motion.length_squared(), 0., 1.)
		to_age = lerpf(from_age, to_age, fraction)
	var first := maxf(from_age, first_age)
	var last := minf(to_age, last_age)
	if last <= first: return {}
	return {
		"start": start.lerp(end, inverse_lerp(from_age, to_age, first)),
		"end": start.lerp(end, inverse_lerp(from_age, to_age, last)),
		"from_age": first, "to_age": last,
	}

func reset() -> void:
	_launch = -1
	_struck.clear()
	set_motion_window(0., 1.)

func set_motion_window(from: float, to: float) -> void:
	_from = clampf(from, 0., 1.)
	_to = clampf(to, _from, 1.)

# Hitbox.sweep picks the deepest overlap for damage. For travel order find
# entry into any posed capsule, including limbs above or below that zone.
# Work in the same rig space as sweep so heavy scaling applies identically.
static func _first_contact(rig: Skeleton3D, a: Vector3, b: Vector3, reach: float) -> float:
	var local := rig.global_transform.affine_inverse()
	var motion := local.basis*(b-a)
	if motion.is_zero_approx(): return 0.
	var first := 1.
	for i in Hitbox.PARTS.size():
		var ends := Hitbox.ends(rig, i)
		var radius: float = reach + Hitbox.PARTS[i][2]
		for height in HEIGHTS:
			var start := local*(a + Vector3.UP*lerpf(Squad.BODY_LOW, Squad.BODY_HIGH, height))
			var pair := Geometry3D.get_closest_points_between_segments(start, start+motion*first, ends[0], ends[1])
			if pair[0].distance_squared_to(pair[1]) >= radius*radius: continue
			if start.distance_squared_to(Geometry3D.get_closest_point_to_segment(start, ends[0], ends[1])) < radius*radius:
				return 0.
			# Distance to a capsule decreases up to the closest point. Bisect
			# that prefix only, to within 1/65536 of the original substep.
			var low := 0.
			var high := clampf((pair[0]-start).dot(motion)/motion.length_squared(), 0., first)
			for iteration in 16:
				var mid := (low+high)*.5
				var sample := start+motion*mid
				var bone := Geometry3D.get_closest_point_to_segment(sample, ends[0], ends[1])
				if sample.distance_squared_to(bone) < radius*radius: high = mid
				else: low = mid
			first = high
	return first

func collect(id: int, start: Vector3, end: Vector3, targets: Array, ray: Callable, reach := Squad.BODY_RADIUS) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	if id != _launch:
		_launch = id
		_struck.clear()
	if start == end: return hits
	for dummy: Henchman in targets:
		if dummy.dead or _struck.has(dummy.get_instance_id()): continue
		# Move both endpoints into the current rig's frame. The last half of
		# the tick starts where the first half left the moving opponent.
		var delta := dummy.global_position - dummy.previous
		var a := start + delta*(1.-_from)
		var b := end + delta*(1.-_to)
		for height in HEIGHTS:
			var up := Vector3.UP*lerpf(Squad.BODY_LOW, Squad.BODY_HIGH, height)
			var part := Hitbox.sweep(dummy.rig, a+up, b+up, reach)
			if part < 0: continue
			var point := Hitbox.point
			var zone_time := clampf((point-a-up).dot(b-a)/maxf((b-a).length_squared(), 1e-9), 0., 1.)
			var offset := delta*(1.-lerpf(_from, _to, zone_time))
			point -= offset
			if not ray.call(start+up, point).is_empty(): continue
			# A posed hand can stick through thin cover while its owner is hidden.
			if not ray.call(start+up, dummy.core()-offset).is_empty(): continue
			hits.append({"target": dummy, "part": part, "point": point, "t": _first_contact(dummy.rig, a, b, reach)})
			_struck[dummy.get_instance_id()] = true
			break
	hits.sort_custom(func(a, b): return a.t < b.t)
	return hits

static func strike(dummy: Henchman, part: int, travel: Vector3, origin: Vector3, kind := "arm", power := 1.) -> int:
	var zone: int = Hitbox.PARTS[part][3]
	var sling := kind == "sling"
	var base := roundi(lerpf(30., 50., power)) if sling else 42
	var scale_hit: float = Henchman.STALE[dummy.watch("sling_dash" if sling else "arm_dash")]
	var damage := roundi(Moves.damage(base, 0., dummy.primed, Hitbox.SCALE[zone])*scale_hit)
	if damage == 0: return 0
	var direction := travel.slide(Vector3.UP).normalized()
	if direction.is_zero_approx(): direction = (dummy.global_position-origin).slide(Vector3.UP).normalized()
	if direction.is_zero_approx(): direction = Vector3.FORWARD
	dummy.primed = false
	dummy.hit(damage, (direction*12. + Vector3.UP*3.)*scale_hit, "down", zone, "Arm Dash")
	return damage
