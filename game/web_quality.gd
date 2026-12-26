extends RefCounted

# Keep this order synchronized with renderModes in the web shell.
enum { COMIC, SIMPLE, POLY, REALISM, NOIR, VERSE, ULTIMATE, VINTAGE, WATERCOLOR, PUNK }
const IDS := ["comic", "simple", "poly", "realism", "noir", "verse", "ultimate", "vintage", "watercolor", "punk"]
const RATES := [30, 45, 60, 90, 120]
var mode := COMIC
var pressure := 0.
var cpu_ms := 0.
var _motion := 0.
var detail: float:
	get: return maxf(pressure, _motion)
var _elapsed := 0.
var _busy := 0.
var _samples := 0
var _misses := 0
var _clean := 0.
var _stressed := 0.
var _cpu_bound := false

func reset(index: int) -> void:
	mode = index
	_motion = 0.
	pressure = 0.
	cpu_ms = 0.
	clear_window()
	_clean = 0.
	_stressed = 0.
	_cpu_bound = false

func clear_window() -> void:
	_elapsed = 0.
	_busy = 0.
	_samples = 0
	_misses = 0

func sample(dt: float, work: float, fps: int, speed_squared := 0., cadence_slack := 0.) -> void:
	if dt <= 0. or dt > .25:
		reset(mode)
		return
	# Fast launches reveal several blocks at once. Reduce distant geometry
	# before the crossing, and restore it gradually once the camera slows.
	if speed_squared > 46. * 46.:
		_motion = .875
	elif speed_squared < 30. * 30.:
		_motion = maxf(0., _motion - dt * .52)
	var budget := 1. / fps
	_elapsed += minf(dt, budget * 2.)
	# Measure main-thread work through render submission. Ignore time waiting
	# for the next browser refresh and cap the impact of a single upload.
	_busy += clampf(work, 0., budget * 1.5)
	_samples += 1
	_misses += int(dt > budget * 1.22 + cadence_slack)
	if _elapsed < .25:
		return
	cpu_ms = 1000. * _busy / _samples
	_cpu_bound = cpu_ms > 740. * budget
	var behind := cadence_slack > .0001 and _elapsed > _samples * budget * 1.15
	if _misses >= 2 or _cpu_bound or behind:
		_clean = 0.
		_stressed += _elapsed
		pressure = minf(1., pressure + (.50 if _misses >= 3 else .25))
	elif _misses == 0 and cpu_ms < 620. * budget:
		_stressed = 0.
		_clean += _elapsed
		if _clean >= 2.:
			pressure = maxf(0., pressure - .125)
			_clean = 1.5
	else:
		_stressed = maxf(0., _stressed - _elapsed)
		_clean = 0.
	clear_window()

func can_resize_down() -> bool:
	# Give the geometry and traffic changes a chance to take effect.
	# Persistent CPU overload still needs a path to the 30 Hz fallback.
	return _stressed >= (1.5 if _cpu_bound else .5)
