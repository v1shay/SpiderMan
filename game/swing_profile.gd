extends RefCounted

const AIR_GRAVITY := 20.8
const SWING_GRAVITY := 36.0
const MAX_SPEED := 96.0
const PUSH_TIME := .14
const WEB_FLIGHT_TIME := .068

static func engagement(age: float) -> float:
	return smoothstep(WEB_FLIGHT_TIME, WEB_FLIGHT_TIME + .095, age)

static func aerial_drive(speed: float) -> float:
	return smoothstep(28.0, 88.0, speed)

static func aerial_pose_rate(travel: Vector3) -> float:
	var pace := smoothstep(12.0, 86.0, travel.length())
	var drop := smoothstep(4.0, 38.0, -travel.y)
	return lerpf(.87, 1.54, pace) + .22 * drop

static func turn_rate(speed: float) -> float:
	return lerpf(8.0, 4.8, smoothstep(8.0, 57.0, speed))

static func steer(v: Vector3, heading: Vector3, axis: Vector3, limit: float) -> Vector3:
	if v.length_squared() < .001 or heading.length_squared() < .001:
		return v
	var error := v.signed_angle_to(heading, axis)
	return v.rotated(axis, clampf(error, -limit, limit))

static func line_heading(heading: Vector3, normal: Vector3, tangent: Vector3, carve := 0.0) -> Vector3:
	# Keep the vertical part of the swing while steering its horizontal path.
	# A direct projection of cursor aim would try to pull a climbing rider back down.
	var elevation := clampf(tangent.normalized().y, -.87, .87) * (1.0 - .67 * carve)
	var intent := heading * sqrt(1.0 - elevation * elevation) + Vector3.UP * elevation
	return intent.slide(normal).normalized()

static func pump(speed: float, radial_height: float, alignment: float, sprint: bool, input_weight: float) -> float:
	var leverage := 1.0 - smoothstep(-.76, .24, radial_height)
	var cruise := 82.0 if sprint else 70.0
	var headroom := 1.0 - smoothstep(cruise * .67, cruise, speed)
	return (59.0 if sprint else 41.0) * leverage * headroom * maxf(.18, alignment) * lerpf(.88, 1.0, input_weight)

static func loop_acceleration(radial: Vector3, tangent: Vector3, length: float, speed: float) -> Vector3:
	var gravity := lerpf(AIR_GRAVITY, SWING_GRAVITY, smoothstep(11.0, 35.0, length))
	var climb := maxf(0.0, tangent.y)
	# Add work where the rider pulls against the line. Speed still rises and falls around the orbit.
	var support_pace := sqrt(gravity * length * .62) + 6.0
	var pull := clampf((support_pace - speed) * 2.6, 0.0, gravity * 1.32)
	var lift := climb * gravity * .72 + pull * smoothstep(-.30, .55, tangent.y)
	var leverage := 1.0 - smoothstep(-.84, .30, radial.y)
	var drive := 18.0 * leverage * (1.0 - smoothstep(66.0, 86.0, speed))
	drive *= lerpf(.68, 1.0, smoothstep(11.0, 31.0, length))
	return Vector3.DOWN * gravity + tangent * (lift + drive)

static func constrain_velocity(velocity: Vector3, radial: Vector3, engagement_weight: float, catch_assist: float) -> Vector3:
	var outward := velocity.dot(radial)
	if outward <= 0.0:
		return velocity
	var tangent := velocity - radial * outward
	var remainder := outward * (1.0 - engagement_weight)
	# Redirect a share of the absorbed radial energy into travel during the catch.
	var redirected := (outward * outward - remainder * remainder) * catch_assist
	var pace := tangent.length()
	if pace > .05:
		tangent *= sqrt(pace * pace + redirected) / pace
	return tangent + radial * remainder

static func push_off(velocity: Vector3, radial: Vector3, fallback: Vector3, clearance: float, low_line := 0.0) -> Vector3:
	var tangent := velocity.slide(radial)
	var direction := tangent.normalized() if tangent.length_squared() > 1.0 else fallback.slide(radial).normalized()
	var effort := lerpf(3.5, 10.6, smoothstep(6.0, 32.0, tangent.length()))
	var kick := (direction + Vector3.UP * lerpf(.18, -.23, low_line)).normalized() * effort
	kick.y *= lerpf(1.0, .19, low_line)
	var floor_support := 1.0 - smoothstep(.65, 3.0, clearance)
	kick.y += maxf(0.0, 2.9 - velocity.y - kick.y) * floor_support
	return kick

static func climb_release_lift(velocity: Vector3, rope_length: float) -> float:
	var pace := velocity.length()
	var climb := velocity.y / maxf(1.0, pace)
	var timing := smoothstep(.04, .50, climb)
	var speed_gain := lerpf(7.0, 20.0, smoothstep(20.0, 65.0, pace)) * smoothstep(13.0, 27.0, pace)
	var reach := lerpf(.42, 1.0, smoothstep(8.0, 36.0, rope_length))
	var headroom := 1.0 - smoothstep(37.0, 62.0, velocity.y)
	return speed_gain * timing * reach * headroom

static func release_carry(forward_pace: float, swing_work: float) -> float:
	# Return a share of the pull through the line as the rider lets go.
	var pace := maxf(0.0, forward_pace)
	var carry := sqrt(pace * pace + .90 * swing_work) - pace
	return minf(10.0, carry) * smoothstep(11.0, 25.0, pace)

static func ease_push(elapsed: float) -> float:
	var t := clampf(elapsed / PUSH_TIME, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func hang_weight(velocity: Vector3, elapsed: float, rise_time: float, low_release := 0.0) -> float:
	var pace := Vector2(velocity.x, velocity.z).length()
	var level := 1.0 - smoothstep(lerpf(2.45, 1.7, low_release), lerpf(10.8, 8.0, low_release), absf(velocity.y))
	var carry := smoothstep(8.0, 25.0, pace)
	var decay := 1.0 - smoothstep(.35, 1.65, maxf(0.0, elapsed - rise_time))
	return level * carry * decay

static func descent_velocity(velocity: Vector3, forward: Vector3, tuck: float, spread: float, dt: float) -> Vector3:
	var down := maxf(0.0, -velocity.y)
	var air := 1.0 - exp(-3.6 * spread * dt)
	var relaxed := lerpf(down, minf(down, 12.0), air)
	var drop := relaxed + AIR_GRAVITY * (1.0 + .30 * tuck - .48 * spread) * dt
	var plane := Vector3(velocity.x, 0.0, velocity.z)
	# Open up to bleed vertical speed into forward carry. There is no upward lift.
	var carry := minf((down - relaxed) * .33, 9.0 * dt) * (1.0 - smoothstep(30.0, 51.0, plane.length()))
	var heading := plane.normalized() if plane.length_squared() > .25 else forward
	var entry := 6.2 * tuck * (1.0 - smoothstep(3.0, 12.0, plane.length())) * dt
	return plane + heading * (carry + entry) + Vector3.DOWN * drop

static func time_to_ground(clearance: float, vertical_speed: float) -> float:
	if is_inf(clearance):
		return INF
	return (vertical_speed + sqrt(vertical_speed * vertical_speed + 2.0 * AIR_GRAVITY * maxf(0.0, clearance))) / AIR_GRAVITY
