extends RefCounted
## Only the live line can turn a strike into a grapple. A stunned opponent
## also produces "pull" in Training, even after the web is gone.
const Hitbox = preload("res://combat/hitbox.gd")
const TETHERED := ["throw", "slam", "airzip"]

static func family(place: String, direction: int, airborne: bool, on_line: bool, heavy: bool) -> String:
	if on_line:
		if heavy:
			return "airzip" if place == "zip" and airborne and not direction else ""
		if place == "pull":
			if direction in [KEY_A, KEY_D]: return "throw"
			if direction == KEY_S: return "slam"
	elif airborne:
		if direction == KEY_W: return "rise"
		if direction == KEY_S: return "dive"
	return ""

# Keep each rotation within reach. At the apex only a low limb can
# catch a standing opponent. Higher contacts suit a lifted opponent.
static func rising_group(height: float) -> String:
	if height < -.65: return "rise_low"
	return "rise_high" if height > .1 else "rise"

static func impulse(place: String, forward: Vector3, left: bool) -> Vector3:
	match place:
		"throw": return forward.cross(Vector3.UP)*(-10. if left else 10.) + Vector3.UP*4.
		"slam": return forward*5. + Vector3.DOWN*10.
		"rise": return forward*1.8 + Vector3.UP*8.2
		"dive": return forward*4. + Vector3.DOWN*8.
	return Vector3.ZERO

static func rebound(place: String, velocity: Vector3, forward: Vector3) -> Vector3:
	match place:
		"rise": velocity.y = maxf(velocity.y, 6.)
		"dive": velocity.y = maxf(velocity.y, 3.4)
		"airzip":
			velocity -= forward*4.
			velocity.y = maxf(velocity.y, 4.5)
	return velocity

var partner: Node
var launch_target: Node
var expires := -INF
var direction := 0
var grip: Node
var release_at := 0.
var hand_local := Vector3.ZERO

func release() -> void:
	if is_instance_valid(grip): grip.end_grip()
	grip = null

func pursue(who: Node, body: Node) -> void:
	partner = who
	# Keep the target up for the approach. The player still has to hit it.
	who.velocity.y = clampf(who.velocity.y, 2.8, 4.)
	who.air_hold = .78
	body.combat_float = .78
	var height: float = who.global_position.y - body.global_position.y
	body.velocity.y = clampf(who.velocity.y + (height-.45)*2., 3., body.velocity.y)

func chasing(who: Node, body: Node) -> bool:
	return (is_instance_valid(who) and who == partner and not who.dead and who.downed()
		and not body.grounded and body.anchor.is_empty() and not who.is_on_floor()
		and who.global_position.distance_squared_to(body.global_position) <= 16.)

func lift(who: Node, body: Node) -> void:
	who.air_hold = .68
	who.velocity.y = 3.3
	body.combat_float = .68
	body.velocity.y = clampf(3.3 + (who.global_position.y-body.global_position.y-.45)*2., 1.5, 4.5)

func clear() -> void:
	partner = null
	launch_target = null
	expires = -INF
	release()

func redirect(heading: Vector3) -> Vector3:
	if direction == KEY_S: return impulse("slam", heading, false)
	if direction in [KEY_A, KEY_D]: return impulse("throw",heading,direction == KEY_A)
	return heading*11. + Vector3.UP*3.

func can_catch(who, body) -> bool:
	if not who or body.grounded or not body.anchor.is_empty() or who.heavy or who.dead: return false
	var delta: Vector3 = who.global_position-body.global_position
	return who.downed() and not who.is_on_floor() and who.velocity.y < 0. and absf(delta.y) <= 1.2 and delta.slide(Vector3.UP).length() <= 2.4

# Track the upper body as it rolls through the apex. Use the same bounded
# elbow and wrist solver as a line grip, then let the normal sweep decide.
func reach(arena, dt: float) -> void:
	var who = arena.victim
	var body = arena.body
	if arena.contact or not can_catch(who,body) or not body.hero.has_method("align_grip"): return
	var hand: Vector3 = arena._joint(arena.limb)
	var aim: Vector3 = who.chest()
	var radius := .19
	for part in range(1,7):
		var ends := Hitbox.ends(who.rig,part)
		var nearest := Geometry3D.get_closest_point_to_segment(hand,who.rig.to_global(ends[0]),who.rig.to_global(ends[1]))
		if nearest.distance_to(hand)-Hitbox.PARTS[part][2] < aim.distance_to(hand)-radius:
			aim = nearest
			radius = Hitbox.PARTS[part][2]
	var weight := smoothstep(.0,arena.impact-.035,arena.age)
	body.hero.align_grip(arena.limb == "LeftHand",aim+body.hero.global_position-body.global_position,1.,weight,true)
	# Use the remaining lunge budget to close a palm-width gap before
	# contact. The hand still has to reach the moving body on this tick.
	if weight < .99: return
	var gap: Vector3 = aim-arena._joint(arena.limb)
	var shortfall := gap.length()-radius-.045
	if shortfall <= 0.: return
	var step := gap.slide(Vector3.UP).limit_length(minf(shortfall,minf(arena.lunge_left,6.*dt)))
	if step.dot(arena.forward) > 0.:
		arena._carry(step)
		arena.lunge_left -= step.length()

# Start only on a swept hand contact. The follow-through carries the target
# for a short part of the original performance, then the hand lets go.
func catch_body(arena, who) -> void:
	release_at = minf(arena.duration-.02,arena.age+.14)
	if not who.begin_grip(arena._joint(arena.limb),arena.age,release_at): return
	grip = who
	hand_local = arena._joint(arena.limb)-arena.body.global_position
	who.velocity = Vector3.ZERO

func step(arena, dt: float) -> void:
	if not grip: return
	var who = grip
	if who.dead or arena.body.grounded or not arena._clear_to(who):
		release()
		return
	# Ease the reaching hand back onto its authored path. Dropping IK
	# in a single tick would pull the victim through most of a metre.
	var hero = arena.body.hero
	if hero.has_method("align_grip"):
		var blend := smoothstep(0.,.14,release_at-arena.age)
		hero.align_grip(arena.limb == "LeftHand",hero.global_position+hand_local,1.,blend,true)
	var motion: Vector3 = who.grip_motion(arena._joint(arena.limb),arena.age)
	if not who.gripping or motion.length() > 14.*dt+.09 or who.move_and_collide(motion.limit_length(14.*dt)):
		release()
		return
	who.velocity = Vector3.ZERO
	if arena.age >= release_at:
		who.velocity = redirect(arena.forward)
		who.ground_bounce = direction == KEY_S
		arena.environment.throw_body(who)
		release()
