extends Node
## Reflect the closest façade with a single virtual camera. Only the live
## rig and nearby shell meshes are in its layer. Materials in that layer
## never read the viewport, avoiding a feedback loop on WebGL.
const LAYER := 19
const PROXY_SHADER = preload("res://shaders/reflected_block.gdshader")
const PANORAMA = preload("res://shaders/city_panorama.res")
const RADIUS := 13.
const RANGE := 136.
var view := SubViewport.new()
var lens := Camera3D.new()
var enabled := true
var quality := 0.
var _rider
var _rig_id := 0
var _plane := Vector4.ZERO
var _weight := 0.
var _clock := 0.
var _center := Vector3.INF
var _dirty := false
var _refresh_delay := 0.
var _aspect := 0.
var _blocks: Array[WeakRef] = []
var _materials := {}
var _shells: Array[MeshInstance3D] = []

func _ready() -> void:
	process_priority = 10
	view.name = "FacadeReflection"
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.size = Vector2i(2,2)
	view.mesh_lod_threshold = 12.
	view.positional_shadow_atlas_size = 0
	view.canvas_cull_mask = 0
	add_child(view)
	lens.cull_mask = 1 << (LAYER - 1)
	lens.far = RANGE
	lens.near = .075
	lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(lens)
	lens.make_current()
	set_process(false)

func track(rider) -> void:
	_rider = rider
	rider.camera.set_cull_mask_value(LAYER, false)
	set_process(true)

func bind(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("mirror_view", view.get_texture())
	mat.set_shader_parameter("city_panorama", PANORAMA)

func register_shell(mesh: MeshInstance3D, material: ShaderMaterial) -> void:
	if not mesh.has_meta(&"mirror_shell"):
		mesh.set_meta(&"mirror_shell", true)
		_blocks.append(weakref(mesh))
		_dirty = true
	if not _materials.has(material):
		var proxy := ShaderMaterial.new()
		proxy.shader = PROXY_SHADER
		proxy.set_shader_parameter("paint", material.get_shader_parameter("albedo_texture"))
		_materials[material] = proxy
	var shell: ShaderMaterial = _materials[material]
	shell.set_shader_parameter("sunlight", material.get_shader_parameter("sun_direction"))
	shell.set_shader_parameter("night", material.get_shader_parameter("night"))
	var shade: Color = material.get_shader_parameter("shadow_color")
	shell.set_shader_parameter("sky_tint", Vector3(shade.r, shade.g, shade.b))

func _refresh(center: Vector3) -> void:
	_center = center
	_dirty = false
	_refresh_delay = .45
	var count := 0
	for i in range(_blocks.size()-1,-1,-1):
		var src := _blocks[i].get_ref() as MeshInstance3D
		if not src:
			_blocks.remove_at(i)
			continue
		var bounds := src.global_transform * src.get_aabb()
		if center.distance_squared_to(center.clamp(bounds.position,bounds.end)) > RANGE * RANGE:
			continue
		if count == _shells.size():
			var shell := MeshInstance3D.new()
			shell.layers = 1 << (LAYER - 1)
			shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shell.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			view.add_child(shell)
			_shells.append(shell)
		var copy := _shells[count]
		copy.material_override = _materials[src.mesh.surface_get_material(0)]
		copy.mesh = src.mesh
		copy.global_transform = src.global_transform
		copy.visible = true
		count += 1
	for i in range(count,_shells.size()):
		_shells[i].visible = false
		_shells[i].mesh = null

func _find_plane(eye: Camera3D, center: Vector3, dt: float) -> float:
	var wall = _rider.wall_run
	if wall.active:
		var n: Vector3 = wall.normal
		_plane = Vector4(n.x,n.y,n.z,n.dot(wall.wall_point))
		_clock = 0.
	else:
		_clock -= dt
		if _clock <= 0.:
			_clock = .075
			var hit: Dictionary = _rider.street.hit(eye.global_position,eye.global_position - eye.global_basis.z * 19.,4)
			_plane = Vector4.ZERO
			if not hit.is_empty() and absf(hit.normal.y) < .24:
				var n: Vector3 = hit.normal
				_plane = Vector4(n.x,n.y,n.z,n.dot(hit.position))
	var normal := Vector3(_plane.x,_plane.y,_plane.z)
	if normal.is_zero_approx() or normal.dot(eye.global_position) <= _plane.w + .08:
		return 0.
	# The facade shader samples the portrait only inside its 8 m ellipsoid.
	# Even with tilted walls, a more distant plane cannot intersect that volume.
	var separation := normal.dot(center)-_plane.w
	var reach := 8.*sqrt(1.+.5625*normal.y*normal.y)+.4
	if absf(separation)>reach:return 0.
	# A virtual image fully behind the camera cannot be sampled by a window.
	var image := center - 2.*normal*separation
	if eye.global_basis.z.dot(image-eye.global_position)>3.:return 0.
	return 1. - smoothstep(5.,RADIUS,absf(separation))

func _stop() -> void:
	if _weight>0. or view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		RenderingServer.global_shader_parameter_set("city_mirror_weight", 0.)
	_weight = 0.

func _sync_rig() -> void:
	if _rig_id != _rider.hero.model.get_instance_id():
		_rig_id = _rider.hero.model.get_instance_id()
		for part: GeometryInstance3D in _rider.hero.model.find_children("*","GeometryInstance3D",true,false):
			part.set_layer_mask_value(LAYER,true)

# Prime the transparent viewport, skinned rig and shell program during the
# existing covered crane frame. No repeated reflection draws in the locker.
func warm_departure(eye: Camera3D, landing: Vector3) -> void:
	if not enabled: return
	set_process(false)
	_sync_rig()
	_refresh(landing)
	lens.global_transform = eye.global_transform
	lens.fov = eye.fov
	var sample := MeshInstance3D.new()
	var proxy := ShaderMaterial.new()
	proxy.shader = PROXY_SHADER
	sample.material_override = proxy
	sample.layers = 1 << (LAYER-1)
	sample.mesh = QuadMesh.new()
	lens.add_child(sample)
	sample.position.z = -6.
	view.size = Vector2i(96,60)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	sample.queue_free()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(true)

var mirror_elapsed:=0.
func _process(dt: float) -> void:
	if not enabled or not is_instance_valid(_rider) or not _rider.is_processing() or _rider.preview_mode:
		_stop()
		return
	var eye: Camera3D = _rider.camera
	var center: Vector3 = _rider.hero.global_position + Vector3.UP
	var intensity := _find_plane(eye,center,dt)
	if intensity <= .001:
		_stop()
		return
	_sync_rig()
	_refresh_delay -= dt
	if center.distance_squared_to(_center) > 48. * 48. or (_dirty and _refresh_delay <= 0.):
		_refresh(center)
	# Ignore small aspect changes caused by dynamic resolution rounding.
	var size := eye.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(1., size.y)
	mirror_elapsed+=dt
	var interval:=1./30. if _rider.velocity.length_squared()>1. else 1./12.
	if _weight>0. and mirror_elapsed+.0005<interval and absf(aspect-_aspect)<=.01:return
	mirror_elapsed=fmod(mirror_elapsed+.0005,interval)
	if _weight==0. or absf(aspect - _aspect) > .01:
		_aspect = aspect
		var h := 144 if quality > .58 else (180 if quality > .2 else 240)
		view.size = Vector2i(clampi(roundi(h * aspect), 2, 1536), h)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Vector3(_plane.x,_plane.y,_plane.z)
	var offset := n.dot(eye.global_position) - _plane.w
	var origin := eye.global_position - 2. * n * offset
	var forward := (-eye.global_basis.z).bounce(n)
	var up := eye.global_basis.y.bounce(n)
	lens.global_transform = Transform3D(Basis.looking_at(forward,up),origin)
	lens.fov = eye.fov
	_weight = move_toward(_weight,intensity,dt * 9.)
	RenderingServer.global_shader_parameter_set("city_mirror_plane", _plane)
	RenderingServer.global_shader_parameter_set("city_wall_contact", center)
	RenderingServer.global_shader_parameter_set("city_mirror_weight", _weight)

func _exit_tree() -> void:
	_stop()
