extends RefCounted
## Combat time only. Traversal never consults this meter.
const COMBAT_RATE := .90
const MEDIUM := 120
const HEAVY := 300
const FULL := 500
const COST := [5., 10., 18., 18.]
const RECOVERY := [.18, .24, .32, .38]
const PLAYBACK := [1.13, 1.05, 1., .95]
const LABEL := ["LIGHT", "MEDIUM", "HEAVY", "FULL"]
const SHOT_WAIT := .65
const BARRAGE_WAIT := 30.
var stamina := 100.
var rest := 0.
var shot := 0.
var ultimate := 0.
var exhaustion := 0.
var charging := false
var pressed_at := 0

static func tier(ms: int) -> int:
	if ms >= FULL: return 3
	if ms >= HEAVY: return 2
	if ms >= MEDIUM: return 1
	return 0

static func web_push(shot: Vector3, offset: Vector3, tap: bool) -> Vector3:
	var flat := shot.slide(Vector3.UP).normalized()
	if not tap or offset.length_squared() > 9.: return flat * 5.
	var away := offset.slide(Vector3.UP)
	return (flat if away.is_zero_approx() else away.normalized()) * 6.

func tick(dt: float) -> void:
	shot = maxf(0., shot-dt)
	ultimate = maxf(0., ultimate-dt)
	exhaustion = maxf(0., exhaustion-dt)
	var regen := maxf(0., dt-rest)
	rest = maxf(0., rest-dt)
	stamina = minf(100., stamina+regen*25.)

func spend(level: int) -> bool:
	if stamina < COST[level]:
		exhaustion = .5
		return false
	stamina -= COST[level]
	rest = .55
	return true

static func key(direction: int, level: int, line: bool) -> String:
	return "%d/%d/%d" % [direction, mini(level,2), int(line)]

static func power(base: int, ms: int) -> int:
	var weight := clampf((base-12.) / 20., 0., 1.)
	if ms < MEDIUM: return roundi(lerpf(9., 12., weight))
	if ms < HEAVY: return roundi(16.+weight*4.+4.*(ms-MEDIUM)/(HEAVY-MEDIUM))
	return roundi(30.+weight*5.+14.*clampf((ms-HEAVY)/float(FULL-HEAVY),0.,1.))
