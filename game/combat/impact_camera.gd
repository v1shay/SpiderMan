extends RefCounted
## Apply only after follow and wall avoidance. The follow rig owns the
## underlying transform, so a failed shot or manual aim can restore it at once.
const MAX_YAW := 8.*PI/180.
var target := Vector3.ZERO
var _start_look := Vector2.ZERO
var _cancelled := false
var _active := false
var _base := Transform3D.IDENTITY
var _applied := false

func frame(body, point: Vector3, push: float) -> void:
	if push <= 0.:
		if _applied: body.camera.global_transform = _base
		_applied = false
		_active = false
		_cancelled = false
		body.combat_push = 0.
		return
	if not _active:
		_start_look = Vector2(body.yaw,body.pitch)
		_active = true
	target = point
	body.combat_push = 0. if _cancelled else push

func apply(body, chest: Vector3) -> void:
	_applied = false
	if body.combat_push <= 0.: return
	var camera: Camera3D = body.camera
	_base = camera.global_transform
	if (body.preview_mode or body.ui_pointer or not body.anchor.is_empty()
			or Vector2(body.yaw,body.pitch).distance_squared_to(_start_look) > .000001
			or not _compose(body,camera,chest)):
		camera.global_transform = _base
		body.combat_push = 0.
		_cancelled = true
		return
	_applied = true

func _compose(body, camera: Camera3D, chest: Vector3) -> bool:
	var push: float = body.combat_push
	var weight := minf(1.,push/.45)
	var midpoint := chest.lerp(target,.5)
	# Drop the lens toward waist height and move out along the open shoulder.
	var overlap := 1.-smoothstep(.12,.80,absf((target-chest).dot(_base.basis.x)))
	var shoulder := .53*push + overlap*minf(push*3.2,.66)
	var eye := _base.origin - _base.basis.z*push + _base.basis.x*shoulder - Vector3.UP*1.15*push
	if body.camera_clearance(chest,eye).distance_squared_to(eye) > .0001: return false
	camera.global_position = eye
	var view := -_base.basis.z
	var to_center := (midpoint-camera.get_camera_transform().origin).normalized()
	if to_center.dot(view) < .5: return false
	var turn := view.slide(Vector3.UP).signed_angle_to(to_center.slide(Vector3.UP),Vector3.UP)
	var tilt := asin(clampf(to_center.y,-1.,1.))-asin(clampf(view.y,-1.,1.))
	var yawed := _base.basis.rotated(Vector3.UP,clampf(turn,-MAX_YAW,MAX_YAW)*weight)
	camera.global_basis = yawed.rotated(yawed.x,clampf(tilt,-.35,.35)*weight)
	# Projection includes the normal rooftop shoulder offset and shake.
	var lens := camera.get_camera_transform().origin
	if body.camera_clearance(chest,lens).distance_squared_to(lens) > .0001: return false
	if body.camera_clearance(target,lens).distance_squared_to(lens) > .0001: return false
	var bounds := camera.get_viewport().get_visible_rect()
	bounds = Rect2(bounds.position+bounds.size*.08,bounds.size*.84)
	for point in [chest,target]:
		if camera.is_position_behind(point) or not bounds.has_point(camera.unproject_position(point)): return false
	return true
