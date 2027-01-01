extends RefCounted
## Non-blocking poses in the gap between actions. Training still owns input,
## hit reactions and attack recovery. Traversal still owns all displacement.
const Moves = preload("res://combat/moves.gd")
const Opening = preload("res://combat/opening.gd")
const Roof = preload("res://combat/training_roof.gd")
const Rhythm = preload("res://combat/rhythm.gd")

const Review = preload("res://combat/review_gs.gd")
# Despite the source names, these clips have a running flight phase.
# Measured toe travel in m/s during the planted part of the fitted stride.
const RUN := ["Combat walk","B20","H38","H04"]
const PACE := {"Combat walk":4.85,"B20":7.38,"H38":7.23,"H04":7.36}
const LAND := ["Combat landing","P03","P04"]
const GUARD := ["Stance","P02"]
const LOOP := ["B20","H38","P02","H04"]
# Start on the recovery of each landing. The controller has already
# finished the drop and the inverted entry when touchdown is reported.
const TOUCHDOWN := {"P03": .55, "P04": 2.40}
var _turns := {}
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

func _variant(arena, options: Array) -> String:
	if arena.gwen_trial: return options[0]
	if arena.review_trial:
		var preferred: String = arena.review_trial.selected()
		if preferred in options: return preferred
		for id in options:
			if id in arena.review_trial.ids: return id
		return options[0]
	if _clip in options and options[0] in ["Combat walk","Stance"]: return _clip
	var index: int = _turns.get(options[0],0)
	_turns[options[0]] = (index+1)%options.size()
	return options[index]

func _play_context(hero, id: String, heading: Vector3, rate: float) -> void:
	# Cache separately from a solo preview, which always plays start to end.
	var key := "training_"+id+"_context"
	if not hero.prepared.has_animation(key):
		var source := Review.BANK.get_animation(id)
		var start: float = TOUCHDOWN.get(id,0.)
		var span := Vector3(start,source.length,source.length-start)
		var clip := Review.Motion.retarget_span(hero,source,span,false)
		if id in LOOP: clip.loop_mode = Animation.LOOP_LINEAR
		hero.prepared.add_animation(key,clip)
	hero.training_heading = heading
	hero.current = key
	hero.current_venom = ""
	hero.player.speed_scale = rate
	hero.player.play("motion/"+key,.08)
	hero.player.seek(0.,true)

func _choose(arena, landed: bool, speed: float) -> String:
	var body = arena.body
	if not body.grounded or not body.anchor.is_empty() or arena.pending or arena.rhythm.charging:
		return ""
	if arena.web not in [arena.Web.NONE, arena.Web.LOOSE]: return ""
	var on_roof := Roof.over_deck(body.global_position)
	if body._move_intent.length_squared() >= .02:
		# Let traversal handle its planted walk, turn, idle and footstep
		# timing. A little hysteresis keeps a jog from restarting on a turn.
		var threshold := 3.6 if _clip in RUN else 4.1
		if on_roof and speed > threshold and speed <= 9. and _near_fight(arena):
			return _variant(arena,RUN)
		return ""
	if speed >= 1.: return ""
	if on_roof:
		if landed and (_near_fight(arena) or arena.cleared > 0.): return _variant(arena,LAND)
		if (_clip in LAND or _clip == "Power pose") and body.hero.player.is_playing(): return _clip
		# Allow the last strike to finish. Don't celebrate on a late return.
		if not _celebrated and arena.cleared > arena.REMATCH - 2.:
			_celebrated = true
			return "Power pose"
	if arena.gwen_trial: return ""
	return _variant(arena,GUARD) if arena.combo_left > 0. and arena.cleared <= 0. else ""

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
	var heading: Vector3 = arena.forward if next in GUARD else body.facing
	var rate := 1.
	if next in RUN:
		heading = body.velocity.slide(Vector3.UP).normalized()
		rate = clampf(speed / PACE[next], .45, 1.8)
	elif next == "Stance":
		rate = Rhythm.COMBAT_RATE
	if next != _clip:
		if Review.BANK.has_animation(next): _play_context(hero,next,heading,rate)
		else: Moves.play(hero, next, false, heading, false, rate)
		_clip = next
		arena.stance = true
	else:
		hero.training_heading = heading
		hero.player.speed_scale = rate
	hero.player.advance(dt)
