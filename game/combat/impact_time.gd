extends RefCounted
## One envelope for the arena. Sample real time even during local hitstop.
const COOLDOWN := 2.5
const END := .30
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
	scale = 1. - .45*(smoothstep(0.,.05,elapsed)-smoothstep(.19,END,elapsed))
	return dt*scale
