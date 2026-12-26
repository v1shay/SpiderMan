extends MultiMeshInstance3D
## One draw, no per-particle CPU updates. The flakes wrap in world space
## outside the visible radius and only the exposure follows the camera.
var film := false
var age := 0.
var previous := Vector3.INF
var material := ShaderMaterial.new()

func _init() -> void:
	name = "Lake Effect"
	material.shader = preload("res://shaders/flurry.gdshader")
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 1 | (1 << 16)
	custom_aabb = AABB(Vector3.ONE * -8000., Vector3.ONE * 16000.)
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.mesh = QuadMesh.new()
	cloud.instance_count = 12000 if not OS.has_feature("web") else 5100
	multimesh = cloud

func _process(delta: float) -> void:
	if film or not visible: return
	var eye := get_viewport().get_camera_3d()
	if eye:
		age += delta
		expose(eye, age, delta)

func expose(eye: Camera3D, seconds: float, delta: float) -> void:
	var velocity := Vector3.ZERO
	if previous.is_finite() and delta > 0.:
		velocity = ((eye.global_position - previous)/delta).limit_length(68.)
	previous = eye.global_position
	material.set_shader_parameter("seconds", seconds)
	material.set_shader_parameter("velocity", velocity)
