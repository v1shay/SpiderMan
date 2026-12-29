extends RefCounted
## Manual actions only. Automated steps cannot create suffixes.
var keys := []
var last := -INF
var held := 0

func clear() -> void:
	keys.clear()
	last = -INF

func push(key: int, held_ms: int, combat_time: float) -> void:
	if combat_time-last > 1.15: clear()
	last = combat_time
	held = held_ms
	keys.append(key)
	if keys.size() > 3: keys.pop_front()

func suffix(pattern: Array) -> bool:
	return keys.size() >= pattern.size() and keys.slice(keys.size()-pattern.size()) == pattern

func web_branch() -> String:
	if suffix([KEY_R,KEY_R,KEY_T]): return "sweep"
	if suffix([KEY_R,KEY_T,KEY_R]): return "swing_kick" if held >= 120 else "uppercut"
	if suffix([KEY_T,KEY_T,KEY_R]): return "reel_strike"
	if suffix([KEY_T,KEY_R]): return "strike"
	return ""
