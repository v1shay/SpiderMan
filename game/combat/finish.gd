extends RefCounted
## Only a confirmed strike can reserve the same opponent for a follow-up.
## Both fists must land on an enforcer.
const PRESSURE := [5,10,20,20]
const MOVES := {
	"Wall restraint":"Wire drive", "Air smash":"Axe kick", "Disarm":"Reel catch",
	"Collision":"Swing kick", "Reversal":"Turning palm", "Guard break":"Body one-two",
	"Takedown":"Power hook",
}
var arena
var focus := 0
var pending: Node
var attempted := {}
var target: Node
var kind := ""
var second: Node
var first_hit := false
var emphasis := 0.
var last_direction := -1
var last_tier := -1
var last_hit := -INF

func cancel() -> void:
	pending = null
	target = null
	second = null
	kind = ""
	first_hit = false
	emphasis = 0.
	arena.body.combat_push = 0.

func clear() -> void:
	cancel()
	focus = 0
	attempted.clear()
	last_hit = -INF
	for who in arena.targets: who.reset_structure()

func step(dt: float) -> void:
	for who in arena.targets:
		if who.broken <= 0.: continue
		who.broken -= dt
		if who.broken <= .000001:
			attempted.erase(who)
			if pending == who: pending = null
			who.reset_structure()
	emphasis = maxf(0.,emphasis-dt)
	arena.body.combat_push = .15*smoothstep(0.,.22,emphasis)

func strike(who: Node, direction: int, tier: int, timed: bool, speed: float) -> void:
	var varied: bool = arena.combat_time-last_hit <= arena.LINK_TIME and (direction != last_direction or tier != last_tier)
	last_hit = arena.combat_time
	last_direction = direction
	last_tier = tier
	reward(who,timed,varied,false,speed,PRESSURE[tier])

func reward(who: Node, timed: bool, varied: bool, evaded: bool, speed: float, pressure: int) -> void:
	var gain := 20 if evaded else 10*int(timed)+5*int(varied)+5*int(speed >= 8.)
	focus = mini(100,focus+gain)
	if who.dead or who.broken > 0.: return
	who.structure = maxi(0,who.structure-pressure)
	if who.structure == 0:
		who.broken = 2.5
		if not who.downed() and who.state != "react" and who.bound <= 0.:
			var travel: Vector3 = who.velocity
			who.stun(who.broken)
			who.velocity = travel

func _near(who: Node) -> bool:
	return (is_instance_valid(who) and who in arena.targets and not who.dead and who.broken > 0.
		and focus >= 50 and arena.body.global_position.distance_squared_to(who.global_position) <= 6.25
		and arena._clear_to(who))

func _partner(who: Node) -> Node:
	for other in arena.targets:
		if other == who or other.dead: continue
		var gap: Vector3 = other.global_position-who.global_position
		if gap.length() < 2.5 and absf(gap.y) < .8 and arena.squad.sight(who.chest(),other.chest()):
			return other
	return null

func _wall(who: Node) -> bool:
	return not arena.environment.wall_at(who.global_position,who.global_position-arena.body.global_position).is_empty()

func offer(who: Node) -> String:
	if not _near(who): return ""
	if _wall(who): return "Wall restraint"
	if who.state == "fall" and not who.is_on_floor(): return "Air smash"
	if who.armed: return "Disarm"
	if _partner(who): return "Collision"
	var offset: Vector3 = who.global_position-arena.body.global_position
	if offset.dot(arena.body.facing) < -.1: return "Reversal"
	return "Guard break" if who.heavy else "Takedown"

func reserve(who: Node) -> void:
	if not _near(who) or attempted.has(who): return
	attempted[who] = true
	pending = who

func take() -> Node:
	var who := pending
	pending = null
	if target or not _near(who) or arena.health.busy() or arena.body.combat_dodging: return null
	if not arena.body.anchor.is_empty() or not arena._can_attack(): return null
	if arena.rhythm.charging or arena.throwables.active: return null
	if arena.pending:
		if arena.pending != KEY_R or arena.queued_direction or arena.queued_ms >= arena.Rhythm.MEDIUM: return null
		if arena.queued_target and arena.queued_target != who: return null
	if arena.body._move_intent.dot(who.global_position-arena.body.global_position) < -.1: return null
	return who

func commit(who: Node, style: String) -> bool:
	if target or not style or offer(who) != style: return false
	target = who
	kind = style
	if kind == "Collision": second = _partner(who)
	return true

func move_name() -> String:
	if target.heavy: return "Body one-two"
	if target.downed() and kind != "Air smash": return "Palm slam"
	return MOVES[kind]

func contact(who: Node, part: int, at: Vector3) -> void:
	arena.contact = true
	if who != target or not _near(who): return
	if kind == "Wall restraint" and not _wall(who): return
	if kind == "Air smash" and (who.is_on_floor() or who.state != "fall"): return
	if kind == "Disarm" and not who.armed: return
	if kind == "Collision" and (not is_instance_valid(second) or second.dead or
			second.global_position.distance_to(who.global_position) > 2.5 or not arena.squad.sight(who.chest(),second.chest())): return
	if who.heavy and arena.beat == 0:
		who.hit(0,Vector3.ZERO,"light",part,arena.move,arena.beat,arena.mirrored,at)
		first_hit = true
		arena._impact(who,at,.045,.65)
		return
	if who.heavy and not first_hit: return
	var push: Vector3 = arena.forward*5.
	match kind:
		"Wall restraint": push = arena.forward*11.
		"Air smash":
			who.ground_bounce = true
			push = Vector3.DOWN*10.
		"Disarm": who.disarm()
		"Collision": push = (second.global_position-who.global_position).slide(Vector3.UP).normalized()*13.
		"Reversal": push *= 1.6
	focus -= 50
	who.hit(ceili(who.health),push,"down",part,arena.move,arena.beat,arena.mirrored,at)
	if kind == "Collision": arena.environment.throw_body(who,true)
	if kind == "Wall restraint": arena.environment.pin_on_impact(who)
	arena.connected = true
	arena.caption = kind.to_upper()
	arena.combo_left = 1.15
	arena._impact(who,at,.075,1.25)
	arena.cinematic.trigger()
	emphasis = .30
	arena.body.combat_push = .15
	target = null
