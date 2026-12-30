extends RefCounted
## A powered crossing of the training deck. The two callbacks are supplied
## by training, which owns the crew and knows when combat is suspended.
const Roof = preload("res://combat/training_roof.gd")
const DashContact = preload("res://combat/dash_contact.gd")
const MARGIN := .75
const DECK := 56.82
var crew: Callable
var acquire: Callable
var kind := ""
var power := 0.
var heading := Vector3.ZERO
var target: Node3D
var _homing := false
var age := 0.
var duration := 0.
var _start_y := 0.
var _lift := 0.
var _distance := 0.

func available() -> bool:
	return crew.is_valid() and crew.call()

func begin(player: CharacterBody3D, move: String, victim: Node3D, strength: float) -> void:
	kind = move
	power = strength
	target = victim
	_homing = victim != null
	age = 0.
	_start_y = player.global_position.y
	heading = player.look
	_distance = 8.
	if target:
		var line := (target.global_position-player.global_position).slide(Vector3.UP)
		if not line.is_zero_approx(): heading = line.normalized()
		_distance = line.length()
	# Leave room to come down onto a nearby opponent. Across the roof,
	# spend the extra time on forward travel with only a small rise.
	var close := 1.-smoothstep(3., 13., _distance) if target else 0.
	_lift = lerpf(.32, 2.25, close)
	var speed := lerpf(44., 68., power) if kind == "sling" else 60.
	duration = .32 + _distance/speed if target else .32
	player.velocity = Vector3.ZERO
	player.grounded = false

func stop(player: CharacterBody3D, hit := false) -> void:
	if kind.is_empty(): return
	kind = ""
	target = null
	# Finish the descent after a slam without retaining forward thrust.
	player.velocity = Vector3.UP*clampf(player.velocity.y, -8., 0.) if hit else Vector3.ZERO
	player.dash_age = INF

static func supported(player: CharacterBody3D, at: Vector3) -> bool:
	at.y = DECK
	if not Roof.over_deck(at): return false
	var floor_hit: Dictionary = player.street.hit(at+Vector3.UP*.55, at-Vector3.UP*.55)
	return not floor_hit.is_empty() and floor_hit.normal.y >= .7

# Look past this slice in its direction of travel. Starting inside the
# margin still permits an inward step. Preserve a purely vertical descent.
static func limit(at: Vector3, motion: Vector3, support: Callable) -> Vector3:
	if not support.call(at): return Vector3.ZERO
	var flat := motion.slide(Vector3.UP)
	var distance := flat.length()
	if distance < .0001: return motion
	var course := flat/distance
	var safe := 0.
	while safe < distance+MARGIN:
		var probe := minf(safe+.25, distance+MARGIN)
		if not support.call(at+course*probe):
			while probe-safe > .005:
				var mid := (safe+probe)*.5
				if support.call(at+course*mid): safe = mid
				else: probe = mid
			return motion*clampf((safe-MARGIN)/distance, 0., 1.)
		safe = probe
	return motion

# Move the real capsule once. Wall slides, vaults and stored swing impulses
# never become part of a charge. The building guard still has final veto.
func advance(player: CharacterBody3D, dt: float) -> Dictionary:
	if dt <= 0.: return {}
	if not available() or (_homing and (not is_instance_valid(target) or target.dead)):
		stop(player)
		return {}
	var start := player.global_position
	var elapsed := minf(dt, duration-age)
	var t := (age+elapsed)/duration
	var flat := heading*_distance*(elapsed/duration)
	if target:
		var line := (target.global_position-start).slide(Vector3.UP)
		if not line.is_zero_approx(): heading = line.normalized()
		# Follow lateral movement each tick, without ever crossing the target
		# center or teleporting after a sudden change of position.
		var fraction := elapsed/(duration-age)
		# On a slam, lift first and cover more ground on the way down.
		if _lift >= 1.: fraction *= (t+age/duration)/(1.+age/duration)
		flat = heading*minf(maxf(0., line.length()-.32)*fraction, 78.*elapsed)
	var feet := DECK+.045
	if target: feet = maxf(feet, target.global_position.y+.045)
	var height := lerpf(_start_y, feet, t)+4.*_lift*t*(1.-t)
	var wanted := flat+Vector3.UP*(height-start.y)
	var motion := limit(start, wanted, func(at): return supported(player, at))
	var contact := player.move_and_collide(motion, false, .015) if not motion.is_zero_approx() else null
	var segment := {}
	# Inside arm's reach the upward wind-up can already overlap a guard.
	# The descending strike owns that contact, not the initial lift.
	if _lift < 1. or motion.y <= 0.:
		segment = DashContact.clip(start, player.global_position, motion, contact, age, age+elapsed, 0., duration)
	age += elapsed
	player.velocity = (player.global_position-start)/dt
	if contact or not motion.is_equal_approx(wanted) or age >= duration-.000001:
		age = duration
	return segment
