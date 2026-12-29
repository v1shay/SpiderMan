extends RefCounted
## One press owns one parry, then at most two blocks. Holding through
## exhaustion cannot re-arm the guard when the lockout expires.
const PARRY := .15
const COUNTER := .60
const FRONT := .5
var active := false
var held := false
var age := 0.
var blocks := 0
var locked := 0.
var counter_left := 0.
var credit_at := -INF
var attacker: Node
var parried := false

func press() -> void:
	if held: return
	held = true
	if locked > 0. or active: return
	active = true
	parried = false
	age = 0.
	blocks = 0

# A short tap still covers the original parry window. Only a physically
# held key can block after it or claim the H + Q chord.
func key_up() -> void:
	held = false
	if parried or age > PARRY+.000001: active = false

func release() -> void:
	held = false
	active = false

func _exhaust() -> void:
	active = false
	locked = .45

func step(dt: float) -> void:
	locked = maxf(0.,locked-dt)
	counter_left = maxf(0.,counter_left-dt)
	if counter_left < .000001: attacker = null
	if active:
		age += dt
		if not held and age > PARRY+.000001: active = false
		elif age >= .9-.000001: _exhaust()

func resolve(kind: String, source: Node, front_dot: float) -> String:
	if kind == "bullet" or not source or front_dot < FRONT or not active: return "hit"
	if age <= PARRY+.000001 and not parried:
		parried = true
		if not held: active = false
		attacker = source
		counter_left = COUNTER
		return "parry"
	blocks += 1
	if blocks >= 2: _exhaust()
	return "block"

func counter_target() -> Node:
	if is_instance_valid(attacker) and not attacker.dead and counter_left > 0.: return attacker
	return null

func reset() -> void:
	release()
	credit_at = -INF
	attacker = null
	counter_left = 0.
	locked = 0.
	age = 0.
	blocks = 0
	parried = false
