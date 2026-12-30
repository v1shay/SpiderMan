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

# These routes commit before the web has closed the gap. Select a
# fitted take for the arrival, then require the normal live limb sweep.
const MANUAL := {"strike":"Swinging fist", "reel_strike":"Spring kick",
	"uppercut":"Rising blow", "swing_kick":"Intercept"}

static func approach_move(route: String, height: float) -> String:
	if route in ["air_slam","air_switch"]: return "Intercept"
	return "Swinging fist" if height > 1.5 else "Spring kick"

const WEB_ROUTES := ["air_switch","air_reel","air_slam","web_dive"]
var closing := false
var bounce_used := false
var falling: Node
var rebound_left := 0.
var partner: Node
var hits := 0
var launch_target: Node
var expires := -INF
var direction := 0
var grip: Node
var release_at := 0.
var hand_local := Vector3.ZERO

func release() -> void:
	if is_instance_valid(grip): grip.end_grip()
	grip = null

func pursue(who: Node, body: Node, simultaneous := false) -> void:
	partner = who
	bounce_used = false
	hits = 0
	launch_target = null
	expires = -INF
	# Keep the target up for the approach. The player still has to hit it.
	who.air_hold = .78
	body.combat_float = .78
	if simultaneous:
		body.velocity.y = who.velocity.y
		return
	who.velocity.y = clampf(who.velocity.y, 2.8, 4.)
	var height: float = who.global_position.y - body.global_position.y
	body.velocity.y = clampf(who.velocity.y + (height-.45)*2., 3., body.velocity.y)

func chasing(who: Node, body: Node) -> bool:
	return (is_instance_valid(who) and who == partner and not who.dead and who.downed() and who.bound <= 0.
		and not body.grounded and body.anchor.is_empty() and (not who.is_on_floor() or who.velocity.y > 0.)
		and who.global_position.distance_squared_to(body.global_position) <= 16.)

func lift(who: Node, body: Node, recovery := .3) -> void:
	hits += 1
	rebound_left = 0.
	# Fit the arc to the remaining authored recovery plus the next windup.
	# A longer follow-through needs more time before the pair descends.
	who.air_hold = maxf(.68,recovery+.4)
	who.velocity.y = clampf(4.95*(recovery+.24),2.65,5.5)
	body.combat_float = who.air_hold
	body.velocity.y = who.velocity.y

# Keep the striking lane clear of forward steering during an attack. Never
# pull the player back from a lateral exit, or extend airtime without a hit.
func track(body: Node, heading: Vector3, frozen: bool, reach := 0.) -> void:
	if not chasing(partner,body): return
	var delta: Vector3 = partner.global_position-body.global_position
	if not falling and (body.combat_float <= 0. or partner.air_hold <= 0.): return
	if body._move_intent.is_zero_approx() or body._move_intent.dot(heading) > .5:
		var plane: Vector3 = body.velocity.slide(Vector3.UP)
		body.velocity += plane.limit_length(maxf(0.,delta.dot(heading)-.95)*5.)-plane
	if frozen: return
	if falling:
		body.velocity.y = partner.velocity.y+clampf((delta.y+.75)*6.,-3.,5.)
		return
	# Let a high finishing foot pass below the rolling body before it arcs up.
	var height := maxf(-.07,reach-1.45)
	body.velocity.y = partner.velocity.y+clampf((delta.y-height)*8.,-4.,4.)

# Pick the reticle or a deliberate change of course across levels. A standing
# player should never auto-zip to a fallen opponent lying on the roof.
func switch_target(arena: Node) -> Node:
	var body: Node = arena.body
	if not body.anchor.is_empty() or (not body.grounded and not partner): return null
	if body.grounded and not body.has_method("combat_follow"): return null
	var aim: Vector3 = arena.queued_aim
	if body._move_intent.length_squared() > .02: aim = body._move_intent.normalized()
	var best := .82
	var selected: Node
	for who in arena.targets:
		if who == partner or who.dead or who.bound > 0. or who.pulled or who.gripping: continue
		var delta: Vector3 = who.global_position-body.global_position
		if delta.length_squared() > arena.MeleeWeb.RANGE*arena.MeleeWeb.RANGE: continue
		if body.grounded and (not who.downed() or who.is_on_floor() or delta.y < .65): continue
		var score := delta.slide(Vector3.UP).normalized().dot(aim)
		if who == arena.focus: score += .5
		if partner and score <= (partner.global_position-body.global_position).slide(Vector3.UP).normalized().dot(aim)+.1: continue
		if score > best and arena._clear_to(who):
			best = score
			selected = who
	return selected

# A free jump can address a standing opponent below the normal melee cone.
# Keep directed attacks, launch pursuit, manual tethers and swings independent.
func descent_target(arena: Node) -> Node:
	var body = arena.body
	if body.grounded or partner or not body.anchor.is_empty() or arena.queued_direction: return null
	if body.velocity.y > 1.: return null
	var best := INF
	var result: Node
	for who in arena.targets:
		if who.dead or who.downed() or who.pulled or who.gripping or who.bound > 0.: continue
		var delta: Vector3 = who.global_position-body.global_position
		if delta.y > -.85 or delta.length_squared() > 121.: continue
		var flat := delta.slide(Vector3.UP)
		var facing := flat.normalized().dot(arena.queued_aim)
		if facing < .55 and flat.length() > .65: continue
		var score := flat.length()-facing*3.-(2. if who == arena.focus else 0.)
		if score >= best or not arena._clear_to(who): continue
		if not arena._ray(who.global_position+Vector3.UP*.3,who.global_position-Vector3.UP*.5): continue
		best = score
		result = who
	return result

func air_route(who: Node, body: Node, direction_key: int, tier: int) -> String:
	if tier or not chasing(who,body): return ""
	if direction_key == KEY_S: return "air_slam"
	if not direction_key and (who.global_position.distance_squared_to(body.global_position) >= 1.9*1.9 or hits%3 == 1):
		return "air_reel"
	return ""

# A real wrist catch must precede any travel. Let the light come to the
# strike. An enforcer or a new target instead anchors the player's zip.
func close_gap(arena: Node, dt: float) -> bool:
	var who: Node = arena.victim
	var body: Node = arena.body
	if not arena.melee_web.kind or not who: return false
	if not arena.melee_web.attached: return true
	var switching: bool = arena.place == "air_switch"
	var delta: Vector3 = who.global_position-body.global_position
	var flat := delta.slide(Vector3.UP)
	if switching and body.grounded and delta.y > .65:
		if not body.combat_follow(who.global_position): return false
	if arena.place == "web_dive":
		# Approach on the real attached line. Arrive just before the strike.
		# Stop above the deck and let traversal resolve the landing.
		var gap := flat.normalized()*maxf(0.,flat.length()-.89)
		gap.y = minf(0.,delta.y+.12)
		var left: float = maxf(dt,arena.impact-arena.age-.10)
		var step: Vector3 = (gap*dt/left).limit_length(arena.REEL_SPEED*dt)
		body.velocity = Vector3.ZERO
		if body.move_and_collide(step): return false
		arena._face(who)
		closing = (gap-step).length() > .04 or arena.age < arena.impact-.11
		return true
	var travel := flat.normalized()*maxf(0.,flat.length()-1.06)
	if switching:
		travel.y = delta.y+.09
		body.velocity = Vector3.ZERO
	var driver: Node = body if switching or who.heavy else who
	var motion: Vector3 = travel.limit_length((arena.REEL_SPEED if switching else 12.)*dt)
	if driver.move_and_collide(motion if driver == body else -motion): return false
	if travel.distance_to(motion) <= .03:
		closing = false
		arena._face(who)
		if switching and not body.grounded: body.velocity.y = who.velocity.y
	return true

func arm_bounce(who: Node) -> void:
	if who == partner:
		if bounce_used: return
		bounce_used = true
		falling = who
	who.ground_bounce = true

func landed(who: Node, body: Node) -> void:
	if who != falling: return
	falling = null
	if who.dead or who.velocity.y <= 0. or not chasing(who,body): return
	rebound_left = .45
	who.air_hold = .65
	body.combat_float = .65
	body.velocity.y = who.velocity.y

func clear() -> void:
	closing = false
	rebound_left = 0.
	if is_instance_valid(falling): falling.ground_bounce = false
	falling = null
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
		if direction == KEY_S: arm_bounce(who)
		arena.environment.throw_body(who)
		if direction != KEY_S: arena._accent(who,"throw")
		release()
