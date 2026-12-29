extends RefCounted
## A first tap is always ordinary movement. A second press consumes the pair.
const BANK = preload("res://combat/dodges.res")
const TAP_MS := 250
const CHORD_MS := 80
# Each pair alternates independently. Reflection aligns the source with the key.
# The last field is horizontal travel in metres.
const OPTIONS = {
	KEY_W: [["Dive roll", false, 3.2], ["Twist flip", false, 3.6]],
	KEY_A: [["Cartwheel", false, 3.0], ["Low spin", true, 2.5]],
	KEY_S: [["Backflip", false, 2.7], ["Back roll", false, 2.4]],
	KEY_D: [["Side spring", true, 3.0], ["Duck under", false, 2.5]],
}

var first := 0
var first_at := 0
var forward_at := -1000
var rolling_key := 0
var released := false
var alternate := {}
var travel := Vector3.ZERO

func clear_tap() -> void:
	first = 0
	released = false

func release(key: int) -> void:
	if key == first: released = true

func press(key: int, now: int) -> bool:
	forward_at = -1000
	if first == key and released and now-first_at <= TAP_MS:
		clear_tap()
		if key == KEY_W: forward_at = now
		return true
	first = key
	first_at = now
	released = false
	return false

func launch_chord(now_ms: int) -> bool:
	return not credited and now_ms >= forward_at and now_ms-forward_at <= CHORD_MS

func choose(key: int, look: Vector3) -> Array:
	rolling_key = key
	var index: int = alternate.get(key, 0)
	alternate[key] = 1-index
	var row: Array = OPTIONS[key][index]
	var right := look.cross(Vector3.UP)
	match key:
		KEY_W: travel = look
		KEY_A: travel = -right
		KEY_S: travel = -look
		KEY_D: travel = right
	travel *= row[2]
	return row

## Move with the push-off. Leave time to plant the feet before handing back.
static func progress(phase: float) -> float:
	return smoothstep(0., .91, phase)

## The standing damage capsule can't duck or tumble with the mesh.
static func evades(age: float) -> bool:
	return age >= .05 and age < .32

var departure := Vector3.ZERO
var attacker: Node
var credited := false
var cue := 0.

func begin(feet: Vector3) -> void:
	departure = feet
	attacker = null
	credited = false
	cue = 0.

func perfect(age: float) -> bool:
	return not credited and age >= .05-.000001 and age <= .26+.000001

func claim(who: Node) -> void:
	attacker = who
	credited = true
	cue = .40
