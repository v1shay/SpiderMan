extends RefCounted
## One owner per encounter. Pairs are tracked across both bodies' movement
## in a tick so a fast throw cannot skip a stationary or moving opponent.
const Restraint = preload("res://combat/web_restraint.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const SMASH_DAMAGE := 18
var restraints := {}
var arena
var throws := {}
var collisions := {}
var pins := {}
var serial := 0

func clear() -> void:
	for who in restraints: restraints[who].release(who)
	restraints.clear()
	throws.clear()
	pins.clear()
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
	var wall := KinematicCollision3D.new()
	if not body.test_move(body.global_transform,motion,wall): return false
	var normal := wall.get_normal()
	if absf(normal.y) >= .30 or motion.dot(normal) >= 0.: return false
	var best := 6.
	var course := Vector3.ZERO
	for opponent in arena.targets:
		var delta: Vector3 = opponent.global_position-body.global_position
		if opponent.dead or delta.length() > best or delta.normalized().dot(normal) < .25: continue
		if not arena._clear_to(opponent): continue
		best = delta.length()
		course = delta.slide(Vector3.UP).normalized()
	if course.is_zero_approx(): return false
	var collision: KinematicCollision3D = body.move_and_collide(motion)
	if not collision or absf(collision.get_normal().y) >= .3: return false
	arena._finish_move()
	body.combat_rebound(course*minf(10.,best*3.)+Vector3.UP*5.8)
	return true

func pin_on_impact(who: Node) -> void:
	pins[who] = .4

func throw_body(who: Node, defeated := false) -> void:
	serial += 1
	throws[who] = {"id": -serial, "left": .75, "defeated": defeated}

func _met(a: Node,b: Node,action_id: int, defeated := false) -> bool:
	if not a or not b or a == b or (a.dead and not defeated) or b.dead or collisions.has(action_id): return false
	var start: Vector3 = a.previous-b.previous
	var end: Vector3 = a.global_position-b.global_position
	var closest := Geometry3D.get_closest_point_to_segment(Vector3.ZERO,start,end)
	if closest.slide(Vector3.UP).length() > .66 or absf(closest.y) > 1.45: return false
	if not arena.squad.sight(a.chest(), b.chest()): return false
	if collisions.size() >= 32: collisions.erase(collisions.keys()[0])
	collisions[action_id] = true
	return true

func pair_contact(a: Node,b: Node,action_id: int, defeated := false) -> bool:
	if not _met(a,b,action_id,defeated): return false
	var impulse: Vector3 = a.velocity.slide(Vector3.UP).limit_length(8.)*.55
	arena.interrupt_pair(b)
	b.hit(0,impulse,"heavy",Hitbox.BODY,"Collision",0,false,b.chest())
	a.velocity *= .45
	return true

# Ordinary throws stagger the obstacle. A deliberate two-wrist smash
# spends one impact on *both* victims, separately from the following fist.
func web_smash(a: Node,b: Node,action_id: int) -> bool:
	var gap: Vector3 = b.global_position-a.global_position
	if absf(gap.y) > .6 or gap.slide(Vector3.UP).length() > .625: return false
	if not _met(a,b,action_id): return false
	var at: Vector3 = a.chest().lerp(b.chest(),.5)
	var recoil := gap.slide(Vector3.UP).normalized()*4.5
	for who in [a,b]:
		throws.erase(who)
		arena.interrupt_pair(who)
		who.hit(SMASH_DAMAGE,(-recoil if who == a else recoil),"heavy",Hitbox.BODY,"Collision",0,who == b,at)
	arena.total += SMASH_DAMAGE*2
	arena.chain += 1
	arena.combo_left = arena.LINK_TIME
	arena.caption = "WEB SMASH"
	arena._impact(a,at,.075,1.2,"impact")
	return true

func bind(who: Node, anchor: Dictionary) -> void:
	var tie := Restraint.new()
	tie.bind(arena,who,anchor)
	restraints[who] = tie

func step(dt: float) -> void:
	for who in restraints.keys():
		var tie: Restraint = restraints[who]
		if (not is_instance_valid(who) or who not in arena.targets or who.dead or who.bound <= 0.
				or who.restraint != tie or who.global_position.distance_to(tie.origin) > .45
				or not Restraint.intact(arena,who,tie.anchor)):
			tie.release(who)
			restraints.erase(who)
		else: tie.draw(who)
	for who in pins.keys():
		pins[who] -= dt
		if not is_instance_valid(who) or pins[who] <= 0.:
			pins.erase(who)
			continue
		if who.is_on_wall():
			who.restrain()
			pins.erase(who)
	for who in throws.keys():
		var defeated: bool = throws[who].defeated
		if not is_instance_valid(who) or (not defeated and (who.dead or who not in arena.targets)) or arena.rescue.owns(who):
			throws.erase(who)
			continue
		var item: Dictionary = throws[who]
		item.left -= dt
		for other in arena.targets:
			if pair_contact(who,other,item.id,defeated):
				throws.erase(who)
				break
		if item.left <= 0.: throws.erase(who)
