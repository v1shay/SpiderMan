extends RefCounted
## One instance per training session. Only call pick when a strike will start.
const Moves = preload("res://combat/moves.gd")
const WINDOW := 1800
var random := RandomNumberGenerator.new()
var buckets := {}
var last_play := {}
var recent := PackedStringArray()
var sequences := {}
var windows: Array[String] = []
var turn := 0

func _init(seed_value := -1) -> void:
	if seed_value >= 0: random.seed = seed_value

func pick(group: String, level: int, eligible: Array, preferred: Array) -> String:
	if eligible.is_empty(): return ""
	var family := "ground" if group in ["close", "mid", "far"] else group
	var key := family + str(mini(level, Moves.SETS[group].size()-1))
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
		if not previous or played < other or (played == other and move in preferred and previous not in preferred):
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
	var chosen := ""
	if unused.is_empty():
		for id in choices:
			if id != last and (not chosen or last_play[id] < last_play[chosen]): chosen = id
	else:
		var best := -1
		var ties := 0
		for id in unused:
			var score := 0 if id in recent else 4
			if not sequences.has(_sequence(id)): score += 2
			if choices[id] in preferred: score += 1
			var when := _recency(id, bucket.first)
			var prior := _recency(chosen, bucket.first)
			if score > best or (score == best and when < prior):
				chosen = id
				best = score
				ties = 1
			elif score == best and when == prior and not bucket.first:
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
	if recent.size() >= 3:
		var sequence := _sequence(chosen)
		var slot := (turn-4)%WINDOW
		if windows.size() < WINDOW:
			windows.append(sequence)
		else:
			var old := windows[slot]
			if sequences[old] == turn-WINDOW: sequences.erase(old)
			windows[slot] = sequence
		sequences[sequence] = turn
	recent.append(chosen)
	if recent.size() > 8: recent.remove_at(0)

# Exact ordering for the opener. On later passes treat plays from the
# same eight-attack window as tied so a fixed input can change order.
func _recency(id: String, first: bool) -> int:
	if not last_play.has(id): return -turn-1
	var elapsed: int = turn-last_play[id]
	return -elapsed if first else -floori(elapsed/8.)

func _sequence(id: String) -> String:
	if recent.size() < 3: return ""
	return ",".join([recent[-3], recent[-2], recent[-1], id])
