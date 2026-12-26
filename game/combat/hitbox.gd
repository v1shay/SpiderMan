extends RefCounted
## Henry's hitbox: capsules strung between joints the animation already posed.
## Every enemy shares this one table. There are no physics nodes, no per-enemy
## copies and no work at all unless a strike or a web is live.
enum { HEAD, BODY, ARM, LEG }
# From joint, to joint, radius, zone. Joints are indices in henry.scn.
const PARTS = [
	[11, 11, .135, HEAD],
	[3, 10, .19, BODY], [1, 3, .185, BODY],
	[4, 5, .08, ARM], [5, 6, .075, ARM], [7, 8, .08, ARM], [8, 9, .075, ARM],
	[12, 13, .115, LEG], [13, 14, .095, LEG], [15, 16, .115, LEG], [16, 17, .095, LEG],
]
const SCALE = [1.5, 1., .8, .85]
const NAMES = ["HEADSHOT", "BODY", "ARM", "LEG"]
# The head joint is the base of the skull, so its capsule runs up from there.
const CROWN := Vector3(0., .15, .0)
# Everything he can do with his limbs stays inside this ball around the hips.
const BOUND := 1.35
# Result of the last successful query, in world space.
static var point := Vector3.ZERO

## A strike goes for what is at its own height. His raised guard and front thigh
## stick out, and would soak up every punch if the first thing touched counted.
## `late` is time since the impact frame. Whatever was in the way counts by then.
static func intent(height: float, late: float) -> int:
	if late > .06: return 0
	if height > 1.42 and late < .012: return 1 << ARM | 1 << LEG | 1 << BODY
	return 1 << ARM | (1 << LEG if height > .8 else 0)

static func ends(rig: Skeleton3D, part: int) -> PackedVector3Array:
	var row: Array = PARTS[part]
	var a := rig.get_bone_global_pose(row[0])
	return PackedVector3Array([a.origin, a * CROWN if row[0] == row[1] else rig.get_bone_global_pose(row[1]).origin])

## Sweep a sphere from `from` to `to`. Returns the part it meets most squarely, or -1.
## `skip` is a bit per zone to pass through, such as his raised guard.
static func sweep(rig: Skeleton3D, from: Vector3, to: Vector3, radius: float, skip := 0) -> int:
	var world := rig.global_transform
	var hips := world * rig.get_bone_global_pose(1).origin
	var near := Geometry3D.get_closest_point_to_segment(hips, from, to)
	var bound := BOUND + radius
	if near.distance_squared_to(hips) > bound*bound: return -1
	var local := world.affine_inverse()
	from = local * from
	to = local * to
	var found := -1
	var best := 0.
	for i in PARTS.size():
		var row: Array = PARTS[i]
		if skip & (1 << row[3]): continue
		var a := rig.get_bone_global_pose(row[0])
		var b: Vector3 = a * CROWN if row[0] == row[1] else rig.get_bone_global_pose(row[1]).origin
		var pair := Geometry3D.get_closest_points_between_segments(from, to, a.origin, b)
		# Below zero is contact. Compare against each part's own thickness, so
		# a wide chest cannot swallow a hit that is dead centre on the head.
		var gap: float = pair[0].distance_to(pair[1]) / (row[2] + radius) - 1.
		if gap < best:
			best = gap
			found = i
			point = pair[1] + (pair[0]-pair[1]).limit_length(row[2])
	if found >= 0: point = world * point
	return found
