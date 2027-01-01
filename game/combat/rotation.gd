extends RefCounted
## One instance per training session. Only call pick when a strike will start.
const Moves = preload("res://combat/moves.gd")
const Catalog = preload("res://combat/catalog.gd")
const WINDOW := 1800
var random := RandomNumberGenerator.new()
var buckets := {}
var last_play := {}
# A source can have multiple fitted cuts. Keep its recency shared, but
# remember which individual cut was played when breaking a tie.
var last_cut := {}
var recent := PackedStringArray()
var sequences := {}
var triples := {}
var windows: Array[String] = []
var turn := 0
var _joins := {}

func _init(seed_value := -1) -> void:
	if seed_value >= 0: random.seed = seed_value

# One-shot pose costs. A suit change or a new unlinked request cannot
# inherit measurements from an earlier join.
func match_pose(previous: Dictionary, profiles: Dictionary, heading_change: Basis) -> void:
	_joins = {}
	if previous.is_empty(): return
	for move in profiles:
		_joins[move] = Catalog.join_cost(previous, profiles[move], heading_change)

func pick(group: String, level: int, eligible: Array, preferred: Array) -> String:
	var joins := _joins
	_joins = {}
	if eligible.is_empty(): return ""
	var key := Catalog.family(group) + str(level)
	if not buckets.has(key):
		buckets[key] = {"used": {}, "cuts": {}, "first": true}
	var bucket: Dictionary = buckets[key]
	# Rotate edits of each take independently, including when a link always
	# requests the same edit. Suit changes and crew clears retain progress.
	var choices := {}
	for move in eligible:
		var id := Moves.source_id(move)
		var previous: String = choices.get(id, "")
		var played: int = bucket.cuts.get(move, 0)
		var other: int = bucket.cuts.get(previous, 0)
		if not previous or played < other:
			choices[id] = move
		elif played == other:
			if (move in preferred) != (previous in preferred):
				if move in preferred: choices[id] = move
			elif not joins.is_empty() and joins[move] < joins[previous]:
				choices[id] = move
	var unused := choices.keys().filter(func(id): return not bucket.used.has(id))
	if unused.is_empty():
		bucket.used.clear()
		bucket.first = false
		unused = choices.keys()
	# A different family may have just played our only unused take. Borrow
	# an older option for one turn without clearing the unfinished round.
	var last := recent[-1] if recent.size() else ""
	if choices.size() > 1: unused.erase(last)
	if unused.is_empty():
		unused = choices.keys()
		unused.erase(last)
	var chosen := ""
	var best := -1
	var best_join := Vector4.INF
	var ties := 0
	for id in unused:
		var score := 0 if id in recent else 4
		if not sequences.has(_sequence(id)): score += 6
		if choices[id] in preferred: score += 1
		# At a link, honor the requested branch, then plant, travel and limb
		# continuity. History breaks ties and orders unlinked attacks.
		var pose: Vector3 = joins.get(choices[id], Vector3.ZERO)
		var cost := Vector4(int(not joins.is_empty() and choices[id] not in preferred), pose.x, pose.y, pose.z)
		var when := _recency(id, bucket.first)
		var prior := _recency(chosen, bucket.first)
		if cost < best_join or (cost == best_join and (score > best or (score == best and when < prior))):
			chosen = id
			best = score
			best_join = cost
			ties = 1
		elif score == best and cost == best_join and when == prior and (not bucket.first or not joins.is_empty()):
			ties += 1
			if random.randi_range(1, ties) == 1: chosen = id
	var result: String = choices[chosen]
	record_external(result)
	bucket.used[chosen] = true
	bucket.cuts[result] = turn
	return result

# Equipped attacks belong to the same source history, outside any pool.
func record_external(move: String) -> void:
	var chosen := Moves.source_id(move)
	turn += 1
	last_play[chosen] = turn
	last_cut[move] = turn
	if recent.size() >= 3:
		var sequence := _sequence(chosen)
		var slot := (turn-4)%WINDOW
		if windows.size() < WINDOW:
			windows.append(sequence)
		else:
			var old := windows[slot]
			if sequences[old] == turn-WINDOW: sequences.erase(old)
			var triple := old.substr(old.find(",")+1)
			if triples[triple] == turn-WINDOW: triples.erase(triple)
			windows[slot] = sequence
		sequences[sequence] = turn
		triples[_triple(chosen)] = turn
	recent.append(chosen)
	if recent.size() > 8: recent.remove_at(0)

# Preserve authored order on the first pass. Then prefer older triples
# before random ties, so narrow positional pools vary their lead-ins too.
func _recency(id: String, first: bool) -> int:
	if not first: return triples.get(_triple(id), 0)
	if not last_play.has(id): return -turn-1
	return last_play[id]-turn

func _triple(id: String) -> String:
	if recent.size() < 2: return ""
	return ",".join([recent[-2], recent[-1], id])

func _sequence(id: String) -> String:
	if recent.size() < 3: return ""
	return ",".join([recent[-3], recent[-2], recent[-1], id])
