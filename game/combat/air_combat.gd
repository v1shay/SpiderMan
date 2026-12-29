extends RefCounted
## Only the live line can turn a strike into a grapple. A stunned opponent
## also produces "pull" in Training, even after the web is gone.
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

var launch_target: Node
var expires := -INF
var direction := 0
var grip: Node
var release_at := 0.
var hand_offset := Vector3.ZERO

func clear() -> void:
	launch_target = null
	expires = -INF
	grip = null

func redirect(heading: Vector3) -> Vector3:
	if direction == KEY_S: return impulse("slam", heading, false)
	if direction in [KEY_A, KEY_D]: return impulse("throw",heading,direction == KEY_A)
	return heading*11. + Vector3.UP*3.

func can_catch(who, body) -> bool:
	if not who or body.grounded or not body.anchor.is_empty() or who.heavy or who.dead: return false
	var delta: Vector3 = who.global_position-body.global_position
	return who.downed() and not who.is_on_floor() and who.velocity.y < 0. and absf(delta.y) <= 1.2 and delta.slide(Vector3.UP).length() <= 2.4

# Start only on a swept hand contact. The follow-through carries the target
# for a short part of the original performance, then the hand lets go.
func catch_body(arena, who) -> void:
	grip = who
	hand_offset = who.global_position-arena._joint(arena.limb)
	release_at = minf(arena.duration-.02,arena.age+.14)
	who.velocity = Vector3.ZERO

func step(arena, dt: float) -> void:
	if not grip: return
	var who = grip
	if who.dead or arena.body.grounded or not arena._clear_to(who):
		grip = null
		return
	var motion: Vector3 = arena._joint(arena.limb)+hand_offset-who.global_position
	if who.move_and_collide(motion.limit_length(14.*dt)):
		grip = null
		return
	who.velocity = Vector3.ZERO
	if arena.age >= release_at:
		who.velocity = redirect(arena.forward)
		who.ground_bounce = direction == KEY_S
		arena.environment.throw_body(who)
		grip = null
