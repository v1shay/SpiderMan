extends Node3D

const ART := "res://assets/golden-hour-district.glb"
const FULL_ART := "res://assets/city_rebuild/city.glb"
const VEHICLE_ART := "res://assets/city_rebuild/street-vehicles.glb"
const DRESSING_ART := [
	"res://assets/city_rebuild/harbor-buildings.glb",
	"res://assets/city_rebuild/harbor-props.glb",
	"res://assets/city_rebuild/harbor-fixtures.glb",
	"res://assets/city_rebuild/street-dressing.glb",
	"res://assets/city_rebuild/street-signs.glb",
]
const Interactions = preload("res://city_interactions.gd")
const CityStream = preload("res://city_stream.gd")
const CANOPIES = preload("res://assets/city_stream/canopies.res")
const WebPacks = preload("res://web_packs.gd")
const CityAirTraffic = preload("res://city_air_traffic.gd")
const WaterShader = preload("res://shaders/harbor_water.gdshader")
const PROFILES := "res://assets/city_rebuild/interaction-profiles.json"
const SOURCE_MANIFEST := "res://assets/city_rebuild/harbor-sources.json"
const INSPECT_LAYER := 8
const StreetLife = preload("res://city_street_life.gd")
const REFLECTION = preload("res://shaders/street_reflection.gdshader")
const PRACTICALS := "res://assets/city_rebuild/street-practicals.json"
const Atmospheres = preload("res://city_atmosphere.gd")
const ComicLook = preload("res://comic_look.gd")
const SUNSET = preload("res://assets/golden-sunset.png")
const SKY_SHADER = preload("res://painted_sky.gdshader")
const PLAY_BOUNDS := Rect2(-108.0, -240.0, 220.0, 296.0)
const ROOF_YAW := -.50
const WALL_LAYER := 4
const TERRAIN_COLLIDER := "Solid_foundation_Continuous terrain"

var sky_mode=false
var skyline
var swing_bars=Interactions.new()
var sockets: Array[Dictionary] = []
var _socket_cells: Dictionary[Vector2i, Array] = {}
var _ray := PhysicsRayQueryParameters3D.new()
var solid_count := 0
var prop_count := 0
var source_lamp_count := 0
var parked_vehicle_count := 0
var browser_start := Vector3.INF
var roof_floor := Vector3(-13.2, 26.0, -7.0)
var street_floor := Vector3(2.0, 4.0, -150.0)
var full_city := false
var browser_city := OS.has_feature("full_city_web")
var bake_source := false
var load_all_cells := false
var stream: CityStream
var web_packs: WebPacks
var play_bounds := PLAY_BOUNDS
var snowfall: MultiMeshInstance3D
var atmosphere_index := 0
var city_art: Node3D
var street_life: StreetLife
var air_traffic: CityAirTraffic
var semantics: Dictionary[String, Dictionary] = {}
var _interactions: Interactions
var _profiles: Dictionary = {}
var _sources: Dictionary = {}
var _collision_cache: Dictionary[Mesh, Shape3D] = {}
var _has_continuous_terrain := false
var sky_rotation := 0.0
var sky_exposure := 1.0
var _sky_phase := 0.
var _sky_speed := 0.
var _water: ShaderMaterial
var _carried: MeshInstance3D
var _web_prop: MeshInstance3D
var _carry_start := Vector3.ZERO
var _place_target := Vector3.INF
var carry_phase := 0.
var carry_large := false
var _carried_layer := 0
var _carried_body: StaticBody3D
var _reflection_meshes: Array[MeshInstance3D] = []
var _reflections: Array[ShaderMaterial] = []
var _ink_materials: Array[ShaderMaterial] = []
var _practicals: Array[OmniLight3D] = []
var _ambient: Environment
var _sky_paint: ShaderMaterial
var _masonry: Dictionary = {}
const FacadeMirror = preload("res://facade_mirror.gd")
const NEWSPRINT = preload("res://assets/signal/press.png")
const GIG_SHEET = preload("res://assets/signal/flyers.png")
const FACADE = preload("res://shaders/facade.gdshader")
var mirror: FacadeMirror
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _print: ShaderMaterial

func _ready() -> void:
	name = "Golden Day city" if full_city else "Golden Day district"
	if full_city:
		get_viewport().mesh_lod_threshold = 5.0 if browser_city else 2.0
	_light_city()
	if full_city and not bake_source and FileAccess.file_exists(CityStream.INDEX):
		if browser_city and FileAccess.file_exists(WebPacks.MANIFEST):
			web_packs = WebPacks.new()
			add_child(web_packs)
			if OS.has_feature("web"):
				play_bounds=Rect2(-32768.,-32768.,65536.,65536.)
				return
		mirror = FacadeMirror.new()
		add_child(mirror)
		_build_streamed_city()
		if web_packs:
			_add_harbor_water()
			set_atmosphere(atmosphere_index)
			street_life = StreetLife.new()
			street_life.packs = web_packs
			street_life.set_process(false)
			street_life.set_physics_process(false)
			add_child(street_life)
			_start_web_city_life()
		else:
			_start_city_life()
		return
	var scene: PackedScene = load(FULL_ART if full_city else ART)
	var art := scene.instantiate() as Node3D
	add_child(art)
	var fleet: Node3D
	if full_city:
		_profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILES)).profiles
		_sources = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_MANIFEST)).sources
		var vehicle_scene: PackedScene = load(VEHICLE_ART)
		fleet = vehicle_scene.instantiate()
		fleet.name = "StreetVehicles"
		art.add_child(fleet)
		for path in DRESSING_ART:
			var dressing: PackedScene = load(path)
			if dressing:
				var layer := dressing.instantiate() as Node3D
				layer.name = path.get_file().get_basename()
				art.add_child(layer)
		load("res://tools/fit_city.gd").new().apply(art)
	city_art = art
	_has_continuous_terrain = art.find_child(TERRAIN_COLLIDER, true, false) != null
	if not bake_source:
		_ink_materials = ComicLook.apply_city(art)
	var map_bounds := Rect2()
	var original_furniture: Dictionary[String, AABB] = {}
	var furniture_samples: Dictionary[String, MeshInstance3D] = {}
	for child in art.find_children("*", "MeshInstance3D", true, false):
		var instance := child as MeshInstance3D
		var words := str(instance.name).split(" part ", false, 1)
		if full_city and words.size() == 2 and words[0].begins_with("Prop_decor_"):
			var model := words[0].trim_prefix("Prop_decor_")
			var key := model + "/" + words[1].get_slice("_", 1)
			var extent := instance.global_transform * instance.get_aabb()
			if original_furniture.has(key):
				original_furniture[key] = original_furniture[key].merge(extent)
			else:
				original_furniture[key] = extent
				furniture_samples[key] = instance
			continue
		_register_art(instance)
		if full_city and str(instance.name).to_lower().begins_with("solid_"):
			var bounds := instance.global_transform * instance.get_aabb()
			var footprint := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
			map_bounds = map_bounds.merge(footprint) if map_bounds.has_area() else footprint
	for key in original_furniture:
		var bounds := original_furniture[key]
		var seating := key.begins_with("modular_street_seating")
		var kind := "bench" if seating else "planter"
		var size := bounds.size * (Vector3(.83, .94, .83) if seating else Vector3(.70, .70, .70))
		var body := solid_box("Original " + kind, bounds.get_center(), size)
		_record(furniture_samples[key], body, kind, "", bounds, ["inspect"])
		prop_count += 1
	if full_city and map_bounds.has_area():
		play_bounds = map_bounds.grow(12.0)
	if full_city and not bake_source:
		_start_city_life()

func _read_semantics(data: Variant) -> void:
	# Native and older bundles have full records. Web exports share immutable
	# profile data, with separate transforms and mutable action lists per prop.
	if data is Dictionary:
		semantics.assign(data)
		return
	semantics.clear()
	for row: Array in data[1]:
		var profile: Array = data[0][int(row[1])]
		semantics[row[0]] = {
			"id": row[0], "kind": profile[0], "asset": profile[1],
			"actions": profile[2].duplicate(), "animation_roles": profile[3].duplicate(),
			"animation_owner": row[4] if row.size() > 4 else row[0],
			"center_m": row[2], "size_m": row[3], "height_m": row[3][1]
		}

func _build_streamed_city() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CityStream.INDEX))
	var b: Array = index.bounds
	play_bounds = Rect2(b[0], b[1], b[2], b[3])
	solid_count = index.counts[0]
	prop_count = index.counts[1]
	source_lamp_count = index.counts[2]
	parked_vehicle_count = index.counts[3]
	_read_semantics(JSON.parse_string(FileAccess.get_file_as_string(CityStream.ROOT + "semantics.json")))
	preload("res://thread_fixtures.gd").update_records(semantics)
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(CityStream.ROOT + "sockets.json")):
		var raw: Array = row.point
		row.point = Vector3(raw[0], raw[1], raw[2])
		_add_socket_record(row)
	stream = CityStream.new()
	stream.packs = web_packs
	for id: String in CANOPIES.surfaces:
		var row: Dictionary = CANOPIES.surfaces[id]
		if row.has("box"):
			var transform: Transform3D = row.transform
			var key := CityStream.key_at(transform.origin)
			if not stream.replaced_colliders.has(key):
				stream.replaced_colliders[key] = []
			stream.replaced_colliders[key].append(id)
			_add_canopy_truck(id, row)
	add_child(stream)
	stream.mounted.connect(_paint_chunk)
	stream.set_process(false)
	var browser_starts := PackedVector3Array([roof_floor, street_floor])
	if browser_start.is_finite():
		browser_starts.append(browser_start)
	stream.build(index, browser_start if browser_start.is_finite() and not web_packs else roof_floor, load_all_cells, browser_starts)
	city_art = stream

func _add_canopy_truck(id: String, row: Dictionary) -> void:
	var truck := StaticBody3D.new()
	truck.name = "Parked food truck collision"
	truck.set_meta("semantic_id", id)
	truck.set_meta("semantic_kind", "vehicle")
	add_child(truck)
	var bounds: AABB = row.box
	var shape := BoxShape3D.new()
	shape.size = bounds.size * Vector3(.94, .98, .99)
	var base := CollisionShape3D.new()
	base.position = bounds.get_center()
	base.shape = shape
	truck.add_child(base)
	truck.global_transform = row.transform
	var awning := StaticBody3D.new()
	awning.name = "Food truck canopy"
	awning.set_meta("semantic_id", id)
	awning.set_meta("semantic_kind", "surface")
	add_child(awning)
	var cloth := ConcavePolygonShape3D.new()
	cloth.set_faces(row.faces)
	cloth.backface_collision = true
	var canopy := CollisionShape3D.new()
	canopy.shape = cloth
	awning.add_child(canopy)

func canopy_top_at(body: Object, point: Vector3) -> bool:
	if not is_instance_valid(body):
		return false
	var id: String = body.get_meta("semantic_id", "")
	if not CANOPIES.surfaces.has(id):
		return false
	var faces: PackedVector3Array = CANOPIES.surfaces[id].faces
	for offset in range(0, faces.size() - 2, 3):
		var a := faces[offset]
		var b := faces[offset + 1] - a
		var c := faces[offset + 2] - a
		var p := point - a
		var denominator := b.x * c.z - b.z * c.x
		if absf(denominator) < .00001:
			continue
		var u := (p.x * c.z - p.z * c.x) / denominator
		var v := (b.x * p.z - b.z * p.x) / denominator
		if u >= -.12 and v >= -.12 and u + v <= 1.12:
			if absf(p.y - (b.y * u + c.y * v)) < .15:
				return true
	return false

func _paint_chunk(chunk: Node3D) -> void:
	var look := Atmospheres.profile(atmosphere_index)
	for node: GeometryInstance3D in chunk.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh
		if node is MeshInstance3D:
			mesh = node.mesh
		elif node is MultiMeshInstance3D:
			mesh = node.multimesh.mesh
		if mesh:
			# Some older façades gained surfaces after their shadow mesh
			# was baked. GLES still queries those invalid surface indices.
			if mesh is ArrayMesh and mesh.shadow_mesh and mesh.shadow_mesh.get_surface_count() != mesh.get_surface_count():
				mesh.shadow_mesh = null
			for slot in mesh.get_surface_count():
				var material := mesh.surface_get_material(slot) as ShaderMaterial
				if material != null and material.get_meta("atmosphere_index", -1) != atmosphere_index:
					if browser_city and material.shader == ComicLook.SURFACE:
						ComicLook.use_web_surface(material)
					material.set_meta("atmosphere_index", atmosphere_index)
					_paint_material(material, look)
				if mirror and material and material.shader == FACADE and node is MeshInstance3D and mesh.get_surface_count() == 1:
					mirror.register_shell(node, material)

func _start_city_life() -> void:
	_add_street_lights()
	street_life = StreetLife.new()
	add_child(street_life)
	street_life.build()
	_add_harbor_water()
	_start_air_traffic()
	set_atmosphere(atmosphere_index)

func _start_web_city_life() -> void:
	# Let the first playable frame precede background art and traffic initialization.
	if web_packs.phone:
		while web_packs.loading_cover:
			await get_tree().process_frame
	await get_tree().create_timer(.65).timeout
	if sky_mode:return
	_add_street_lights()
	street_life.build()
	if web_packs.phone:
		street_life.set_process(true)
		street_life.set_physics_process(true)
	_update_street_lighting(Atmospheres.profile(atmosphere_index), atmosphere_index in [3, 4, 5, Atmospheres.SNOW])
	# Air traffic is optional. Keep maps off the critical path and omit
	# them entirely on the low-memory tier.
	if web_packs.light_start: return
	while not JavaScriptBridge.get_interface("window").smv2Presented:
		await get_tree().process_frame
	if not sky_mode and await web_packs.fetch("aircraft") and not sky_mode:
		_start_air_traffic()

func _start_air_traffic() -> void:
	air_traffic = CityAirTraffic.new()
	air_traffic.packs = web_packs
	add_child(air_traffic)
	var airspace := {}
	if FileAccess.file_exists(CityStream.ROOT + "airspace.json"):
		airspace = JSON.parse_string(FileAccess.get_file_as_string(CityStream.ROOT + "airspace.json"))
	air_traffic.build(airspace)

func _add_harbor_water() -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = "HarborWater"
	var plane := PlaneMesh.new()
	plane.size = Vector2(11000.0, 11000.0)
	ocean.mesh = plane
	_water = ShaderMaterial.new()
	_water.shader = WaterShader
	ocean.material_override = _water
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.position.y = -12.0
	add_child(ocean)

# Keep the slider as a manual offset. One global angle drives the sky
# and all reflection rays without resubmitting every building material.
func advance_sky(dt: float, moving: bool) -> void:
	var step := minf(dt,.05)
	_sky_speed = move_toward(_sky_speed, .0017 if moving else 0., step*.0011)
	if _sky_speed <= 0.: return
	_sky_phase = fposmod(_sky_phase + _sky_speed * step, 1.)
	RenderingServer.global_shader_parameter_set("city_sky_turn", sky_rotation / 360. + _sky_phase)

func set_sky_adjustment(degrees: float, exposure: float) -> void:
	sky_rotation = degrees
	sky_exposure = exposure
	RenderingServer.global_shader_parameter_set("city_sky_turn", degrees / 360. + _sky_phase)
	_sky_paint.set_shader_parameter("sky_exposure", exposure)

func _add_street_lights() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(PRACTICALS))
	var materials: Dictionary[Color, ShaderMaterial] = {}
	for row: Dictionary in entries:
		var tint := Color(row.tint)
		if not browser_city:
			var light := OmniLight3D.new()
			light.name = "Storefront spill"
			light.light_color = tint
			light.omni_range = 10.5
			light.omni_attenuation = 1.82
			light.distance_fade_enabled = true
			light.distance_fade_begin = 70.0
			light.distance_fade_length = 23.0
			light.position = Vector3(row.lamp[0], row.lamp[1], row.lamp[2])
			add_child(light)
			_practicals.append(light)

		if not materials.has(tint):
			var material := ShaderMaterial.new()
			material.shader = REFLECTION
			material.render_priority = 2
			material.set_shader_parameter("spill_color", tint)
			materials[tint] = material
		var patch := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(float(row.width), 7.0)
		patch.mesh = plane
		patch.material_override = materials[tint]
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.visibility_range_end = 116.0
		patch.position = Vector3(row.road[0], row.road[1], row.road[2])
		patch.rotation.y = -atan2(.861348, .508016)
		add_child(patch)
		_reflection_meshes.append(patch)
	_reflections.assign(materials.values())

func attach_print(camera: Camera3D) -> void:
	_print = ComicLook.add_screen_pass(camera, browser_city)
	if full_city:
		_update_print()

func _update_print() -> void:
	var night := atmosphere_index in [3, 4, 5, Atmospheres.SNOW]
	_print.set_shader_parameter("neon_bleed", .23 if night else 0.0)
	if browser_city:
		_print.set_shader_parameter("sunset", 1.0 if atmosphere_index == 2 else 0.0)
	_print.set_shader_parameter("rain_ink", .40 if atmosphere_index == 5 else 0.0)
	var cobalt := atmosphere_index == 3
	_print.set_shader_parameter("misregistration", 1.32 if cobalt else (.92 if night else .44))
	_print.set_shader_parameter("saturation", 1.09 if cobalt else 1.16)
	_print.set_shader_parameter("paper_amount", .038 if cobalt else .07)

func set_atmosphere(index: int) -> String:
	atmosphere_index = posmod(index, Atmospheres.PROFILES.size())
	var look := Atmospheres.profile(atmosphere_index)
	var rim := Color(look[6])
	var horizon := Color(look[2])
	_sky_paint.set_shader_parameter("painted_sunset", load(Atmospheres.DIRECTORY + str(look[1]) + ".png"))
	_sky_paint.set_shader_parameter("horizon_color", horizon)
	_sky_paint.set_shader_parameter("zenith_color", Color(look[3]))
	_sky_paint.set_shader_parameter("sun_color", Color(look[5]).darkened(.63))
	_sky_paint.set_shader_parameter("sun_strength", minf(1.0, look[9]))
	var winter := atmosphere_index == Atmospheres.SNOW
	if winter and not snowfall:
		snowfall = preload("res://snow_field.gd").new()
		add_child(snowfall)
	if snowfall:
		snowfall.visible = winter
		snowfall.set_process(winter)
		if winter and web_packs and web_packs.light_start:
			snowfall.multimesh.visible_instance_count = 2300
	_sky_paint.set_shader_parameter("painting_strength", .19 if winter else .94)
	_sky_paint.set_shader_parameter("afterglow", float(browser_city and atmosphere_index == 2))
	if _water:
		_water.set_shader_parameter("offshore", Color(look[3]).darkened(.37))
		_water.set_shader_parameter("inshore", horizon.lerp(Color("#567e9a"), .60).darkened(.32))
	var cobalt := atmosphere_index == 3
	_ambient.fog_density = look[10]
	_ambient.fog_light_color = horizon
	_ambient.fog_height = 61.0 if cobalt else 0.0
	_ambient.fog_height_density = .0041 if cobalt else 0.0
	_ambient.ambient_light_color = rim.blend(horizon.lightened(.37))
	_ambient.ambient_light_energy = maxf(.30, float(look[9]) * .54)
	_sun.rotation_degrees = Vector3(-float(look[8]), float(look[7]), 0.0)
	_sun.light_color = Color(look[5])
	_sun.light_energy = float(look[9]) * .82
	_fill.light_color = rim
	var night := atmosphere_index in [3, 4, 5, Atmospheres.SNOW]
	_fill.light_energy = .17 if night else .22
	if stream:
		_paint_chunk(stream)
	else:
		for mat in _ink_materials:
			_paint_material(mat, look)
	_update_street_lighting(look, night)
	if _print != null:
		_update_print()
	return look[0]

func _update_street_lighting(look: Array, night: bool) -> void:
	for lamp in _practicals:
		lamp.visible = night
		lamp.light_energy = 2.35 * look[11]
	for patch in _reflection_meshes:
		patch.visible = night
	for spill in _reflections:
		spill.set_shader_parameter("power", .48 if atmosphere_index == 4 else (.22 if night else 0.0))
	if street_life:
		street_life.set_night(night)

# Each of the painted façades has a three-by-three grid. Bounds are
# fractions of a single tile, inside the trim and brickwork.
const WINDOW_INSETS := {
	"city_industrial-facade.png": Vector4(.25,.17,.89,.87),
	"city_violet-facade.png": Vector4(.30,.23,.89,.90),
	"city_brownstone-facade.png": Vector4(.36,.20,.79,.83),
	"city_deco-facade.png": Vector4(.34,.25,.86,.86),
	"city_teal-facade.png": Vector4(.18,.22,.90,.84),
	"city_limestone-facade.png": Vector4(.36,.28,.78,.87),
}

func _finish_facade(mat: ShaderMaterial, look: Array) -> bool:
	if not mirror: return false
	if mat.shader != FACADE:
		var tex := mat.get_shader_parameter("albedo_texture") as Texture2D
		var filename := tex.resource_path.get_file() if tex else ""
		var family := WINDOW_INSETS.keys().find(filename) + 1
		if not family and not mat.get_meta("sourced_glass", false) and not mat.get_shader_parameter("facade_windows"):
			return false
		var scale: Variant = mat.get_shader_parameter("uv_scale")
		var offset: Variant = mat.get_shader_parameter("uv_offset")
		mat.shader = FACADE
		mat.set_shader_parameter("gig_sheet", GIG_SHEET)
		mat.set_shader_parameter("newsprint", NEWSPRINT)
		mat.set_shader_parameter("family", family)
		mat.set_shader_parameter("albedo_texture", tex)
		if scale != null: mat.set_shader_parameter("uv_scale",scale)
		if offset != null: mat.set_shader_parameter("uv_offset",offset)
		if family:
			mat.set_shader_parameter("window_inset", WINDOW_INSETS[filename])
			var name := "brick_wall_02" if family in [1,3] else "concrete"
			var path := "res://web-materials/" + name + ".res" if browser_city else "res://assets/city_rebuild/" + name + ".jpg"
			if not _masonry.has(path) and ResourceLoader.exists(path):
				_masonry[path] = load(path)
			if _masonry.has(path): mat.set_shader_parameter("masonry_map", _masonry[path])
		mirror.bind(mat)
	var night := atmosphere_index in [3, 4, 5, Atmospheres.SNOW]
	mat.set_shader_parameter("shadow_color",Color(look[4]))
	mat.set_shader_parameter("sun_color",Color(look[5]).lerp(Color.WHITE,.42).darkened(.24 if night else 0.))
	mat.set_shader_parameter("sun_direction",_sun.global_basis.z)
	mat.set_shader_parameter("city_sky",_sky_paint.get_shader_parameter("painted_sunset"))
	mat.set_shader_parameter("glass_reflection",Color(look[3]).lerp(Color(look[6]),.34))
	mat.set_shader_parameter("night",1. if night else 0.)
	mat.set_shader_parameter("interior_light",clampf(float(look[11])*.61,.48,1.) if night else .095)
	return true

const ROOF_FINISH := preload("res://shaders/rooftop.gdshader")

func _finish_roof(mat: ShaderMaterial, look: Array) -> bool:
	if mat.shader != ROOF_FINISH:
		var file := mat.resource_path.get_file()
		var finish := -1
		if "_city_roof." in file or "_roofscape_" in file or "roof_membrane" in file:
			finish = 1 if "zinc" in file else 0
		elif "_mat_hvac_" in file:
			finish = 2
		elif "tank_wood" in file or "tank,_timber" in file:
			finish = 3
		if finish < 0: return false
		var parameters := {}
		for name in ["albedo_texture","albedo","uv_scale","uv_offset"]:
			var value: Variant = mat.get_shader_parameter(name)
			if value != null: parameters[name] = value
		mat.shader = ROOF_FINISH
		mat.set_shader_parameter("finish",finish)
		mat.set_shader_parameter("snow_cover", atmosphere_index == Atmospheres.SNOW)
		for name in parameters: mat.set_shader_parameter(name,parameters[name])
	mat.set_shader_parameter("shadow_color",Color(look[4]))
	mat.set_shader_parameter("sun_color",Color(look[5]).lerp(Color.WHITE,.42).darkened(.22 if atmosphere_index in [3, 4, 5, Atmospheres.SNOW] else 0.))
	mat.set_shader_parameter("sun_direction",_sun.global_basis.z)
	return true

func _paint_material(mat: ShaderMaterial, look: Array) -> void:
	if mat.shader == ROOF_FINISH or ComicLook.is_web_surface(mat.shader) or mat.shader.resource_path.ends_with("city_distance.gdshader"):
		mat.set_shader_parameter("snow_cover", atmosphere_index == Atmospheres.SNOW)
	if _finish_roof(mat, look) or _finish_facade(mat, look): return
	if ComicLook.is_web_surface(mat.shader) or mat.shader.resource_path.ends_with("city_distance.gdshader"):
		mat.set_shader_parameter("city_sky", _sky_paint.get_shader_parameter("painted_sunset"))
	if mat.shader.resource_path.ends_with("city_distance.gdshader"):
		if mirror: mirror.bind(mat)
		mat.set_shader_parameter("shade_ink", Color(look[4]).lightened(.31))
		mat.set_shader_parameter("sun_ink", Color(look[5]).lerp(Color.WHITE, .51))
		mat.set_shader_parameter("window_ink", Color(look[6]).lerp(Color(look[3]), .56))
		mat.set_shader_parameter("sun_direction", _sun.global_basis.z)
		mat.set_shader_parameter("lamps", .49 if atmosphere_index in [3, 4, 5, Atmospheres.SNOW] else 0.0)
		return
	var night := atmosphere_index in [3, 4, 5, Atmospheres.SNOW]
	var cobalt := atmosphere_index == 3
	var rim := Color(look[6])
	mat.set_shader_parameter("shadow_color", Color(look[4]))
	if ComicLook.is_web_surface(mat.shader):
		mat.set_shader_parameter("sun_direction", _sun.global_basis.z)
		mat.set_shader_parameter("sun_color", Color(look[5]).lerp(Color.WHITE, .42).darkened(.18 if night else 0.0))
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("dot_size", 4.25 if atmosphere_index == 1 else 5.3)
	var glass: String = mat.get_meta("city_glass", "")
	var power: float = look[11]
	if cobalt and not glass.is_empty():
		power *= .58 if glass == "amber" else (.33 if glass == "rose" else .93)
	mat.set_shader_parameter("powered_emission", power)
	mat.set_shader_parameter("baked_fill", .46 if night else .91)

func _light_city() -> void:
	RenderingServer.global_shader_parameter_set("city_sky_turn",0.)
	var ambient := Environment.new()
	_ambient = ambient
	ambient.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var atmosphere := ShaderMaterial.new()
	_sky_paint = atmosphere
	atmosphere.shader = SKY_SHADER
	atmosphere.set_shader_parameter("painted_sunset", SUNSET)
	sky.sky_material = atmosphere
	ambient.sky = sky
	ambient.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color = Color("#e5d8ff")
	ambient.ambient_light_energy = 0.52
	ambient.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambient.fog_enabled = true
	ambient.fog_density = 0.0029
	ambient.fog_light_color = Color("#f1b295")
	ambient.fog_sky_affect = 0.12
	var world := WorldEnvironment.new()
	world.environment = ambient
	add_child(world)

	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-46, 148, 0)
	sun.light_color = Color("#ffd9ad")
	sun.light_energy = 1.01
	sun.shadow_enabled = not browser_city
	if full_city:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 52.0
	else:
		sun.directional_shadow_max_distance = 100.0
	sun.shadow_bias = 0.065
	add_child(sun)
	var fill := DirectionalLight3D.new()
	_fill = fill
	fill.rotation_degrees = Vector3(-32, -22, 0)
	fill.light_color = Color("#adbaff")
	fill.light_energy = 0.26
	fill.visible = not (full_city and OS.has_feature("web"))
	add_child(fill)

func _register_art(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	var label := str(mesh.name).to_lower()
	var bounds := mesh.global_transform * mesh.get_aabb()
	if label.begins_with("prop_harbor_"):
		var tokens := label.trim_prefix("prop_harbor_").split("__")
		if tokens.size() == 3:
			_register_harbor_prop(mesh, tokens[0], tokens[1], bounds)
		return
	if label.begins_with("solid_"):
		var terrain_collider := mesh.name == TERRAIN_COLLIDER
		if terrain_collider:
			mesh.hide()
		elif _has_continuous_terrain and (label.begins_with("solid_roadbed_") or
				label.begins_with("solid_sidewalk_") or label == "solid_foundation_foundation"):
			_record(mesh, null, "surface", "", bounds, [])
			return
		if not _collision_cache.has(mesh.mesh):
			_collision_cache[mesh.mesh] = collision_mesh(mesh, label)
		var body := _attach_shape(mesh, _collision_cache[mesh.mesh])
		var facade := label.begins_with("solid_facade")
		var sourced := label.begins_with("solid_facade_sourced_")
		body.set_meta("web_surface", facade)
		body.set_meta("roof", label.begins_with("solid_roof"))
		if not terrain_collider and (facade or label.begins_with("solid_foundation") or label.begins_with("solid_roof")):
			body.collision_layer |= WALL_LAYER
		var source := label.trim_prefix("solid_facade_sourced_").rsplit("_", true, 1)[0] if sourced else ""
		var category := "building" if facade else "surface"
		_record(mesh, body, category, source, bounds, ["inspect", "stand", "swing"] if facade else ["stand"])
		solid_count += 1
		return
	if label.begins_with("prop_sign "):
		# Some backing plates are combined by material, so only individual signs can be inspected.
		if not label.begins_with("prop_sign face") and bounds.size.length() < 22.0:
			var trigger := solid_box("Sign", bounds.get_center(), bounds.size.max(Vector3.ONE * .12))
			trigger.collision_layer = INSPECT_LAYER
			_record(mesh, trigger, "wayfinding_sign", "", bounds, ["inspect"])
		else:
			_record(mesh, null, "sign_backing", "", bounds, [])
		return
	var type := ""
	for prop_kind in ["lamp", "bench", "crate", "bin", "hydrant", "vehicle", "tree"]:
		if label.begins_with("prop_" + prop_kind):
			type = prop_kind
			break
	if type.is_empty() or bounds.size.length_squared() < 0.04:
		if full_city:
			_record(mesh, null, "artwork" if label.begins_with("prop_print") else "decor", "", bounds, [])
		return
	var location := bounds.get_center()
	if type == "lamp":
		if bounds.size.y < 1.2:
			return
		var span := Vector3(0.24, bounds.size.y * 0.90, 0.24)
		var body := solid_box("Original lamp", location - Vector3.UP * 0.15, span)
		_record(mesh, body, "streetlight", "", bounds, ["inspect", "swing"])
		_add_city_socket(body, Vector3(location.x, bounds.end.y - .12, location.z), "Lamppost", "pole", bounds)
		source_lamp_count += 1
	else:
		var size := bounds.size * Vector3(0.86, 0.84, 0.86)
		if type == "tree":
			size = Vector3(.32, bounds.size.y * .61, .32)
			location.y = bounds.position.y + size.y * .5
		if minf(size.x, minf(size.y, size.z)) > 0.13:
			var body := solid_box("Original " + type, location, size)
			_record(mesh, body, type, "", bounds, ["inspect"])
			if type == "vehicle":
				parked_vehicle_count += 1
		elif full_city:
			_record(mesh, null, type + "_detail", "", bounds, [])
	prop_count += 1

func _attach_shape(mesh: MeshInstance3D, shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CitySurface"
	mesh.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body

func _register_harbor_prop(mesh: MeshInstance3D, kind: String, source: String, bounds: AABB) -> void:
	if not _collision_cache.has(mesh.mesh):
		_collision_cache[mesh.mesh] = collision_mesh(mesh, "")
	var body: StaticBody3D
	if kind == "tree":
		var height := bounds.size.y * .69
		# The mesh origin is the canopy center. Align the collision with
		# the actual trunk, including when a park tree is rotated or scaled.
		var trunk := mesh.to_global(Vector3(-.17,0,-.76))
		body = solid_box("Tree trunk", trunk + Vector3.UP * height * .5, Vector3(.34, height, .34))
	else:
		body = _attach_shape(mesh, _collision_cache[mesh.mesh])
	var anchor := kind in ["crane", "streetlight", "lighthouse", "worksite", "water_tank", "civic"]
	body.set_meta("web_surface", anchor)
	if kind in ["crane", "lighthouse", "boat", "equipment", "worksite", "water_tank", "civic"]:
		body.collision_layer |= WALL_LAYER
	var actions := ["inspect", "swing"] if anchor else ["inspect"]
	if kind in ["loose_crate", "movable_planter"]:
		actions.append_array(["grab", "carry", "set_down"])
		body.set_meta("carry_mesh", mesh)
	_record(mesh, body, kind, source, bounds, actions)
	if kind == "streetlight":
		var center := bounds.get_center()
		_add_city_socket(body, Vector3(center.x, bounds.end.y - .11, center.z), "Lamppost", "pole")
	prop_count += 1

func _add_city_socket(body: StaticBody3D, point: Vector3, label: String, category: String,
		lamp_bounds := AABB()) -> void:
	var row := {"point": point, "label": label, "type": category,
		"semantic_id": body.get_meta("semantic_id", "")}
	if lamp_bounds.has_volume():
		_add_lamp_bar(row, lamp_bounds)
	_add_socket_record(row)

func _add_lamp_bar(row: Dictionary, bounds: AABB) -> void:
	# The original street_lamp_01 mesh puts its crossbar 63% up its shaft.
	var center := bounds.get_center()
	row.bar = Vector3(center.x, bounds.position.y + bounds.size.y * .631, center.z)
	row.bar_axis = Vector3.RIGHT if bounds.size.x > bounds.size.z else Vector3.BACK
	row.bar_half = maxf(bounds.size.x, bounds.size.z) * .5

func _add_socket_record(row: Dictionary) -> void:
	if not row.has("bar") and str(row.get("semantic_id", "")).begins_with("Prop_lamp_street_lamp_01 "):
		var record: Dictionary = semantics.get(row.semantic_id, {})
		if not record.is_empty():
			var c: Array = record.center_m
			var s: Array = record.size_m
			var size := Vector3(s[0], s[1], s[2])
			_add_lamp_bar(row, AABB(Vector3(c[0], c[1], c[2]) - size * .5, size))
	sockets.append(row)
	var cell := CityStream.key_at(row.point)
	if not _socket_cells.has(cell):
		_socket_cells[cell] = []
	_socket_cells[cell].append(row)

func append_sockets_near(at: Vector3, radius: float, output: Array[Dictionary]) -> void:
	if sky_mode:
		for socket in sockets:
			if at.distance_squared_to(socket.point)<radius*radius:output.append(socket)
		return
	var margin := Vector3(radius, 0, radius)
	var first := CityStream.key_at(at - margin)
	var last := CityStream.key_at(at + margin)
	var limit := radius * radius
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, z)
			if not _socket_cells.has(cell):
				continue
			for row: Dictionary in _socket_cells[cell]:
				if at.distance_squared_to(row.point) < limit:
					output.append(row)

func _record(mesh: MeshInstance3D, body: StaticBody3D, kind: String, source: String,
		bounds: AABB, actions: Array) -> void:
	if body:
		body.set_meta("semantic_kind", kind)
	if not full_city:
		return
	var id := str(city_art.get_path_to(mesh))
	if body:
		body.set_meta("semantic_id", id)
	var origin: Dictionary = _sources.get(source, {})
	var profile: Dictionary = _profiles.get(kind, {})
	var center := bounds.get_center()
	semantics[id] = {"id": id, "kind": kind, "asset": source, "source": origin.get("url", ""),
		"center_m": [center.x, center.y, center.z], "size_m": [bounds.size.x, bounds.size.y, bounds.size.z],
		"height_m": bounds.size.y, "collision": body != null and body.collision_layer & 1 != 0, "actions": actions,
		"interaction_profile": profile.get("interactions", [])}

# Lazy so a playtest that never requests animation data pays no index cost.
func animation_map() -> Interactions:
	if _interactions==null:
		_interactions = Interactions.new()
		if full_city and (FileAccess.file_exists(Interactions.FILE) or FileAccess.file_exists(Interactions.FILE + ".gz")):
			_interactions.load_map(semantics)
	return _interactions

func animation_targets(at: Vector3, radius: float, action := "", include_blocked := false) -> Array[Dictionary]:
	return animation_map().nearby(at,radius,action,include_blocked)

# The cell pin is shared with F. A temporary web borrow never reparents a
# streamed prop or records it as permanently moved.
func borrow_prop(mesh: MeshInstance3D) -> bool:
	if carrying() or is_instance_valid(_web_prop): return false
	_web_prop = mesh
	if stream: stream.pin(mesh)
	mesh.tree_exiting.connect(return_prop)
	return true

func return_prop() -> void:
	if is_instance_valid(_web_prop):
		_web_prop.tree_exiting.disconnect(return_prop)
		if stream: stream.unpin(_web_prop)
	_web_prop = null

# Carryable props sit below a level third-person view. Query only on a slow
# approach or F press. Reject occluded objects even when the camera sees them.
var _reach_query := PhysicsShapeQueryParameters3D.new()
func nearby_prop(camera: Camera3D, player_at: Vector3) -> StaticBody3D:
	if is_instance_valid(_carried) or is_instance_valid(_web_prop): return null
	var origin := player_at + Vector3.UP*1.23
	var forward := -camera.global_basis.z.slide(Vector3.UP).normalized()
	if not _reach_query.shape:
		var reach := SphereShape3D.new()
		reach.radius = 3.6
		_reach_query.shape = reach
		_reach_query.collision_mask = 1 | INSPECT_LAYER
	_reach_query.transform = Transform3D(Basis.IDENTITY,origin)
	var closest: StaticBody3D
	var best := INF
	for result in get_world_3d().direct_space_state.intersect_shape(_reach_query,32):
		var body := result.collider as StaticBody3D
		if not body or not (body.has_meta("carry_from_parent") or body.has_meta("carry_mesh")): continue
		# Crate pivots lie on the pavement. Test sight to the visible mesh
		# so the pavement itself cannot occlude the grab.
		var mesh: MeshInstance3D = body.get_parent() if body.has_meta("carry_from_parent") else body.get_meta("carry_mesh")
		var center := mesh.to_global(mesh.get_aabb().get_center())
		var delta := center - origin
		var alignment := delta.slide(Vector3.UP).normalized().dot(forward)
		if alignment < .28 or absf(delta.y)>2.8: continue
		var cost := delta.length() - 2.5*alignment
		if cost >= best: continue
		var barrier := hit(origin,center)
		if not barrier.is_empty() and barrier.collider != body: continue
		closest = body
		best = cost
	return closest

func interact(camera: Camera3D, player_at: Vector3) -> String:
	var forward := -camera.global_basis.z
	var center := player_at + Vector3.UP * 1.35
	if carrying():
		if placing() or carry_phase < 1.: return "Moving object…"
		var target := center + Vector3(forward.x, 0.0, forward.z).normalized() * 1.75
		var floor_hit := hit(target + Vector3.UP, target - Vector3.UP * 3.4)
		if floor_hit.is_empty() or floor_hit.normal.y < .75:
			return "Aim at a clear floor to put it down."
		var bounds := _carried.global_transform * _carried.get_aabb()
		var sweep := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		box.size = (bounds.size - Vector3.ONE * .06).max(Vector3.ONE * .04)
		sweep.shape = box
		sweep.transform.origin = floor_hit.position + Vector3.UP * (bounds.size.y * .5 + .055)
		sweep.exclude = [_carried_body.get_rid()]
		sweep.collision_mask = 1
		if not get_world_3d().direct_space_state.intersect_shape(sweep, 1).is_empty():
			return "That spot is blocked."
		_place_target = sweep.transform.origin
		_carry_start = bounds.get_center()
		return "Setting down."
	var sight := hit(camera.global_position, camera.global_position + forward * 100.0, 1 | INSPECT_LAYER)
	var body: Object = sight.get("collider")
	var nearby := nearby_prop(camera, player_at)
	if nearby: body = nearby
	if not body: return ""
	var label: String = body.get_meta("semantic_kind", "")
	if nearby:
		_carried = body.get_parent() if body.has_meta("carry_from_parent") else body.get_meta("carry_mesh")
		if stream and not body.has_meta("arena_prop"):
			stream.pin(_carried)
		var bounds := _carried.global_transform * _carried.get_aabb()
		_carry_start = bounds.get_center()
		carry_large = bounds.size[bounds.size.max_axis_index()] >= 1.15
		carry_phase = 0.
		_place_target = Vector3.INF
		_carried_body = body as StaticBody3D
		_carried_layer = _carried_body.collision_layer
		_carried_body.collision_layer = 0
		return "Carrying %s · F to set down" % label.replace("_", " ")
	if label.is_empty():
		return str(body.get_meta("model", "")).to_upper()
	if body.has_meta("carry_mesh") or body.has_meta("carry_from_parent"):
		return "Move closer and face the %s" % label.replace("_", " ")
	var record := semantics.get(str(body.get_meta("semantic_id", "")), {}) as Dictionary
	var description := "%s · %.1f m tall" % [label.replace("_", " ").capitalize(), record.get("height_m", 0.0)]
	var features: Array = record.get("animation_roles",[])
	# Describe the mapped feature without claiming a playable move exists.
	if "trunk" in features:
		return description + " · Trunk grips and fork"
	for feature in ["balcony","fire_escape","juliet_rail","terrace","seat"]:
		if feature in features:
			return description + " · " + feature.capitalize()
	return description

func carrying() -> bool:
	return is_instance_valid(_carried) and is_instance_valid(_carried_body)

func placing() -> bool:
	return _place_target.is_finite()

func step_carry(dt: float) -> void:
	var duration := .667 if carry_large else .5
	carry_phase = move_toward(carry_phase,0. if placing() else 1.,dt/duration)
	if placing() and carry_phase <= 0.:
		_move_prop(_place_target)
		_carried_body.collision_layer = _carried_layer
		if stream and not _carried_body.has_meta("arena_prop"):
			stream.remember_moved(_carried,_carried_body.get_meta("semantic_id",""))
		_carried = null
		_carried_body = null
		_place_target = Vector3.INF

func _move_prop(target: Vector3) -> void:
	var current := _carried.global_transform * _carried.get_aabb()
	_carried.global_position += target - current.get_center()
	if _carried_body.has_meta("arena_prop"): return
	var id: String = _carried_body.get_meta("semantic_id","")
	semantics[id].center_m = [target.x,target.y,target.z]
	if _interactions: _interactions.relocate(id,target)

func update_carried_object(hero) -> void:
	var forward: Vector3 = hero.global_basis.z.slide(Vector3.UP).normalized()
	var left: Vector3 = hero.global_basis.x
	var hands: Vector3 = (hero.wrist_position(true)+hero.wrist_position(false))*.5
	var bounds := _carried.global_transform * _carried.get_aabb()
	var extent := bounds.size*.5
	var depth := extent.dot(forward.abs())
	var width := extent.dot(left.abs())
	var grip := smoothstep(.19,.90,carry_phase)
	var target: Vector3 = hands + forward*clampf(.25+depth*.48,.34,.67)
	target.y = maxf(target.y,hero.global_position.y+extent.y+.06)
	if placing():
		target = _place_target.lerp(_carry_start,grip)
	else:
		target = _carry_start.lerp(target,grip)
	_move_prop(target)
	if not hero.current.begins_with("carry_"): return
	# Solve to the near edges after sampling the authored lift and gait.
	var handle := target - forward*maxf(0.,depth-.09)
	for is_left in [true,false]:
		var offset := left*minf(.41,width+.02)*(1. if is_left else -1.)
		hero.align_grip(is_left,handle+offset,.85,smoothstep(.04,.35,carry_phase),true)

func moving_semantics() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if not full_city:
		return output
	for road in street_life.roads:
		for car in road.cars:
			var at := road.lane.sample(car.distance)
			output.append({"id":car.id, "kind":"road_vehicle",
				"asset":car.model, "center_m":[at.x, at.y, at.z],
				"length_m":car.length, "motion":"street circuit", "actions":["inspect"],
				"animation_roles":["dodge","track_vehicle"],"heading_rad":road.lane.facing(car.distance,1.0)})
	for walk in street_life.sidewalks:
		for i in walk.indices.size():
			var at := walk.lane.sample(walk.starts[i] + street_life._traffic_time * walk.lane.pace)
			output.append({"id":"pedestrian/%05d" % walk.indices[i], "kind":"pedestrian",
				"asset":street_life._avatar_paths[walk.kinds[i]].get_file().get_basename(),
				"center_m":[at.x, at.y, at.z], "motion":"sidewalk circuit", "actions":[],
				"animation_roles":["greet","sidestep","look_at"],"speed_m_s":walk.lane.pace,
				"heading_rad":walk.lane.facing(walk.starts[i]+street_life._traffic_time*walk.lane.pace,.35)})
	for flight in air_traffic.flights:
		var at := flight.rig.position
		output.append({"id":flight.rig.get_meta("semantic_id"), "kind":"aircraft",
			"asset":str(flight.rig.name).rsplit("_", true, 1)[0], "center_m":[at.x, at.y, at.z],
			"motion":"flight orbit", "actions":[], "animation_roles":["track_flight","look_at"],
			"heading_rad":flight.rig.rotation.y})
	return output

func collision_mesh(mesh: MeshInstance3D, label: String) -> ConcavePolygonShape3D:
	var shape := ConcavePolygonShape3D.new()
	var source := mesh.mesh.get_faces()
	var ground_surface := ["roadbed", "sidewalk", "unmapped_ground", "plaza"].any(
		func(part): return label.begins_with("solid_" + str(part)))
	# The reconstructed apron contains only terrain. Keep steep transitions solid as well.
	if ground_surface and not label.ends_with("graded apron"):
		var walkable := PackedVector3Array()
		for i in range(0, source.size(), 3):
			var cross := (source[i + 1] - source[i]).cross(source[i + 2] - source[i])
			if absf(cross.y) > cross.length() * 0.59:
				walkable.append(source[i])
				walkable.append(source[i + 1])
				walkable.append(source[i + 2])
		shape.set_faces(walkable)
	else:
		shape.set_faces(source)
	# The Blender art includes one-sided skins with mixed source winding.
	shape.backface_collision = true
	return shape

func stage_course() -> void:
	var roof := hit(Vector3(roof_floor.x, 150.0, roof_floor.z), Vector3(roof_floor.x, 8.0, roof_floor.z))
	if not roof.is_empty():
		roof_floor = roof.position + Vector3.UP * .06
	street_floor.y = ground(Vector3(street_floor.x, 8.0, street_floor.z)) + .07

func contains_play_position(at: Vector3) -> bool:
	return play_bounds.has_point(Vector2(at.x, at.z))

func hit(from: Vector3, to: Vector3, mask := 1, exclude: Array[RID] = []) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	_ray.exclude = exclude
	return get_world_3d().direct_space_state.intersect_ray(_ray)

func ground(at: Vector3) -> float:
	var result := hit(at, Vector3(at.x, -12.0, at.z))
	return result.position.y if not result.is_empty() else -5.0

func solid_box(label: String, position_at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	add_child(body)
	body.position = position_at
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	return body

