extends RefCounted
## One opening per crew. Losing sight stops qualifying new encounters but
## doesn't interrupt an opening already in progress.
enum State { IDLE, ASSISTING, SPENT }
const RANGE := 15.
# Accumulating fixed ticks can land just below a time boundary.
const TIME_EPSILON := 1e-9
var state := State.IDLE
var _age := 0.
var _slow_time := 0.
var _released := 0
var blocked: Callable
var _line_scale := 1.

func reset() -> void:
	state = State.IDLE
	_age = 0.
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
		_age += dt
		if _age >= 8. - TIME_EPSILON or nearest > 22.:
			state = State.SPENT

func assisted() -> bool:
	# Traversal can catch a held line before training's first post-menu tick.
	return state == State.ASSISTING and not (blocked.is_valid() and blocked.call())

func catch_scale() -> float:
	if not assisted(): return 1.
	return .38 if _released == 0 else .50

func release() -> void:
	if state != State.ASSISTING: return
	_released += 1
	if _released == 2: state = State.SPENT

## Latch only on a successful web attachment, never on cast or alert.
func attach(pole: bool) -> void:
	_line_scale = 1. if pole else catch_scale()

func line_scale() -> float:
	return _line_scale if assisted() else 1.

func detach() -> void:
	if _line_scale < 1.: release()
	_line_scale = 1.
