extends RefCounted
## Fighter contact is local to training. Giving the opponents a city collision
## layer would also make them web anchors, floors and wall-run surfaces.
const Hitbox = preload("res://combat/hitbox.gd")
const Roof = preload("res://combat/training_roof.gd")
const RADIUS := .30
const SKIN := .015

# Sweep in the opponent's frame. Stop the inward component at first touch
# while keeping the tangent, including a dodge glancing past a shoulder.
static func clip(offset: Vector3, motion: Vector3, radius: float) -> Vector3:
	var flat := motion.slide(Vector3.UP)
	var gap := offset.slide(Vector3.UP)
	var toward := flat.dot(gap)
	if toward >= 0. or flat.length_squared() < .00000001: return motion
	var outside := gap.length_squared()-radius*radius
	var disc := toward*toward-flat.length_squared()*outside
	if disc <= 0.: return motion
	var t := maxf(0.,(-toward-sqrt(disc))/flat.length_squared())
	if t >= 1. or absf(offset.y+motion.y*t) > 1.40: return motion
	var normal := (gap+flat*t).normalized()
	return motion-normal*minf(0.,motion.dot(normal))*(1.-t)

static func exempt(arena: Node, who: Node) -> bool:
	# Only the scripted partner may cross during a lift or synchronized hold.
	return who.dead or who == arena.air.grip or (arena.exchange._intro and who == arena.exchange._who)

static func travel(arena: Node, start: Vector3, motion: Vector3) -> Vector3:
	for who in arena.targets:
		if exempt(arena,who): continue
		motion = clip(start-who.global_position,motion,RADIUS+(.35 if who.heavy else .31)+SKIN)
	return motion

# Traversal and enemies integrate independently. Catch relative motion even
# on a fast tick that would leave their roots on opposite sides.
static func separate(arena: Node, start: Vector3) -> void:
	var body: CharacterBody3D = arena.body
	if not start.is_finite() or start.distance_squared_to(body.global_position) > 16.: start = body.global_position
	for who in arena.targets:
		if exempt(arena,who): continue
		var now: Vector3 = body.global_position-who.global_position
		var old: Vector3 = start-who.previous
		if old.length_squared() > 25. and now.length_squared() > 5.: continue
		var radius := RADIUS+(.35 if who.heavy else .31)+SKIN
		var relative := now-old
		var correction := clip(old,relative,radius)-relative
		var gap := (now+correction).slide(Vector3.UP)
		if absf(now.y) < 1.4 and gap.length_squared() < radius*radius:
			var out: Vector3 = gap.normalized() if gap.length_squared() > .0001 else -arena.body.facing
			correction += out*(radius-gap.length())
		if correction.length_squared() < .000001: continue
		_adjust(arena,correction)
		var normal := correction.normalized()
		body.velocity -= normal*minf(0.,body.velocity.dot(normal))

static func _adjust(arena: Node, shift: Vector3) -> void:
	var body: CharacterBody3D = arena.body
	if body.grounded and Roof.over_deck(body.global_position) and not Roof.over_deck(body.global_position+shift): return
	body.move_and_collide(shift)

# Check the animated trunk as well as the roots. The hand or foot is free to
# contact a hurtbox, but a leaning torso cannot follow it through the victim.
static func pose(arena: Node) -> void:
	var body: CharacterBody3D = arena.body
	var hips: Vector3 = arena._joint("Hips")
	var chest: Vector3 = arena._joint("Spine2")
	for who in arena.targets:
		if exempt(arena,who) or who.global_position.distance_squared_to(body.global_position) > 4.: continue
		var away: Vector3 = (body.global_position-who.global_position).slide(Vector3.UP).normalized()
		if away.is_zero_approx(): continue
		var push := 0.
		var rig: Skeleton3D = who.rig
		for part in 3:
			var ends := Hitbox.ends(rig,part)
			var pair := Geometry3D.get_closest_points_between_segments(hips,chest,rig.to_global(ends[0]),rig.to_global(ends[1]))
			var delta := pair[0]-pair[1]
			var radius: float = .195+Hitbox.PARTS[part][2]*(1.12 if who.heavy else 1.)
			if delta.length_squared() >= radius*radius: continue
			var side := delta.slide(away)
			push = maxf(push,sqrt(maxf(0.,radius*radius-side.length_squared()))-delta.dot(away))
		if push > .001:
			var before := body.global_position
			_adjust(arena,away*push)
			hips += body.global_position-before
			chest += body.global_position-before
