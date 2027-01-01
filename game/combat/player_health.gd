extends RefCounted
## Spider-Man's side of the fight: health, bullet wounds, reactions, the fall after
## a shot, and the restart. `arena` is training.gd.
const Reactions = preload("res://combat/reactions.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const Moves = preload("res://combat/moves.gd")
const FULL := 100.
# The second bullet ends the run, however much health is left.
const WOUNDS := 2
const REST := 5.
const REFILL := 12.
# A fall this long after being shot is fatal unless he catches himself.
const DEADLY_DROP := 10.
const RESTART := 2.6
var arena
var health := FULL
var wounds := 0
var calm := 0.
var grace := 0.
# "", "flinch", "down", "up" or "dead"
var state := ""
var clock := 0.
var falling := false
var top := 0.
var cause := ""
var flash := 0.
var turn := 0
var last_contact := {}

func setup(owner_arena) -> void:
	arena = owner_arena

func limit() -> float:
	return FULL if wounds == 0 else FULL*.5

func reset() -> void:
	if state != "": _free()
	last_contact = {}
	health = FULL
	wounds = 0
	calm = 0.
	grace = 0.
	falling = false
	arena.body.reeling = false
	cause = ""
	flash = 0.

## The roof is clear, so the wounds are treated.
func treat() -> void:
	wounds = 0
	calm = REST

func busy() -> bool:
	return state != ""

func open() -> bool:
	return state in ["", "flinch"] and grace <= 0.

func hurt(kind: String, amount: int, way: Vector3, move := "", at := Vector3.INF) -> bool:
	if state in ["down", "up", "dead"] or grace > 0.: return false
	var body = arena.body
	var flat := way.slide(Vector3.UP).normalized()
	if flat.is_zero_approx(): flat = -body.facing
	health = maxf(0., health-amount)
	calm = 0.
	flash = 1.
	var point: Vector3 = at if at.is_finite() else body.global_position+Vector3.UP
	var offset: Vector3 = point-body.global_position
	var zone := Hitbox.HEAD if offset.y > 1.42 else (Hitbox.LEG if offset.y < .8 else Hitbox.BODY)
	var side := offset.dot(flat.cross(Vector3.UP))
	var mirror := side < 0. if absf(side) > .04 else move in ["Jab","Gut hook","Front kick"]
	if kind == "bullet": move = "Bullet"
	var key := "" if arena.get("gwen_trial") else Reactions.incoming(move,health <= 0.)
	last_contact = Reactions.event(turn+1,body,move,0,zone,state,mirror,point,key,true)
	arena.cancel()
	if kind == "bullet":
		wounds += 1
		if wounds >= WOUNDS: health = 0.
		falling = true
		top = body.global_position.y
		body.knock(flat*8.5 + Vector3.UP*3.4, .62)
	elif kind == "heavy":
		body.knock(flat*5., .34)
	else:
		body.knock(flat*2.6, .2)
	var review = arena.get("review")
	var body_hit: bool = zone == Hitbox.BODY and kind != "bullet" and body.grounded and flat.dot(body.facing) < -.3
	if review and body_hit and review.allows(arena,"B") and (arena.get("review_trial") or not key \
			or (kind == "light" and absf(side) < .15 and review.every("frontal"+str(health <= 0.),3))):
		state = "down" if health <= 0. else "flinch"
		var response := "B07" if health <= 0. else "B08"
		last_contact.response = response
		last_contact.outcome = "reviewed"
		review.Clip.play(body.hero,response,-flat,mirror,1. if health <= 0. else Reactions.RATE)
		clock = body.hero.player.current_animation_length
	elif key:
		state = "down" if kind == "bullet" or health <= 0. else "flinch"
		Reactions.play_hero(body.hero,key,mirror,-flat)
		clock = body.hero.player.current_animation_length
	elif health > 0.:
		if arena.get("gwen_trial"):
			_play("flinch","Hurt 2",flat,INF)
		else:
			var fallback := "Hurt 1" if mirror else "Hurt 2"
			_play("flinch", "Hurt heavy" if kind == "heavy" else fallback, flat, INF)
	turn += 1
	if health <= 0.: _die("SHOT DOWN" if kind == "bullet" else "KNOCKED OUT", flat)
	return true

func _play(next: String, clip: String, away: Vector3, time: float) -> void:
	state = next
	Moves.play(arena.body.hero, clip, false, -away, false, Reactions.RATE)
	clock = arena.body.hero.player.current_animation_length if is_inf(time) else time

func _die(why: String, away := Vector3.ZERO) -> void:
	cause = why
	# Keep the paired knockdown. A generic KO or a fatal fall after the
	# initial shot has released the player needs its own collapse.
	if state != "down":
		if away.is_zero_approx(): away = -arena.body.facing
		_play("down", "Defeat", away, INF)
	state = "dead"
	clock = RESTART
	falling = false
	arena.body.dazed = RESTART + .2

func _free() -> void:
	state = ""
	arena.body.dazed = 0.
	arena.body.hero.training_heading = Vector3.ZERO

func _caught() -> bool:
	var body = arena.body
	return (not body.anchor.is_empty() or body.wall_run.active or body.access.active() or body.grind.active
		or body.pole.active or body.web_moves.pulling() or body.web_moves.zipping() or body.facade.active
		or body.thread_gap.active or body.flow.wings.active or body.actions.skim
		or body.flow.draft_time > 0.)

## Off the roof, shot, and nothing below. The HUD asks for a web.
func must_catch() -> bool:
	return falling and state != "dead" and not arena.body.grounded and arena.body.global_position.y < arena.SITE.y - 1.2

func step(dt: float) -> void:
	var body = arena.body
	grace = maxf(0., grace-dt)
	flash = maxf(0., flash-dt*1.8)
	calm += dt
	if state != "dead" and calm > REST: health = minf(limit(), health + REFILL*dt)
	if state != "": body.hero.player.advance(dt)
	body.reeling = falling
	if falling:
		top = maxf(top, body.global_position.y)
		if state != "down" and _caught(): falling = false
		elif body.grounded and (state != "down" or top - body.global_position.y > 2.):
			var drop: float = top - body.global_position.y
			falling = false
			if drop > DEADLY_DROP:
				health = 0.
				_die("YOU DIDN'T CATCH YOUR FALL")
	if state == "": return
	clock = maxf(0., clock-dt*(1. if state == "dead" else Reactions.RATE))
	match state:
		"flinch":
			if clock == 0.:
				grace = .25
				_free()
		"down":
			# In the air he gets his hands back as soon as the shock passes.
			if not body.grounded and body.dazed <= 0.:
				grace = .8
				_free()
			elif body.grounded:
				body.dazed = maxf(body.dazed, .1)
				if clock == 0.:
					_play("up", "Kip up", -body.hero.training_heading, INF)
					body.dazed = clock/Reactions.RATE
		"up":
			if clock == 0.:
				falling = false
				grace = 1.1
				_free()
		"dead":
			body.dazed = maxf(body.dazed, .1)
			if clock == 0.: arena.restart()

func try_recovery_counter(target: Node) -> bool:
	if state != "up" or clock > .200001 or health <= 0. or not target or target.dead: return false
	var delta: Vector3 = arena.body.global_position-target.global_position
	if delta.length() > 2.5 or not arena._clear_to(target): return false
	if target.velocity.dot(delta.normalized()) <= .1 and not target.strike: return false
	falling = false
	_free()
	return true
