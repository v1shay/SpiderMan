extends RefCounted
## One owner per encounter. Pairs are tracked across both bodies' movement
## in a tick so a fast throw cannot skip a stationary or moving opponent.
var arena
var throws := {}
var collisions := {}
var serial := 0

func clear() -> void:
	throws.clear()
	collisions.clear()

func wall_at(feet: Vector3, direction: Vector3) -> Dictionary:
	if direction.is_zero_approx(): return {}
	var from := feet+Vector3.UP
	var hit: Dictionary = arena._ray(from,from+direction.slide(Vector3.UP).normalized()*1.25)
	if hit.is_empty() or absf(hit.normal.y) >= .30: return {}
	return hit

func rebound(motion: Vector3) -> bool:
	if motion.is_zero_approx(): return false
	var body = arena.body
	var wall := wall_at(body.global_position,motion)
	if wall.is_empty() or body.global_position.distance_to(wall.position-Vector3.UP) > .34+motion.length(): return false
	var best := 6.
	var course := Vector3.ZERO
	for opponent in arena.targets:
		var delta: Vector3 = opponent.global_position-body.global_position
		if opponent.dead or delta.length() > best or delta.normalized().dot(wall.normal) < .25: continue
		if not arena._clear_to(opponent): continue
		best = delta.length()
		course = delta.slide(Vector3.UP).normalized()
	if course.is_zero_approx(): return false
	var collision: KinematicCollision3D = body.move_and_collide(motion)
	if not collision or absf(collision.get_normal().y) >= .3: return false
	arena._finish_move()
	body.combat_rebound(course*minf(10.,best*3.)+Vector3.UP*5.8)
	return true

func throw_body(who: Node) -> void:
	serial += 1
	throws[who] = {"id": -serial, "left": .75}

func pair_contact(a: Node,b: Node,action_id: int) -> bool:
	if not a or not b or a == b or a.dead or b.dead or collisions.has(action_id): return false
	var start: Vector3 = a.previous-b.previous
	var end: Vector3 = a.global_position-b.global_position
	var closest := Geometry3D.get_closest_point_to_segment(Vector3.ZERO,start,end)
	if closest.slide(Vector3.UP).length() > .66 or absf(closest.y) > 1.45: return false
	if not arena.squad.sight(a.chest(), b.chest()): return false
	if collisions.size() >= 32: collisions.erase(collisions.keys()[0])
	collisions[action_id] = true
	var impulse: Vector3 = a.velocity.slide(Vector3.UP).limit_length(8.)*.55
	b.stun(.45)
	b.velocity = impulse
	a.velocity *= .45
	return true

func step(dt: float) -> void:
	for who in throws.keys():
		if not is_instance_valid(who) or who.dead or who not in arena.targets:
			throws.erase(who)
			continue
		var item: Dictionary = throws[who]
		item.left -= dt
		for other in arena.targets:
			if pair_contact(who,other,item.id):
				throws.erase(who)
				break
		if item.left <= 0.: throws.erase(who)
