extends RefCounted
## A link can omit the extra gameplay lockout after the authored clip.
const Catalog = preload("res://combat/catalog.gd")

static func ready(age: float, end: float, final_hit: bool, landed: bool, spent: bool) -> bool:
	return final_hit and landed and not spent and age >= end

# Position and input have already picked the family. Ground distance bands
# share one route, just as they share the strike rotation.
const ROUTES := {
	"Cross": {"ground0": "Body one-two"},
	"Body one-two": {"ground1": "Power hook", "back1": "Side kick"},
	"Straight": {"up0": "Uppercut"},
	"Uppercut": {"juggle1": "Flip kick"},
	"Side kick": {"down2": "Palm slam"},
	"Cross jab": {"hook0": "Double hook"},
	"Double hook": {"ground2": "Turning heel"},
}

static func preferred(previous: String, group: String, level: int) -> Array:
	if not ROUTES.has(previous): return []
	var family := Catalog.family(group)
	var next: String = ROUTES[previous].get(family + str(level), "")
	return [next] if next in Catalog.options(group, level) else []

# Each pair stores the performance and the required target state at its start.
# A different standing target can take the next hit, but a throw needs its grip.
const APPROACH := [["Cross","Silk hook","Straight","Long cross"],["Drive","Web vault","Power hook","Swinging fist"],["Palm slam","Leaping uppercut"]]
const CHEST_ZIP := [["Cross","stand"],["Body one-two","stand"],["Power hook","stand"]]
const LAUNCH := [["Straight","stand"],["Uppercut","stand"],["Flip kick","air"]]
const ZIP_ROUTES := [
	CHEST_ZIP,
	LAUNCH,
	[["Long cross","stand"],["Side kick","stand"],["Palm slam","down"]],
]
const TRIP_ROUTES := [
	[["Sweep","stand"],["Palm slam","down"]],
	[["Leg sweep","stand"],["Palm slam","down"]],
]
const GROUND := [
	CHEST_ZIP,
	LAUNCH,
	[["Body one-two","stand"],["Side kick","stand"],["Palm slam","down"]],
	[["Cross jab","stand"],["Double hook","stand"],["Turning heel","stand"]],
	[["Front thrust","stand"],["Turning heel","stand"]],
	[["Rolling chop","stand"],["Side kick","stand"]],
	[["Spring kick","stand"],["Flip kick","air"]],
]
# A grounded attacker can still strike a lifted opponent.
const LIFTED := [
	[["Intercept","any"],["Descending cross","down"]],
	[["Swing kick","any"],["Axe kick","any"]],
]
const AIR := [
	[["Intercept","any"],["Spring kick","any"]],
	[["Spring kick","any"],["Intercept","any"]],
]
const LOW := [[["Floor press","down"],["Palm slam","down"]]]

static func routes(group: String, opener: String) -> Array:
	var choices := GROUND
	match group:
		"down": choices = LOW
		"air","above","swing","rise","rise_high","rise_low","dive","airzip": choices = AIR
		"juggle","catch": choices = LIFTED
		"up": choices = [GROUND[1], GROUND[6]]
		"hook": choices = [GROUND[3], GROUND[5]]
		"back": choices = [GROUND[2], GROUND[4]]
	if opener == "": return choices
	var matches := []
	for route in choices:
		for i in route.size()-1:
			if route[i][0] == opener: matches.append(route.slice(i+1))
	return matches
