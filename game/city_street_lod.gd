extends MultiMeshInstance3D
## A single instanced surface for each distant street-life silhouette.

const SHADER := preload("res://shaders/street_lod.gdshader")
const FACES := [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
	[3, 7, 6, 2], [0, 4, 7, 3], [1, 2, 6, 5]]
const CAR_PAINT := [Color("#ebd691"), Color("#dddfe2"), Color("#4383a1"), Color("#b55c56"),
	Color("#595c69"), Color("#77958b"), Color("#a78563"), Color("#967f9c")]
const COATS := [Color("#7f514f"), Color("#7796b0"), Color("#656d62"), Color("#ccaf8d"),
	Color("#947797"), Color("#c48862"), Color("#6d717a"), Color("#a3a5ab")]

const INSTANCE_FLOATS := 20

var _paint: ShaderMaterial
var _buffer := PackedFloat32Array()
var _capacity := 0
var _written := 0
var _sample_clock := 0.0

func _init(walkers: bool, capacity: int) -> void:
	_capacity = capacity
	# Slots describe whichever actors are nearby. Their motion is extrapolated in the shader.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	name = "DistantPedestrians" if walkers else "DistantVehicles"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	material_override = _paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _silhouette(walkers)
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0
	_buffer.resize(capacity * INSTANCE_FLOATS)

func start_sample(clock: float, eye: Vector3) -> void:
	_sample_clock = clock
	_written = 0
	# Include the shader's short motion between samples and keep the bounds local.
	multimesh.custom_aabb = AABB(eye - Vector3(320.0, 320.0, 320.0), Vector3(640.0, 640.0, 640.0))

func add_pose(pose: Transform3D, tint: Color, relative_speed: float, phase := 0.0) -> void:
	if _written >= _capacity:
		return
	var base := _written * INSTANCE_FLOATS
	# MultiMesh's buffer stores the three transform rows, then color and custom data.
	_buffer[base] = pose.basis.x.x
	_buffer[base + 1] = pose.basis.y.x
	_buffer[base + 2] = pose.basis.z.x
	_buffer[base + 3] = pose.origin.x
	_buffer[base + 4] = pose.basis.x.y
	_buffer[base + 5] = pose.basis.y.y
	_buffer[base + 6] = pose.basis.z.y
	_buffer[base + 7] = pose.origin.y
	_buffer[base + 8] = pose.basis.x.z
	_buffer[base + 9] = pose.basis.y.z
	_buffer[base + 10] = pose.basis.z.z
	_buffer[base + 11] = pose.origin.z
	_buffer[base + 12] = tint.r
	_buffer[base + 13] = tint.g
	_buffer[base + 14] = tint.b
	_buffer[base + 15] = tint.a
	_buffer[base + 16] = relative_speed
	_buffer[base + 17] = phase
	_written += 1

func finish_sample() -> void:
	if _written: multimesh.buffer = _buffer
	multimesh.visible_instance_count = _written

func tick(clock: float) -> void:
	_paint.set_shader_parameter("sample_age", clampf(clock - _sample_clock, 0.0, .20))

func _silhouette(walkers: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if walkers:
		_taper(tool, Vector3(0.0, .83, 0.0), Vector3(0.0, 1.44, 0.0),
			Vector2(.15, .105), Vector2(.205, .116), Color.WHITE, 6)
		_taper(tool, Vector3(0.0, 1.48, 0.0), Vector3(0.0, 1.73, 0.0),
			Vector2(.078, .087), Vector2(.105, .095), Color(.83, .65, .52), 6)
		_taper(tool, Vector3(0.0, 1.73, 0.0), Vector3(0.0, 1.78, .005),
			Vector2(.105, .095), Vector2(.063, .064), Color(.49, .37, .35), 6)
		for side: float in [-1.0, 1.0]:
			var step := .25 if side < 0.0 else .75
			_taper(tool, Vector3(side * .099, .026, .015), Vector3(side * .101, .89, 0.0),
				Vector2(.05, .082), Vector2(.078, .082), Color(.40, .43, .49, step), 5)
			_taper(tool, Vector3(side * .257, .87, 0.0), Vector3(side * .195, 1.39, 0.0),
				Vector2(.042, .052), Vector2(.066, .063), Color(.90, .90, .90, 1.0 - step), 5)
	else:
		_box(tool, Vector3(0.0, .36, 0.0), Vector3(.96, .48, .98), Color.WHITE)
		_prism(tool, [
			Vector3(-.43, .55, -.31), Vector3(.43, .55, -.31),
			Vector3(.43, .55, .36), Vector3(-.43, .55, .36),
			Vector3(-.36, .99, -.19), Vector3(.36, .99, -.19),
			Vector3(.36, .99, .25), Vector3(-.36, .99, .25)], Color(.25, .31, .41), Color.WHITE)
		for side: float in [-1.0, 1.0]:
			for axle: float in [-.29, .30]:
				_box(tool, Vector3(side * .434, .15, axle), Vector3(.125, .29, .16), Color(.15, .15, .17))
			_box(tool, Vector3(side * .32, .43, -.493), Vector3(.18, .11, .013), Color(1.0, 1.0, .89))
			_box(tool, Vector3(side * .32, .43, .493), Vector3(.18, .11, .013), Color(.93, .24, .20))
	tool.generate_normals()
	tool.index()
	return tool.commit()

func _taper(tool: SurfaceTool, foot: Vector3, top: Vector3, low: Vector2, high: Vector2,
		color: Color, sides: int) -> void:
	tool.set_color(color)
	for i in sides:
		var a := Vector2.from_angle(TAU * i / sides)
		var b := Vector2.from_angle(TAU * (i + 1) / sides)
		var p := foot + Vector3(a.x * low.x, 0.0, a.y * low.y)
		var q := foot + Vector3(b.x * low.x, 0.0, b.y * low.y)
		var r := top + Vector3(b.x * high.x, 0.0, b.y * high.y)
		var s := top + Vector3(a.x * high.x, 0.0, a.y * high.y)
		for vertex: Vector3 in [p, q, r, p, r, s, s, r, top, q, p, foot]:
			tool.add_vertex(vertex)

func _box(tool: SurfaceTool, center: Vector3, dimensions: Vector3, color: Color) -> void:
	var points: Array[Vector3] = []
	var half := dimensions * .5
	for y in [-1, 1]:
		for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(center + half * Vector3(pair.x, y, pair.y))
	_prism(tool, points, color, color)

func _prism(tool: SurfaceTool, corners: Array[Vector3], side: Color, top: Color) -> void:
	for index in FACES.size():
		var face: Array = FACES[index]
		tool.set_color(top if index == 1 else side)
		for corner: int in [face[0], face[1], face[2], face[0], face[2], face[3]]:
			tool.add_vertex(corners[corner])
