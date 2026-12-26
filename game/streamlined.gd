extends RefCounted
## Translate physical presses before traversal resolves contacts. The original
## explicit actions remain available to bypass the contextual target.
const TAP := .165
const NAMES := {"portal":"PORTAL","pole":"POLE SWING","hang":"INVERTED HANG","point_launch":"POINT LAUNCH","zip":"WEB ZIP","thread_gap":"THREAD","grind":"GRIND"}
const enabled := true
var action := ""
var contact := Vector3.INF
var offered_id := ""
var _best := INF
var _previous := ""
var _pin := Vector3.INF
var _shift := -1.
var _charging := false
var _consume := false
var _side_time := 0.
var _direction := 0.
var _corner_delay := 0.

func chord_active() -> bool:
	return _charging

func reset() -> void:
	action = ""
	contact = Vector3.INF
	_shift = -1.
	_consume = false
	_charging = false
	_side_time = 0.
	_direction = 0.
	_corner_delay = 0.

func _offer(camera: Camera3D, travel: Vector3, kind: String, at: Vector3, bias: float) -> void:
	if not at.is_finite(): return
	var v := at - camera.global_position
	var local := camera.global_basis.transposed() * v
	if local.z >= -.2: return
	var offset := Vector2(local.x,local.y).length() / (-local.z*2.*tan(deg_to_rad(camera.fov)*.5))
	if offset > .39: return
	var score := offset + bias + .042*(1.-travel.dot(v.normalized()))
	if kind == _previous and at.distance_squared_to(_pin)<2.25: score -= .042
	if score < _best:
		_best = score
		action = kind
		contact = at

func select(body) -> void:
	_previous = action
	_pin = contact
	_best = INF
	action = ""
	contact = Vector3.INF
	var web = body.web_moves
	if body.flow.hanging:return
	if body.thread_gap.active or body.grind.active or web.pulling() or web.zipping() or body.sling.active or body.wall_run.active or body.access.active(): return
	var camera: Camera3D = body.camera
	if web.can_zip() and web.zip_candidate.has("portal"):
		action = "zip"
		contact = web.zip_candidate.point
		return
	var travel: Vector3 = body.velocity.normalized()
	_offer(camera,travel,"hang",body.flow.pin,-.115)
	_offer(camera,travel,"thread_gap",body.thread_gap.prompt_point(),-.072)
	_offer(camera,travel,"grind",body.grind.prompt_point(),-.048)
	var ledge: Dictionary = web.select_point()
	if not ledge.is_empty(): _offer(camera,travel,"point_launch",ledge.edge,-.025)
	if web.can_zip(): _offer(camera,travel,"zip",web.zip_candidate.point,.035)

	if body.nyc_active and not body.pole.active and (body.actions.goal.is_empty() or body.actions.hold):
		var choice=body.actions.assisted(action,contact,false)
		if choice:
			action="portal" if choice.has("portal") else "pole"
			offered_id=choice.semantic_id
			contact=choice.pin if choice.has("portal") else choice.bar

func resolve(body, controls: Dictionary, dt: float) -> void:
	if body.ui_pointer:
		reset()
		return
	var free: bool = body._can_air_trick() and not controls.swing
	if not free and body.descent != body.Descent.DIVE: _shift = -1.
	# Only a new airborne Shift can take ownership. Sprint may be held through release.
	if controls.shift_down and free: _shift = 0.
	if _shift >= 0.:
		if controls.sprint:
			_shift += dt
			if _shift >= TAP: controls.dive = true
		else:
			if _shift < TAP and free: controls.trick = true
			_shift = -1.
	if controls.cast_down and controls.jump_held and body.grounded and body._jump_charge >= 0.:
		_charging = true
		_consume = true
		controls.sling_start = true
	if not controls.swing: _consume = false
	if _consume: controls.swing = false
	if _charging:
		controls.sling_hold = controls.jump_held
		_charging = controls.jump_held and (controls.sling_start or body.sling.active)
	if controls.context and not _charging:
		if action not in ["pole","portal"]:
			controls[action if action!="" else "zip"] = true
		controls.guided = action != ""
	var side: float = controls.move.x
	_corner_delay = maxf(0.,_corner_delay-dt)
	if not controls.swing or body.anchor.is_empty() or absf(side)<.8 or signf(side)!=_direction:
		_side_time = 0.
		_direction = signf(side)
	elif not controls.context and not controls.jump and not controls.zip and not controls.point_launch and not controls.grind and not controls.thread_gap:
		_side_time += dt
		if _side_time >= .17 and _corner_delay <= 0. and body.velocity.length_squared()>144.:
			controls.corner_tether = true
			_corner_delay = .15
