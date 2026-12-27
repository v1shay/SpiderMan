extends RefCounted
## Combat time only. Traversal never consults this meter.
const MEDIUM := 150
const HEAVY := 400
const FULL := 650
const COST := [5., 15., 30., 30.]
const RECOVERY := [.19, .33, .50, .65]
const LABEL := ["LIGHT", "MEDIUM", "HEAVY", "FULL"]
const REPEAT_RESET := 1.5
const SHOT_WAIT := 1.
const BARRAGE_WAIT := 30.
var stamina := 100.
var rest := 0.
var shot := 0.
var ultimate := 0.
var exhaustion := 0.
var charging := false
var pressed_at := 0
var repeated := 0
var previous := ""
var idle := 0.

static func tier(ms: int) -> int:
	if ms >= FULL: return 3
	if ms >= HEAVY: return 2
	if ms >= MEDIUM: return 1
	return 0

func tick(dt: float) -> void:
	shot = maxf(0., shot-dt)
	ultimate = maxf(0., ultimate-dt)
	exhaustion = maxf(0., exhaustion-dt)
	var regen := maxf(0., dt-rest)
	rest = maxf(0., rest-dt)
	stamina = minf(100., stamina+regen*25.)
	idle += dt
	if idle >= REPEAT_RESET:
		previous = ""
		repeated = 0

func spend(level: int) -> bool:
	if stamina < COST[level]:
		exhaustion = .5
		return false
	stamina -= COST[level]
	rest = .8
	idle = 0.
	return true

static func key(direction: int, level: int, line: bool) -> String:
	return "%d/%d/%d" % [direction, mini(level,2), int(line)]

# Count the input, not the take. A missed alternative can't restore damage.
func confirm(intent: String) -> float:
	repeated = mini(5, repeated+1) if previous == intent else 0
	previous = intent
	idle = 0.
	return (5-repeated)/5.

static func power(base: int, ms: int) -> int:
	var weight := clampf((base-12.) / 20., 0., 1.)
	if ms < MEDIUM: return roundi(lerpf(9., 12., weight))
	if ms < HEAVY: return roundi(16.+weight*4.+4.*(ms-MEDIUM)/(HEAVY-MEDIUM))
	return roundi(30.+weight*5.+14.*clampf((ms-HEAVY)/float(FULL-HEAVY),0.,1.))
