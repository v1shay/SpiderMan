extends RefCounted
## One envelope for the arena. Sample real time even during local hitstop.
const COOLDOWN := 2.5
const END := .62
var elapsed := COOLDOWN
var scale := 1.

func trigger() -> bool:
	if elapsed < COOLDOWN-.000001: return false
	elapsed = 0.
	return true

func reset() -> void:
	elapsed = COOLDOWN
	scale = 1.

func tick(dt: float) -> float:
	elapsed = minf(COOLDOWN, elapsed+dt)
	if elapsed >= END:
		scale = 1.
		return dt
	scale = 1. - .68*(smoothstep(0.,.06,elapsed)-smoothstep(.44,END,elapsed))
	return dt*scale
