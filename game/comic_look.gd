extends RefCounted

const SURFACE = preload("res://shaders/comic.gdshader")
const SCREEN = preload("res://shaders/comic_screen.gdshader")
const WEB_SURFACE = preload("res://shaders/comic_web_surface.gdshader")
const WEB_CUTOUT = preload("res://shaders/comic_web_cutout.gdshader")
const WEB_SCREEN = preload("res://shaders/comic_web_screen.gdshader")

static func apply_city(city_art: Node3D) -> Array[ShaderMaterial]:
	var materials: Dictionary = {}
	for node in city_art.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		for slot in instance.mesh.get_surface_count():
			var source := instance.get_active_material(slot) as BaseMaterial3D
			if source == null or source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			var sourced_building := str(instance.name).begins_with("Solid_facade_Sourced_")
			var key := [source, sourced_building]
			if not materials.has(key):
				materials[key] = ink_material(source, sourced_building)
			instance.set_surface_override_material(slot, materials[key])
	var result: Array[ShaderMaterial] = []
	result.assign(materials.values())
	return result

static func ink_material(source: BaseMaterial3D, sourced_building := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	var color := source.albedo_color
	var label := source.resource_name
	if source.albedo_texture != null:
		match label:
			"City brick": color = Color("#a88876")
			"City rose": color = Color("#c19389")
			"City sand": color = Color("#c4a680")
			"City concrete": color = Color("#a6887e")
			"City asphalt": color = Color("#626780")
			"Harbor asphalt": color = Color("#9da8c7")
			"Harbor concrete": color = Color("#ced0db")
			"City ocher": color = Color("#b59672")
			"City sage": color = Color("#899688")
			"City bone": color = Color("#c8beac")
			"City copper": color = Color("#b47d6d")
			"Roofscape tar": color = Color("#758398")
			"Roofscape shale": color = Color("#65768b")
			"Roofscape wet patch": color = Color("#4b6588")
	material.set_shader_parameter("albedo", color)
	material.set_shader_parameter("albedo_texture", source.albedo_texture)
	material.set_shader_parameter("uv_scale", Vector2(source.uv1_scale.x, source.uv1_scale.y))
	material.set_shader_parameter("uv_offset", Vector2(source.uv1_offset.x, source.uv1_offset.y))
	material.set_shader_parameter("use_vertex_color", source.vertex_color_use_as_albedo)
	var masonry := label.begins_with("City ") and (
		"facade" in label.to_lower() or label in ["City brick", "City rose", "City sand",
		"City slate", "City teal", "City ocher", "City sage", "City bone", "City copper"])
	var role := label.to_lower()
	var windows := sourced_building and ("glass" in role or "glazing" in role) and "balustrade" not in role
	if windows:
		material.set_meta("sourced_glass", true)
		material.set_shader_parameter("facade_windows", true)
	material.set_shader_parameter("masonry", .70 if masonry else (.39 if sourced_building and not windows else 0.0))
	material.set_shader_parameter("practical", source.resource_name.begins_with("City neon_")
		or source.resource_name.begins_with("City glass_") or source.resource_name == "City lettering"
		or (label.begins_with("Roofscape ") or label.begins_with("City sign ")) and source.emission_enabled)
	if source.emission_enabled:
		material.set_shader_parameter("emission", source.emission * source.emission_energy_multiplier)
		material.set_shader_parameter("emission_texture", source.emission_texture)
	if source.normal_enabled and source.normal_texture != null:
		material.set_shader_parameter("surface_normal", source.normal_texture)
		material.set_shader_parameter("surface_relief", source.normal_scale)
	if source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or (
			source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and source.albedo_texture != null):
		material.set_shader_parameter("alpha_cutoff", 0.42)
	material.set_shader_parameter("shadow_color", Color(0.49, 0.34, 0.62))
	var roof := label.begins_with("Roofscape ")
	material.set_shader_parameter("roof_finish", label in [
		"Roofscape tar", "Roofscape shale", "Roofscape slate", "Roofscape rolled zinc",
		"Roofscape aged clay", "Roofscape paving", "Roofscape wet patch",
	])
	if label.begins_with("City glass_"):
		material.set_meta("city_glass", label.trim_prefix("City glass_"))
	material.set_shader_parameter("light_threshold", 0.43 if roof else 0.38)
	material.set_shader_parameter("shade_reach", 0.71 if roof else 0.82)
	material.set_shader_parameter("dot_size", 4.7)
	material.set_shader_parameter("crisp_shadows", false)
	material.set_shader_parameter("rim", 0.14)
	material.set_shader_parameter("rim_color", Color(1.0, 0.72, 0.43))
	material.set_shader_parameter("rim_width", 0.16)
	return material

static func use_web_surface(material: ShaderMaterial) -> void:
	var parameters := {}
	for key: StringName in [&"albedo", &"albedo_texture", &"uv_scale", &"uv_offset", &"use_vertex_color",
		&"alpha_cutoff", &"emission", &"emission_texture", &"practical", &"facade_windows"]:
		var value: Variant = material.get_shader_parameter(key)
		if value != null:
			parameters[key] = value
	material.shader = WEB_CUTOUT if float(parameters.get(&"alpha_cutoff", 0.0)) > 0.0 else WEB_SURFACE
	if material.shader == WEB_SURFACE:
		parameters.erase(&"alpha_cutoff")
	for key: StringName in parameters:
		material.set_shader_parameter(key, parameters[key])

static func use_web_mesh(mesh: Mesh) -> void:
	for slot in mesh.get_surface_count():
		var source := mesh.surface_get_material(slot) as BaseMaterial3D
		if source != null:
			var material := ink_material(source)
			use_web_surface(material)
			mesh.surface_set_material(slot, material)

static func is_web_surface(shader: Shader) -> bool:
	return shader == WEB_SURFACE or shader == WEB_CUTOUT

static func add_screen_pass(camera: Camera3D, web := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WEB_SCREEN if web else SCREEN
	material.set_shader_parameter("line_color", Color(0.13, 0.075, 0.22))
	material.set_shader_parameter("line_width", 1.2)
	material.set_shader_parameter("depth_threshold", 0.032)
	material.set_shader_parameter("creases", 0.24)
	material.set_shader_parameter("fade_start", 145.0)
	material.set_shader_parameter("fade_end", 620.0)
	material.set_shader_parameter("saturation", 1.16)
	material.set_shader_parameter("contrast", 1.08)
	material.set_shader_parameter("misregistration", 0.6)
	material.set_shader_parameter("paper_amount", 0.07)
	material.set_shader_parameter("paper_color", Color(1.0, 0.96, 0.90))
	material.set_shader_parameter("grain", 0.018)

	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	var quad := MeshInstance3D.new()
	quad.name = "ComicInk"
	quad.mesh = mesh
	quad.extra_cull_margin = 16_384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.material_override = material
	camera.add_child(quad)
	return material
