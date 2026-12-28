extends RefCounted
## Contacts belong to the launch, even if hitstop ends between two crossings.
const Squad = preload("res://combat/squad.gd")
const Henchman = preload("res://combat/henchman.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Moves = preload("res://combat/moves.gd")
# Cover the capsule with overlapping spheres, preferring its center on full passes.
const HEIGHTS := [.5, .75, .25, 1., 0.]
var _launch := -1
var _struck := {}
var _from := 0.
var _to := 1.

func reset() -> void:
	_launch = -1
	_struck.clear()
	set_motion_window(0., 1.)

func set_motion_window(from: float, to: float) -> void:
	_from = clampf(from, 0., 1.)
	_to = clampf(to, _from, 1.)

func collect(id: int, start: Vector3, end: Vector3, targets: Array, ray: Callable) -> Array[Dictionary]:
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
			var part := Hitbox.sweep(dummy.rig, a+up, b+up, Squad.BODY_RADIUS)
			if part < 0: continue
			var point := Hitbox.point
			var t := clampf((point-a-up).dot(b-a)/maxf((b-a).length_squared(), 1e-9), 0., 1.)
			var offset := delta*(1.-lerpf(_from, _to, t))
			point -= offset
			if not ray.call(start+up, point).is_empty(): continue
			# A posed hand can stick through thin cover while its owner is hidden.
			if not ray.call(start+up, dummy.core()-offset).is_empty(): continue
			hits.append({"target": dummy, "part": part, "point": point, "t": t})
			_struck[dummy.get_instance_id()] = true
			break
	hits.sort_custom(func(a, b): return a.t < b.t)
	return hits

static func strike(dummy: Henchman, part: int, travel: Vector3, origin: Vector3) -> int:
	var zone: int = Hitbox.PARTS[part][3]
	var scale_hit: float = Henchman.STALE[dummy.watch("arm_dash")]
	var damage := roundi(Moves.damage(42, 0., dummy.primed, Hitbox.SCALE[zone])*scale_hit)
	if damage == 0: return 0
	var direction := travel.slide(Vector3.UP).normalized()
	if direction.is_zero_approx(): direction = (dummy.global_position-origin).slide(Vector3.UP).normalized()
	if direction.is_zero_approx(): direction = Vector3.FORWARD
	dummy.primed = false
	dummy.hit(damage, (direction*12. + Vector3.UP*3.)*scale_hit, "down", zone)
	return damage
