extends RefCounted
## One opening per crew. Losing sight stops qualifying new encounters but
## doesn't interrupt an opening already in progress.
enum State { IDLE, ASSISTING, SPENT }
const RANGE := 15.
# Accumulating fixed ticks can land just below a time boundary.
const TIME_EPSILON := 1e-9
# Roof attacks remain available after both assisted web catches are spent.
var charge := preload("res://combat/roof_charge.gd").new()
# Traversal offers the current swing press to training on the combat deck.
var swing: Callable
var kicking := false
# Latch the route through camera turns, hitstop and recovery until release.
enum Mouse { DEFAULT, WEB, SWING }
var mouse := Mouse.DEFAULT
var mouse_web: bool:
	get: return mouse == Mouse.WEB
var state := State.IDLE
var incoming := Vector3.ZERO
var guarding_landing := false
var outward_time := 0.
var _slow_time := 0.
var _released := 0
var blocked: Callable
var _line_scale := 1.

func reset() -> void:
	mouse = Mouse.DEFAULT
	kicking = false
	incoming = Vector3.ZERO
	state = State.IDLE
	guarding_landing = false
	outward_time = 0.
	_slow_time = 0.
	_released = 0
	_line_scale = 1.

func suspend() -> void:
	_slow_time = 0.

func update_alert(dt: float, alert: bool, nearest: float, grounded: bool, speed: float) -> void:
	_slow_time = _slow_time + dt if nearest <= RANGE and speed < 12. else 0.
	update(dt, alert and (grounded or _slow_time >= .25 - TIME_EPSILON), nearest)

func update(dt: float, engaged: bool, nearest: float) -> void:
	if state == State.IDLE and engaged and nearest <= RANGE:
		state = State.ASSISTING
	if state == State.ASSISTING:
		if nearest > 22.:
			state = State.SPENT

func assisted() -> bool:
	# Traversal can catch a held line before training's first post-menu tick.
	return state == State.ASSISTING and not (blocked.is_valid() and blocked.call())

func catch_scale() -> float:
	if not assisted(): return 1.
	return .20 if _released == 0 else .40

func release() -> void:
	if state != State.ASSISTING: return
	_released += 1
	if _released == 2: state = State.SPENT

## Latch only on a successful web attachment, never on cast or alert.
func attach(pole: bool, approach := Vector3.ZERO) -> void:
	incoming = approach
	_line_scale = 1. if pole else catch_scale()
	guarding_landing = _line_scale == .20
	outward_time = 0.

func line_scale() -> float:
	return _line_scale if assisted() else 1.

func detach() -> void:
	if _line_scale < 1.: release()
	_line_scale = 1.


func edge_factor(supported_m: float, outward: bool) -> float:
	if not outward or not assisted() or not guarding_landing: return 1.
	return smoothstep(0.,4.,supported_m)

func steer_exit(dt: float, outward: bool) -> void:
	outward_time = outward_time+dt if outward and _line_scale == .40 else 0.

func release_scale() -> float:
	return 1. if outward_time >= .20-TIME_EPSILON else line_scale()

func attack_velocity(current: Vector3) -> Vector3:
	if guarding_landing and assisted() and incoming.length_squared() > current.length_squared(): return incoming
	return current
