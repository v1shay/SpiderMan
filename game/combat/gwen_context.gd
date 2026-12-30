extends RefCounted
## Non-blocking poses in the gap between actions. Training still owns input,
## hit reactions and attack recovery. Traversal still owns all displacement.
const Moves = preload("res://combat/moves.gd")
const Opening = preload("res://combat/opening.gd")
const Roof = preload("res://combat/training_roof.gd")
const Rhythm = preload("res://combat/rhythm.gd")

var _clip := ""
var _airtime := 0.
# Only a new crew can rearm the pose, even if a menu cancels playback.
var _celebrated := false

func reset() -> void:
	_clip = ""
	_airtime = 0.

func _near_fight(arena) -> bool:
	if arena.targets.is_empty(): return false
	if arena.combo_left > 0.: return true
	var at: Vector3 = arena.body.global_position
	for who in arena.targets:
		if not who.dead and who.global_position.distance_squared_to(at) <= Opening.RANGE * Opening.RANGE:
			return true
	return false

func _choose(arena, landed: bool, speed: float) -> String:
	var body = arena.body
	if not body.grounded or not body.anchor.is_empty() or arena.pending or arena.rhythm.charging:
		return ""
	if arena.web not in [arena.Web.NONE, arena.Web.LOOSE]: return ""
	var on_roof := Roof.over_deck(body.global_position)
	if body._move_intent.length_squared() >= .02:
		if on_roof and speed > .22 and speed <= 2.5 and _near_fight(arena): return "Combat walk"
		return ""
	if speed >= 1.: return ""
	if on_roof:
		if landed and (_near_fight(arena) or arena.cleared > 0.): return "Combat landing"
		if _clip in ["Combat landing", "Power pose"] and body.hero.player.is_playing(): return _clip
		# Allow the last strike to finish. Don't celebrate on a late return.
		if not _celebrated and arena.cleared > arena.REMATCH - 2.:
			_celebrated = true
			return "Power pose"
		if arena.rhythm.exhaustion > 0.: return "Stunned"
	if arena.gwen_trial: return ""
	return "Stance" if arena.combo_left > 0. and arena.cleared <= 0. else ""

func step(arena, dt: float) -> void:
	var body = arena.body
	if arena.cleared <= 0.: _celebrated = false
	var landed: bool = body.grounded and _airtime > .13
	_airtime = 0. if body.grounded else _airtime + dt
	if not arena.stance: _clip = ""
	if arena.move or arena.object_action: return
	var speed: float = body.velocity.slide(Vector3.UP).length()
	var next := _choose(arena, landed, speed)
	var hero = body.hero
	if not next:
		if arena.stance: hero.training_heading = Vector3.ZERO
		arena.stance = false
		_clip = ""
		return
	var heading: Vector3 = arena.forward if next == "Stance" else body.facing
	var rate := 1.
	if next == "Combat walk":
		heading = body._move_intent.normalized()
		# G26 is a running stride. Slow the cycle for the 2.15 m/s walk.
		rate = clampf(speed / 3.6, .35, .75)
	elif next == "Stunned":
		# The existing half-second stamina warning is the only timer.
		rate = .60
	elif next == "Stance":
		rate = Rhythm.COMBAT_RATE
	if next != _clip:
		Moves.play(hero, next, false, heading, false, rate)
		_clip = next
		arena.stance = true
	else:
		hero.training_heading = heading
		hero.player.speed_scale = rate
	hero.player.advance(dt)
