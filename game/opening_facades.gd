extends RefCounted
## Offline sets use the same imported mesh library, reflective pane shader and
## skyline capture as the playable blocks. Never modify the cached originals.
const Glass = preload("res://shaders/facade.gdshader")
const Skyline = preload("res://shaders/city_panorama.res")
const Looks = preload("res://city_atmosphere.gd")
const MESHES = "res://assets/city_stream/meshes/"
var panes = {}
var paths = {}
var sky
var look
var winter: bool
var direction: Vector3

func _init(index: int, sun: Vector3):
	winter = index == Looks.SNOW
	look = Looks.profile(index)
	sky = load(Looks.DIRECTORY + str(look[1]) + ".png")
	direction = sun.normalized()
	for name in DirAccess.get_files_at(MESHES):
		if "_sourced_" in name and name.ends_with(".res"):
			paths[name.left(4).to_int()] = MESHES + name

func block(parent: Node3D, index: int, center: Vector3, size: Vector3, angle: float):
	var node = MeshInstance3D.new()
	node.mesh = load(paths[index])
	var bounds = node.mesh.get_aabb()
	parent.add_child(node)
	node.rotation.y = angle
	node.scale = size / bounds.size
	node.position = center - node.basis * (bounds.get_center() - Vector3.UP*bounds.size.y*.5)
	node.lod_bias = 48.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	finish(node)
	return node

func finish(node: MeshInstance3D):
	for i in node.mesh.get_surface_count():
		var source = node.mesh.surface_get_material(i)
		if not source: continue
		if not source.get_meta("sourced_glass",false):
			if winter and source is ShaderMaterial:
				if not panes.has(source):
					var wall=source.duplicate()
					wall.set_shader_parameter("city_sky",sky)
					wall.set_shader_parameter("sun_direction",direction)
					wall.set_shader_parameter("sun_color",Color(look[5]).lerp(Color.WHITE,.29).darkened(.35))
					wall.set_shader_parameter("shadow_color",Color(look[4]))
					wall.set_shader_parameter("rim_color",Color(look[6]))
					wall.set_shader_parameter("baked_fill",.41)
					wall.set_shader_parameter("powered_emission",.83)
					wall.set_shader_parameter("snow_cover",true)
					panes[source]=wall
				node.set_surface_override_material(i,panes[source])
			continue
		if not panes.has(source):
			var mat = ShaderMaterial.new()
			mat.shader = Glass
			mat.set_shader_parameter("city_panorama", Skyline)
			mat.set_shader_parameter("city_sky", sky)
			mat.set_shader_parameter("glass_reflection",Color(look[3]).lerp(Color(look[6]),.34))
			mat.set_shader_parameter("sun_direction",direction)
			mat.set_shader_parameter("sun_color",Color(look[5]).lerp(Color.WHITE,.42).darkened(.24 if winter else 0.))
			mat.set_shader_parameter("night",float(winter))
			mat.set_shader_parameter("interior_light",.78 if winter else .095)
			panes[source] = mat
		node.set_surface_override_material(i,panes[source])
