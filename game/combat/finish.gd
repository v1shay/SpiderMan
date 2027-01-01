extends RefCounted
## Only a confirmed strike can reserve the same opponent for a follow-up.
## Both fists must land on an enforcer.
const PRESSURE := [12,18,28,28]
const MOVES := {
	"Wall restraint":"Drive", "Disarm":"Reel catch",
	"Collision":"Swing kick", "Reversal":"Turning palm", "Guard break":"Body one-two",
	"Takedown":"Inverted finish",
}
var arena
var focus := 0
var pending: Node
var attempted := {}
var target: Node
var kind := ""
var second: Node
var first_hit := false
var last_direction := -1
var last_tier := -1
var last_hit := -INF

func cancel() -> void:
	pending = null
	target = null
	second = null
	kind = ""
	first_hit = false

func clear() -> void:
	cancel()
	focus = 0
	attempted.clear()
	last_hit = -INF
	for who in arena.targets: who.reset_structure()

func step(dt: float) -> void:
	for who in arena.targets:
		if who.broken <= 0. or (who == target and arena.move == "B13"): continue
		who.broken -= dt
		if who.broken <= .000001:
			attempted.erase(who)
			if pending == who: pending = null
			who.reset_structure()

func strike(who: Node, direction: int, tier: int, timed: bool, speed: float) -> void:
	var varied: bool = arena.combat_time-last_hit <= arena.LINK_TIME and (direction != last_direction or tier != last_tier)
	last_hit = arena.combat_time
	last_direction = direction
	last_tier = tier
	reward(who,timed,varied,false,speed,PRESSURE[tier])

func reward(who: Node, timed: bool, varied: bool, evaded: bool, speed: float, pressure: int) -> void:
	var gain := 20 if evaded else 15*int(timed)+20*int(varied)+5*int(speed >= 8.)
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
	# A sweep also enters fall at deck height and can still earn a grounded finish.
	if who.state == "fall" and not who.is_on_floor() and (who.position.y > who.home.y+.3 or who.velocity.y > 1.5): return ""
	if who.armed: return "Disarm"
	if _partner(who): return "Collision"
	var offset: Vector3 = who.global_position-arena.body.global_position
	if offset.dot(arena.body.facing) < -.1: return "Reversal"
	return "Guard break" if who.heavy else "Takedown"

func reserve(who: Node) -> void:
	if not _near(who) or attempted.has(who): return
	pending = who

func take() -> Node:
	var who := pending
	pending = null
	if target or not _near(who) or arena.health.busy() or arena.body.combat_dodging: return null
	if not arena.body.anchor.is_empty() or not arena._can_attack(): return null
	if arena.throwables.active: return null
	if arena.pending:
		if arena.pending != KEY_R: return null
		if arena.queued_target and arena.queued_target != who: return null
	if arena.body._move_intent.dot(who.global_position-arena.body.global_position) < -.1: return null
	attempted[who] = true
	return who

func commit(who: Node, style: String) -> bool:
	if target or not style or offer(who) != style: return false
	target = who
	kind = style
	if kind == "Collision": second = _partner(who)
	return true

func move_name() -> String:
	if target.heavy: return "Body one-two"
	if target.downed(): return "Palm slam"
	return MOVES[kind]

func contact(who: Node, part: int, at: Vector3) -> void:
	arena.contact = true
	if who != target or not _near(who): return
	if kind == "Wall restraint" and not _wall(who): return
	if kind == "Disarm" and not who.armed: return
	if kind == "Collision" and (not is_instance_valid(second) or second.dead or
			second.global_position.distance_to(who.global_position) > 2.5 or not arena.squad.sight(who.chest(),second.chest())): return
	if (who.heavy or arena.move == "Inverted finish") and arena.beat == 0:
		who.hit(0,Vector3.ZERO,"light",part,arena.move,arena.beat,arena.mirrored,at)
		first_hit = true
		arena._impact(who,at,.045,.65)
		return
	if (who.heavy or arena.move == "Inverted finish") and not first_hit: return
	var push: Vector3 = arena.forward*5.
	match kind:
		"Wall restraint": push = arena.forward*11.
		"Disarm": who.disarm()
		"Collision": push = (second.global_position-who.global_position).slide(Vector3.UP).normalized()*13.
		"Reversal": push *= 1.6
	focus -= 50
	var damage := ceili(who.health)
	who.hit(damage,push,"down",part,arena.move,arena.beat,arena.mirrored,at)
	arena.chain += 1
	arena.total += damage
	if kind == "Collision" and arena.move != "B13": arena.environment.throw_body(who,true)
	if kind == "Wall restraint": arena.environment.pin_on_impact(who)
	arena.connected = true
	arena.caption = kind.to_upper()
	arena.combo_left = 1.15
	arena._impact(who,at,.075,1.25,"finish")
	target = null
