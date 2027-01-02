class_name WebRig3D
extends Node3D

enum State { IDLE, CASTING, ATTACHED, FREE, RETRACTING }
signal reached_anchor
signal finished_retracting

const PARTICLE_COUNT := 25
const LAST := PARTICLE_COUNT - 1
const TUBE_SIDES := 6
const STRAND_RADIUS := .016
const SILK_NORMAL = preload("res://assets/web-strand_Image_0.png")
const STRAND := preload("res://assets/web-strand.glb")
const CORE_SHADER := preload("res://shaders/web_strand_core.gdshader")
const WRAP_SHADER := preload("res://shaders/web_strand_wrap.gdshader")
const WRAP_MASK := preload("res://assets/web-strand-wrap.png")
const WRAP_RADIUS := .086

@export_range(0.0, 30.0) var gravity := 13.0
@export_range(0.75, 1.0) var damping := 0.982
@export_range(4, 40) var solver_iterations := 24
@export var display_material: Material
@export_range(0.0, 1.20, 0.001) var attached_slack_limit := 0.0
@export var interpolate_visuals := false
@export var render_thin_strand := false

var state: State = State.IDLE
var rope_length := 0.0
var skeleton: Skeleton3D
var _visual: Node3D
var _bones: Array[int] = []
var _meshes: Array[MeshInstance3D] = []
var _points := PackedVector3Array()
var _previous := PackedVector3Array()
var _last_step := PackedVector3Array()
var _base := Vector3.ZERO
var _tip_pin := Vector3.ZERO
var _elapsed := 0.0
var _duration := 0.2
var _slack := 1.08
var _start_length := 0.0
var _rest_basis := Basis.IDENTITY
var _frame_basis := Basis.IDENTITY
var strand_scale := 1.0
var _strand_mesh: MeshInstance3D
var symbiote_active: Callable
var carnage_active: Callable
var _cinematic_red := false
var _core_material: ShaderMaterial
var _wrap_material: ShaderMaterial
var _knots := PackedVector4Array()
var _cross_x := PackedVector3Array()
var _cross_z := PackedVector3Array()

static func silk_material() -> StandardMaterial3D:
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color("#afc0d3")
	silk.roughness = .48
	silk.normal_enabled = true
	silk.normal_texture = SILK_NORMAL
	silk.normal_scale = 1.12
	silk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	silk.emission_enabled = true
	silk.emission = Color("#75849a")
	silk.emission_energy_multiplier = .12
	return silk

func use_closeup_silk() -> void:
	# The GLB has separate wound fibers and core. Its normal-map transforms
	# are not applied by the importer, so retain both original UV repeat rates.
	assert(not render_thin_strand)
	var wraps := silk_material()
	wraps.uv1_scale = Vector3(2.,1.,1.)
	wraps.cull_mode = BaseMaterial3D.CULL_DISABLED
	var core := wraps.duplicate() as StandardMaterial3D
	core.uv1_scale = Vector3(1.901,51.317,1.)
	display_material = core
	for mesh in _meshes:
		mesh.material_override = wraps if mesh.name == &"StrandMesh_1" else core

func _ready() -> void:
	_visual = STRAND.instantiate() as Node3D
	add_child(_visual)
	skeleton = _visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i in range(PARTICLE_COUNT):
		var index := skeleton.find_bone("Strand_%02d" % i)
		assert(index >= 0)
		_bones.append(index)
	_rest_basis = skeleton.get_bone_global_rest(_bones[0]).basis.orthonormalized()
	_frame_basis = _rest_basis
	_points.resize(PARTICLE_COUNT)
	_previous.resize(PARTICLE_COUNT)
	for node in _visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		_meshes.append(mesh)
		if display_material != null:
			mesh.material_override = display_material
	if render_thin_strand:
		for mesh in _meshes:
			mesh.hide()
		_build_strand_mesh()
	_visual.hide()

## All attachment coordinates and impulses use world space.
func cast(from: Vector3, to: Vector3, duration := 0.24, slack_ratio := 1.10) -> void:
	_begin_silk()
	set_endpoints(from, to)
	_elapsed = 0.0
	_duration = maxf(duration, 0.025)
	_slack = maxf(slack_ratio, 1.0)
	rope_length = maxf(_base.distance_to(_tip_pin) * _slack, 0.03)
	_frame_basis = _rest_basis
	state = State.CASTING
	for i in range(PARTICLE_COUNT):
		_points[i] = from
		_previous[i] = from
	_last_step = _points.duplicate()
	_visual.show()
	_update_skin()

func set_endpoints(from: Vector3, to: Vector3) -> void:
	_base = from
	_tip_pin = to

func sync_wrist(from: Vector3, support := Vector3.INF) -> void:
	_base = from
	if state != State.IDLE:
		_update_skin(support)

## Render a reeled-in strand on the current pose. Used by paired
## lines. They have no spare rope to integrate when the wrists converge.
func draw_pull(wrist: Vector3, anchor: Vector3, outward: Vector3, flight: float, rewind: float) -> void:
	if rewind>=1.0 or flight<=0.0:
		clear_visual()
		return
	var reach := (1. - (1.-flight)*(1.-flight))*(1.-rewind)
	var tip := wrist.lerp(anchor,reach)
	var span := wrist.distance_to(tip)
	if span<.015:
		clear_visual()
		return
	if not _visual.visible:
		_begin_silk()
	set_endpoints(wrist,tip)
	state = State.RETRACTING if rewind>0. else (State.ATTACHED if flight>=1. else State.CASTING)
	rope_length = span
	# One small, outward cast arc, tensioned immediately on contact.
	var bow := outward.slide((tip-wrist)/span)*minf(.27,span*.022)*sin(PI*flight)
	for i in PARTICLE_COUNT:
		var f := float(i)/LAST
		_points[i] = wrist.lerp(tip,f)+bow*(4.*f*(1.-f))
	_visual.show()
	_update_skin()

func clear_visual() -> void:
	state = State.IDLE
	_visual.hide()

func release_end() -> void:
	if state == State.ATTACHED:
		state = State.FREE

func kick(impulse: Vector3) -> void:
	if state not in [State.ATTACHED, State.FREE]:
		return
	for i in range(1, LAST):
		var envelope := sin(PI * float(i) / LAST)
		_previous[i] -= impulse * envelope / float(Engine.physics_ticks_per_second)

func retract(duration := 0.42) -> void:
	if state == State.IDLE:
		return
	state = State.RETRACTING
	_elapsed = 0.0
	_duration = maxf(duration, 0.07)
	_start_length = maxf(0.03, rope_length)

func sample_points() -> PackedVector3Array:
	return _points.duplicate()

func prepare_surface(start: Vector3, end: Vector3) -> void:
	if not _strand_mesh:
		return
	if not _visual.visible:
		_begin_silk()
	set_endpoints(start, end)
	for knot in PARTICLE_COUNT:
		_points[knot] = start.lerp(end, float(knot) / LAST)
	_last_step = _points.duplicate()
	_visual.show()
	_update_skin()

func _physics_process(delta: float) -> void:
	advance(delta)

## The normal caller is _physics_process. Fixed-step tests can call this directly.
func advance(delta: float) -> void:
	if state == State.IDLE or delta <= 0.0:
		return
	if interpolate_visuals:
		_last_step = _points.duplicate()
	_elapsed += delta
	if state == State.CASTING:
		_advance_cast()
	else:
		if state == State.RETRACTING:
			var progress := clampf(_elapsed / _duration, 0.0, 1.0)
			rope_length = lerpf(_start_length, 0.025, smoothstep(0.0, 1.0, progress))
			if progress >= 1.0:
				state = State.IDLE
				_visual.hide()
				finished_retracting.emit()
				return
		_integrate(delta)
	if not interpolate_visuals:
		_update_skin()

func _advance_cast() -> void:
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	var flight := 1.0 - pow(1.0 - progress, 2.35)
	var end := _base.lerp(_tip_pin, flight)
	var arc := sin(progress * PI) * minf(_base.distance_to(_tip_pin) * .08, .42)
	for i in range(PARTICLE_COUNT):
		var fraction := float(i) / LAST
		_previous[i] = _points[i]
		_points[i] = _base.lerp(end, fraction) + Vector3.UP * sin(fraction * PI) * arc
	if progress < 1.0:
		return
	for i in range(PARTICLE_COUNT):
		_previous[i] = _points[i]
	rope_length = maxf(_base.distance_to(_tip_pin) * _slack, .03)
	state = State.ATTACHED
	reached_anchor.emit()

func _integrate(delta: float) -> void:
	var pinned_end := state == State.ATTACHED
	if pinned_end:
		var span := _base.distance_to(_tip_pin)
		if attached_slack_limit > 1.0:
			rope_length = minf(rope_length, span * attached_slack_limit)
		rope_length = maxf(rope_length, span * 1.002)
	var last_dynamic := LAST - 1 if pinned_end else LAST
	var gravity_step := Vector3.DOWN * gravity * delta * delta
	for i in range(1, last_dynamic + 1):
		var current := _points[i]
		var velocity_step := (current - _previous[i]).limit_length(28.0 * delta)
		_points[i] = current + velocity_step * damping + gravity_step
		_previous[i] = current

	var rest_distance := rope_length / LAST
	for iteration in range(solver_iterations):
		_points[0] = _base
		if pinned_end:
			_points[LAST] = _tip_pin
		# Alternating sweep direction reduces bias toward either end.
		for offset in range(LAST):
			var a := offset if iteration % 2 == 0 else LAST - 1 - offset
			var b := a + 1
			var direction := _points[b] - _points[a]
			var distance := direction.length()
			if distance <= rest_distance:
				continue
			var correction := direction * ((distance - rest_distance) / distance)
			var a_fixed := a == 0
			var b_fixed := b == LAST and pinned_end
			if not a_fixed:
				_points[a] += correction * (1.0 if b_fixed else 0.5)
			if not b_fixed:
				_points[b] -= correction * (1.0 if a_fixed else 0.5)
	_points[0] = _base
	if pinned_end:
		_points[LAST] = _tip_pin

# Locker and intro lines have no traversal controller. Their close-up
# materials are local to the strand and may be reused between suits.
func set_cinematic_suit(index: int) -> void:
	const Suits = preload("res://suit_catalog.gd")
	var red: bool = index >= 0 and Suits.TAGS[index] == Suits.CARNAGE
	if _cinematic_red == red: return
	_cinematic_red = red
	if render_thin_strand:
		_begin_silk()
		return
	for mesh in _meshes:
		var silk := mesh.material_override as StandardMaterial3D
		silk.albedo_color = Color("981b13") if red else Color("afc0d3")
		silk.emission = Color("b9321e") if red else Color("75849a")

func _begin_silk() -> void:
	if not _strand_mesh:
		return
	var black: bool = _cinematic_red or (symbiote_active.is_valid() and symbiote_active.call())
	var red: bool = _cinematic_red or (black and carnage_active.is_valid() and carnage_active.call())
	_core_material.set_shader_parameter("carnage", red)
	_wrap_material.set_shader_parameter("carnage", red)
	_core_material.set_shader_parameter("black_silk", black)
	_wrap_material.set_shader_parameter("black_silk", black)

func _update_skin(support := Vector3.INF) -> void:
	var parent_inverse := skeleton.global_transform.affine_inverse()
	var frame := _frame_basis
	var visible_points := _points.duplicate()
	if interpolate_visuals and _last_step.size() == PARTICLE_COUNT:
		var fraction := Engine.get_physics_interpolation_fraction()
		for i in PARTICLE_COUNT:
			visible_points[i] = _last_step[i].lerp(_points[i], fraction)
	# The wrist is animated after the rope physics tick. Keep the drawn line pinned to its current pose.
	var wrist_delta := _base - visible_points[0]
	for i in 5:
		visible_points[i] += wrist_delta * (1.0 - smoothstep(0.0, 5.0, float(i)))
	# Transverse wave dissipates after the catch. Leave both contacts and physics untouched.
	var age := _elapsed-_duration
	if interpolate_visuals and state==State.ATTACHED and age>=0. and age<.39:
		var lateral := (visible_points[-1]-visible_points[0]).cross(Vector3.UP).normalized()
		for i in range(1,PARTICLE_COUNT-1):
			var f:=float(i)/(PARTICLE_COUNT-1)
			visible_points[i]+=lateral*(.102*sin(PI*f)*sin(f*TAU*2.5-age*39.)*(1.-age/.39))
	# Reserve the first span for both hands after interpolation and waves.
	# The simulated rope still begins at the leading hand.
	if support.is_finite() and support.distance_squared_to(_base) > .000001:
		visible_points[1] = _base
		visible_points[0] = support
	var previous_center := parent_inverse * visible_points[0]
	var bounds := AABB(previous_center, Vector3.ZERO)
	var meters := 0.0
	for i in PARTICLE_COUNT:
		var left := maxi(0, i - 1)
		var right := mini(LAST, i + 1)
		var tangent := (parent_inverse.basis * (visible_points[right] - visible_points[left])).normalized()
		if tangent.length_squared() > .5:
			frame = (Basis(Quaternion(frame.y, tangent)) * frame).orthonormalized()
		if i == 0:
			_frame_basis = frame
		var center := parent_inverse * visible_points[i]
		if _strand_mesh:
			meters += previous_center.distance_to(center)
			_knots[i] = Vector4(center.x, center.y, center.z, meters)
			_cross_x[i] = frame.x
			_cross_z[i] = frame.z
			previous_center = center
			bounds = bounds.expand(center)
		else:
			skeleton.set_bone_global_pose(_bones[i], Transform3D(frame, center))
	if _strand_mesh:
		_strand_mesh.custom_aabb = bounds.grow(.15)
		_strand_mesh.visible = meters > .01
		for material: ShaderMaterial in [_core_material, _wrap_material]:
			material.set_shader_parameter("knots", _knots)
			material.set_shader_parameter("cross_x", _cross_x)
			material.set_shader_parameter("cross_z", _cross_z)
		return
	for mesh in _meshes:
		var inverse := mesh.global_transform.affine_inverse()
		var mesh_bounds := AABB(inverse * visible_points[0], Vector3.ZERO)
		for point in visible_points:
			mesh_bounds = mesh_bounds.expand(inverse * point)
		mesh.custom_aabb = mesh_bounds.grow(.15)

func _build_strand_mesh() -> void:
	_knots.resize(PARTICLE_COUNT)
	_cross_x.resize(PARTICLE_COUNT)
	_cross_z.resize(PARTICLE_COUNT)
	var silk := display_material as StandardMaterial3D
	_core_material = ShaderMaterial.new()
	_core_material.shader = CORE_SHADER
	_core_material.set_shader_parameter("silk_color", silk.albedo_color if silk else Color("#afc0d3"))
	_core_material.set_shader_parameter("glint", silk.emission if silk else Color("#75849a"))
	if silk:
		_core_material.set_shader_parameter("fibers", silk.normal_texture)
	_wrap_material = ShaderMaterial.new()
	_wrap_material.shader = WRAP_SHADER
	_wrap_material.set_shader_parameter("wraps", WRAP_MASK)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	builder.set_material(_core_material)
	for side in TUBE_SIDES:
		var a := float(side) / TUBE_SIDES
		var b := float(side + 1) / TUBE_SIDES
		if side > 0:
			_add_core_vertex(builder, LAST, a)
			_add_core_vertex(builder, 0, a)
		for knot in PARTICLE_COUNT:
			_add_core_vertex(builder, knot, a)
			_add_core_vertex(builder, knot, b)
	var mesh := builder.commit()
	builder.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	builder.set_material(_wrap_material)
	for plane in 2:
		if plane == 1:
			_add_wrap_vertex(builder, LAST, 0, 1.0)
			_add_wrap_vertex(builder, 0, 1, 0.0)
		for knot in PARTICLE_COUNT:
			_add_wrap_vertex(builder, knot, plane, 0.0)
			_add_wrap_vertex(builder, knot, plane, 1.0)
	builder.commit(mesh)
	_strand_mesh = MeshInstance3D.new()
	_strand_mesh.mesh = mesh
	_strand_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(_strand_mesh)

func _add_core_vertex(builder: SurfaceTool, knot: int, fraction: float) -> void:
	var axis := Vector3(cos(TAU * fraction), 0.0, sin(TAU * fraction))
	var radius := STRAND_RADIUS * lerpf(1.0, .66, smoothstep(.67, 1.0, float(knot) / LAST))
	builder.set_uv(Vector2(fraction * 1.9, 0.0))
	builder.set_uv2(Vector2(knot, 0))
	builder.set_normal(axis)
	builder.set_tangent(Plane(Vector3(-axis.z, 0.0, axis.x), -1.0))
	builder.add_vertex(axis * radius * strand_scale)

func _add_wrap_vertex(builder: SurfaceTool, knot: int, plane: int, edge: float) -> void:
	builder.set_uv(Vector2(0.0, edge))
	builder.set_uv2(Vector2(knot, plane))
	builder.add_vertex(Vector3((2.0 * edge - 1.0) * WRAP_RADIUS * strand_scale, 0.0, 0.0))

## A tensioned bundle can fork at any of the sampled knots. Reuse the
## normal rig's skinning, texture coordinates and radius taper.
func draw_curve(points: PackedVector3Array) -> void:
	assert(points.size() == PARTICLE_COUNT)
	_points = points
	set_endpoints(points[0], points[LAST])
	state = State.ATTACHED
	_visual.show()
	_update_skin()
