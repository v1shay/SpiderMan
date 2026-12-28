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
