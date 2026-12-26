extends Control
## Compact lightning bolts with offset comic-print colors around the mask.
const PAPER := Color("#fff6d5")
const CYAN := Color("#42e5ee")
const RED := Color("#fa234e")
const ANGLES := [-2.67, -2.08, -.40, .31, 1.0, 2.80]

var _level := 0.0

var _probe_in := 0.
var _warning := 0.
var _heading := Vector3.ZERO

func danger(body, dt: float) -> float:
	var v: Vector3 = body.velocity
	if body.grounded or v.length_squared() < 121.:
		_probe_in = 0.
		return 0.
	_probe_in -= dt
	if _probe_in > 0. and _heading.dot(v.normalized()) > .97:
		return _warning
	_heading = v.normalized()
	_probe_in = .045
	_warning = 0.
	# Predict the feet on a descent, chest on a horizontal approach. Swing
	# tension bends the forecast around its pin so a low arc can skim safely.
	var offset := .22 if v.y < -6. else 1.
	var start: Vector3 = body.global_position + Vector3.UP*offset
	var last := start
	for i in range(1,3):
		var t := i*.16
		var end: Vector3 = start + v*t + Vector3.DOWN*(.5*body.G*t*t)
		if not body.anchor.is_empty():
			var pin: Vector3 = body.anchor.point + Vector3.UP*offset - body.CHEST
			end = pin + (end-pin).limit_length(body.rope_length)
		var hit: Dictionary = body.street.hit(last,end)
		if not hit.is_empty():
			var closing := -Vector3(hit.normal).dot((end-last)/.16)
			if closing > 9.:
				var fraction := last.distance_to(hit.position)/maxf(.001,last.distance_to(end))
				var eta := t-.16+.16*fraction
				_warning = (.46+.54*(1.-smoothstep(.045,.32,eta)))*smoothstep(9.,16.,closing)
			break
		last = end
	return _warning

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func present(camera: Camera3D, head: Vector3, amount: float, dt: float) -> void:
	if not head.is_finite() or camera.is_position_behind(head):
		_level = 0.0
		hide()
		return
	_level = lerpf(_level, amount, 1.0 - exp(-(8.5 if amount > _level else 5.5) * dt))
	if _level < .014:
		hide()
		return
	var world_view := camera.get_viewport().get_visible_rect()
	var sheet := get_parent() as Control
	var ratio := sheet.size / world_view.size
	var mask := camera.unproject_position(head) * ratio
	var mask_top := camera.unproject_position(head + camera.global_basis.y * .22) * ratio
	var radius := clampf(mask.distance_to(mask_top), 12.0, 64.0)
	position = mask
	var print_scale := radius * lerpf(.57, .81, _level) / 23.0
	scale = Vector2.ONE * print_scale
	modulate.a = minf(.92, _level * 1.20)
	show()

func cut() -> void:
	_level = 0.0
	hide()

func _draw() -> void:
	for index in ANGLES.size():
		var axis := Vector2.from_angle(ANGLES[index])
		var side := axis.orthogonal()
		var span := 34.0 + float((index * 11) % 15)
		var bias := -1.0 if index % 2 else 1.0
		var lightning := PackedVector2Array()
		for i in 8:
			var across := sin(float(i) * PI * .8) * (2.9 + float(i % 3) * .44) - bias * i * .82
			lightning.append(axis * (37.0 + float(i) * span / 7.0) + side * across)
		var cyan := PackedVector2Array()
		var red := PackedVector2Array()
		for vertex in lightning:
			cyan.append(vertex + side * 2.4 - axis * 1.9)
			red.append(vertex - side * 2.8 + axis * 1.6)
		draw_polyline(red, RED, 7.0, true)
		draw_polyline(cyan, CYAN, 7.2, true)
		draw_polyline(lightning, PAPER, 6.2, true)
		for i in range(1, 7, 2):
			draw_circle(lightning[i], 1.0, Color("#ffdc8a"), true, -1.0, true)
