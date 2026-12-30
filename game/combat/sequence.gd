extends RefCounted
## Only the unfrozen combat clock advances links. A route spends one budget,
## including any beats lost to a miss, a failed transition or a cancellation.
const Catalog = preload("res://combat/catalog.gd")
const Links = preload("res://combat/links.gd")
const Moves = preload("res://combat/moves.gd")
const Rhythm = preload("res://combat/rhythm.gd")
const WINDOW := 1.15
var random := RandomNumberGenerator.new()
var bags := {}
var target: Node
var remaining := []
var automatic := false
var count := 0
var last_hit := -INF
var last_key := ""
var timed := false
var changed := false
var current := ""
var group := ""
var tier := 0
var budget := 0
var beats := 0
var offset := 0
var confirmed := false
var hit_at := 0.
var arm := ""
var crowd := false
var visited := {}

static func on_beat(seconds: float) -> bool:
	return seconds >= -.090001 and seconds <= .120001

func clear() -> void:
	remaining.clear()
	automatic = false
	count = 0
	last_hit = -INF
	last_key = ""
	target = null
	budget = 0
	beats = 0
	offset = 0
	current = ""
	confirmed = false
	arm = ""
	crowd = false
	visited.clear()

func begin(level: int, family: String, who: Node, now: float) -> void:
	if now-last_hit > WINDOW or level == 3 or automatic or not remaining.is_empty():
		clear()
	target = who
	tier = level
	group = family
	confirmed = false
	automatic = false
	timed = false
	changed = false
	budget = 0
	current = ""

func _pick(options: Array) -> Array:
	if options.size() == 1: return options[0].duplicate()
	var key := str(options)
	var bag: Array = bags.get(key, [])
	if bag.is_empty():
		bag = range(options.size())
		for i in range(bag.size()-1,0,-1):
			var j := random.randi_range(0,i)
			var temp = bag[i]
			bag[i] = bag[j]
			bag[j] = temp
		bags[key] = bag
	return options[bag.pop_back()].duplicate()

func _divide(route: Array, amount: int) -> void:
	offset = 0
	budget = amount
	beats = 0
	for step in route: beats += Moves.hit_count(step[0])

func full(forced := "", reserved := "", options := []) -> String:
	if reserved:
		arm = reserved
		remaining = [[forced,"stand"],[reserved,"stand"]]
	elif forced:
		var reaction: String = Moves.TAKES[forced][10]
		var follow := ["Haymaker","stand"]
		if group == "air": follow = ["Spring kick" if forced != "Spring kick" else "Intercept","any"]
		elif reaction == "launch": follow = ["Flip kick","air"]
		elif forced == "Sweep": follow = ["Floor press","down"]
		elif reaction == "down" or group in ["throw","slam"]: follow = ["Palm slam","down"]
		remaining = [[forced,"any"],follow]
	else:
		remaining = _pick(options if options else Links.routes(group, ""))
	current = remaining[0][0]
	_divide(remaining, roundi(1.25*Rhythm.power(Moves.TAKES[current][6],Rhythm.FULL)))
	remaining.pop_front()
	return current

func share(beat: int) -> int:
	@warning_ignore("integer_division")
	return budget/beats + int(offset+beat < budget%beats)

func flexible() -> bool:
	return crowd and confirmed and not remaining.is_empty() and remaining[0][1] == "stand"

func confirm(who: Node, clean: bool, precise: bool, varied: bool) -> void:
	if confirmed: return
	confirmed = true
	if not clean or (who.dead and not flexible()):
		remaining.clear()
		count = 0
		last_hit = -INF
		return
	target = who
	if crowd: visited[who.get_instance_id()] = true
	last_hit = hit_at
	if automatic or tier == 3 or not remaining.is_empty(): return
	count += 1
	if count < (2 if precise or varied else 3): return
	count = 0
	var options := Links.routes(group, current)
	if options.is_empty():
		for route in Links.routes(group,""):
			if route[0][0] != current: options.append(route.slice(0,2))
	if not options.is_empty():
		remaining = _pick(options)

func next_step(place: String, who: Node, airborne := false) -> String:
	if not confirmed or remaining.is_empty() or not who or who.dead: return ""
	var low: bool = who.downed()
	# An earned extension can adapt to a knockdown before spending its
	# first beat. A committed Full must retain its authored requirements.
	var needs_air: bool = airborne and remaining[0][0] not in Catalog.AIRBORNE
	if budget and needs_air: return ""
	if needs_air or (not budget and low and remaining[0][1] == "stand"):
		var family := "juggle" if place in ["juggle","catch"] else "down"
		if airborne: family = "air"
		remaining = _pick(Links.routes(family,""))
		if remaining[0][0] == current: remaining.pop_front()
	var requirement: String = remaining[0][1]
	if (requirement == "stand" and low) or (requirement == "down" and not low) or (
			requirement == "air" and (not low or place not in ["juggle","catch","below","swing"])):
		return ""
	if not budget:
		_divide(remaining, Rhythm.power(Moves.TAKES[remaining[0][0]][6],0))
	else:
		offset += Moves.hit_count(current)
	current = remaining.pop_front()[0]
	target = who
	automatic = true
	confirmed = false
	return current
