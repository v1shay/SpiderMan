extends RefCounted
## Only a damaging final beat can shorten a strike's recovery.
const Moves = preload("res://combat/moves.gd")
const RECOVERY_FRACTION := [.25, .30, .40, .45]

static func ready(age: float, impact: float, duration: float, level: int, final_hit: bool, landed: bool, spent: bool) -> bool:
	return final_hit and landed and not spent and age >= lerpf(impact, duration, RECOVERY_FRACTION[level])

# Position and input have already picked the family. Ground distance bands
# share one route, just as they share the strike rotation.
const ROUTES := {
	"Cross": {"ground1": "Body one-two"},
	"Body one-two": {"ground2": "Power hook", "back1": "Side kick"},
	"Straight": {"up0": "Uppercut"},
	"Uppercut": {"juggle0": "Flip kick"},
	"Side kick": {"down2": "Palm slam"},
	"Cross jab": {"hook1": "Double hook"},
	"Double hook": {"ground2": "Turning heel"},
}

static func preferred(previous: String, group: String, level: int) -> Array:
	if not ROUTES.has(previous): return []
	var family := "ground" if group in ["close", "mid", "far"] else group
	var next: String = ROUTES[previous].get(family + str(level), "")
	return [next] if next in Moves.pool(group, level) else []
