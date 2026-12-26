extends RefCounted

const MIN_SCALE := .40625
const WINDOW := .22
const RESIZE_INTERVAL := .24
const RECOVERY_DELAY := 1.65
const LATE_FRAME_RATIO := 1.20

var scale: float
var _late_frame: float
var _late_average := INF
var _severe := 0
var _target: float
var _recovery_hold := 0.
var _last_raise := INF
var _backoff := 0.
var _busy := 0.
var _budget: float
var _sample_time := 0.0
var _samples := 0
var _late_frames := 0
var _headroom := 0.0
var _since_resize := 0.0
var _down_rate := .10

func _init(initial_scale := 1.0, fps_target := 60, cadence_slack := 0.) -> void:
	scale = clampf(initial_scale, MIN_SCALE, 1.0)
	_target = scale
	_budget = 1. / fps_target
	_late_frame = LATE_FRAME_RATIO / fps_target + cadence_slack
	# A sustained 30 FPS stream is slow for a 45 FPS target even though
	# individual 33 ms frames are valid on a 60 Hz panel.
	if cadence_slack > .0001:
		_late_average = 1.15 / fps_target

func clear_samples() -> void:
	_sample_time = 0.0
	_samples = 0
	_late_frames = 0
	_severe = 0
	_headroom = 0.0
	_since_resize = 0.0
	_target = scale
	_busy = 0.
	_last_raise = INF

func sample(frame_time: float, submission := 0.) -> bool:
	if frame_time <= 0.0 or frame_time > .25:
		clear_samples()
		return false
	var elapsed := minf(frame_time, .065)
	# A frame arriving on time can still have no budget left for a
	# larger framebuffer. Don't use vsync wait time as spare GPU time.
	_busy = lerpf(_busy, clampf(submission / _budget, 0., 1.5), .15)
	_recovery_hold = maxf(0., _recovery_hold - elapsed)
	_last_raise += elapsed
	if _last_raise > 10. and _late_frames == 0:
		_backoff = maxf(0., _backoff - elapsed)
	# Shed work early on a run of missed refreshes, regardless of how
	# far through the normal sample window we are.
	_severe = _severe + 1 if frame_time > _late_frame * 1.60 else 0
	_sample_time += elapsed
	_since_resize += elapsed
	_samples += 1
	_late_frames += int(frame_time > _late_frame)
	if _severe >= 4 and _since_resize >= RESIZE_INTERVAL:
		_target = maxf(MIN_SCALE, scale - .125)
		_down_rate = .55
		_headroom = 0.
		_sample_time = 0.
		_samples = 0
		_late_frames = 0
	elif _sample_time >= WINDOW and _severe == 0:
		var fraction := float(_late_frames) / _samples
		if (_late_frames >= 2 and fraction >= .14) or _sample_time > _samples * _late_average:
			_headroom = 0.0
			_down_rate = lerpf(.105, .145, fraction)
			_target = maxf(MIN_SCALE, scale - lerpf(.035, .075, fraction))
		elif _late_frames == 0 and _busy < .72 and _recovery_hold <= 0.:
			_headroom += _sample_time
			_target = minf(1.0, scale + .035) if _headroom >= RECOVERY_DELAY else scale
		else:
			_headroom = 0.0
			_target = scale
		_sample_time = 0.0
		_samples = 0
		_late_frames = 0
	if _since_resize < RESIZE_INTERVAL or is_equal_approx(_target, scale):
		return false
	if _target > scale:
		_last_raise = 0.
	elif _last_raise < 1.25:
		# Reversing a recent upgrade means the last sustainable step
		# was found. Back off repeated allocation attempts near that step.
		_backoff = minf(8., _backoff * 2. + 1.)
		_recovery_hold = _backoff
		_last_raise = INF
	var rate := _down_rate if _target < scale else .038
	# Resize in small steps with time between allocations, even after a slow frame.
	scale = move_toward(scale, _target, rate * RESIZE_INTERVAL)
	_since_resize = 0.0
	return true
