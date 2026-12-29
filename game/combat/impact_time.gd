extends RefCounted
## The arena samples this envelope in real seconds, including during hitstop.
const COOLDOWN := 2.5
# Minimum scale, end of ramp in, end of hold, end of ramp out.
const QUICK := Vector4(.25,.05,.47,.65)
const MAJOR := Vector4(.18,.05,.65,.9)
const FINISH := Vector4(.10,.06,.86,1.2)
# A dodge or a guard broken by a routine tap never directs the camera.
const PUSH := {"dodge":0., "break":0., "launch":.20, "impact":.45, "throw":.45, "slam":.45, "finish":.75}
var elapsed := COOLDOWN
var scale := 1.
var push := 0.
var kind := ""
var target: Node
var _running := false
var _profile := MAJOR
var _from_scale := 1.
var _from_push := 0.

func trigger(event: String = "impact") -> bool:
	if not PUSH.has(event): return false
	if elapsed < COOLDOWN-.000001 and (event != "finish" or kind == "finish"): return false
	_running = true
	kind = event
	_profile = FINISH if kind == "finish" else (QUICK if kind in ["dodge","launch"] else MAJOR)
	_from_scale = scale
	_from_push = push
	elapsed = 0.
	return true

func reset() -> void:
	elapsed = COOLDOWN
	kind = ""
	interrupt()

func interrupt() -> void:
	_running = false
	target = null
	scale = 1.
	push = 0.

func tick(dt: float) -> float:
	elapsed = minf(COOLDOWN, elapsed+dt)
	if not _running: return dt
	if elapsed >= _profile.w-.000001:
		interrupt()
		return dt
	var rise := smoothstep(0.,_profile.y,elapsed)
	var fall := smoothstep(_profile.z,_profile.w,elapsed)
	scale = lerpf(lerpf(_from_scale,_profile.x,rise),1.,fall)
	push = lerpf(_from_push,PUSH[kind],rise)*(1.-fall)
	return dt*scale
